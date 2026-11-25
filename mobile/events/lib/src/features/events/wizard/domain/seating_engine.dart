import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';

/// Table occupancy information computed from universal seat accounting.
class TableOccupancyInfo {
  final String tableNumber;
  final String name;
  final int capacity;
  final String shape;
  final String zone;
  final int seatedHeads;
  final int seatedParties;
  final int availableSeats;
  final bool isFull;
  final bool isOverCapacity;

  const TableOccupancyInfo({
    required this.tableNumber,
    required this.name,
    required this.capacity,
    required this.shape,
    required this.zone,
    required this.seatedHeads,
    required this.seatedParties,
    required this.availableSeats,
    required this.isFull,
    required this.isOverCapacity,
  });
}

/// Seating result payload from the deterministic auto-seating engine.
class AutoSeatResult {
  final List<DraftGuest> updatedGuests;
  final int newlyAssignedCount;
  final int unseatedCount;
  final List<String> unseatedGuestNames;

  const AutoSeatResult({
    required this.updatedGuests,
    required this.newlyAssignedCount,
    required this.unseatedCount,
    required this.unseatedGuestNames,
  });
}

/// Pure Dart seating engine mirroring backend `events/seating_service.py` 1:1.
class SeatingEngine {
  /// Universal seat accounting function.
  /// - declined: 0 seats
  /// - confirmed: 1 + confirmed_companions
  /// - other (pending/None): 1 + allowed_companions
  static int calculatePartySeats(
    String rsvpStatus,
    int? confirmedCompanions,
    int? allowedCompanions,
  ) {
    final status = rsvpStatus.toLowerCase();
    if (status == 'declined') return 0;
    if (status == 'confirmed') return 1 + (confirmedCompanions ?? 0);
    return 1 + (allowedCompanions ?? 0);
  }

  /// Calculates table occupancy metrics for a given table and seated guests.
  static TableOccupancyInfo getTableOccupancy(
    DraftTable table,
    List<DraftGuest> allGuests,
  ) {
    final seatedGuests = allGuests.where((g) => g.tableNumber == table.tableNumber).toList();
    var totalHeads = 0;
    for (final g in seatedGuests) {
      totalHeads += calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions);
    }
    final available = (table.capacity - totalHeads).clamp(0, table.capacity);

    return TableOccupancyInfo(
      tableNumber: table.tableNumber,
      name: table.name,
      capacity: table.capacity,
      shape: table.shape,
      zone: table.zone,
      seatedHeads: totalHeads,
      seatedParties: seatedGuests.length,
      availableSeats: available,
      isFull: totalHeads >= table.capacity,
      isOverCapacity: totalHeads > table.capacity,
    );
  }

  /// Batch generates [count] tables starting at [startNumber], avoiding collisions.
  static List<DraftTable> generateTables({
    required int count,
    required int capacity,
    int startNumber = 1,
    String shape = 'round',
    String zone = '',
    List<DraftTable> existingTables = const [],
  }) {
    if (count <= 0 || capacity <= 0) return const [];

    final existingNumbers = existingTables.map((t) => t.tableNumber).toSet();
    final newTables = <DraftTable>[];
    var currentNum = startNumber;

    for (var i = 0; i < count; i++) {
      while (existingNumbers.contains(currentNum.toString())) {
        currentNum++;
      }
      final numStr = currentNum.toString();
      existingNumbers.add(numStr);
      newTables.add(DraftTable(
        tableNumber: numStr,
        name: zone.isNotEmpty ? '$zone - $numStr' : 'Table $numStr',
        capacity: capacity,
        shape: shape,
        zone: zone,
      ));
      currentNum++;
    }

    return newTables;
  }

  /// Deterministic auto-seating algorithm with group clustering.
  /// - mode: 'balanced' (distribute evenly) or 'sequential' (fill tables in order)
  /// - keepGroups: keeps group members together where possible
  /// - spareSeats: minimum vacant seats to reserve per table
  /// - onlyUnseated: if true, only assigns guests without a table
  static AutoSeatResult autoSeatGuests({
    required List<DraftTable> tables,
    required List<DraftGuest> guests,
    String mode = 'balanced',
    bool keepGroups = true,
    int spareSeats = 0,
    bool onlyUnseated = true,
  }) {
    if (tables.isEmpty || guests.isEmpty) {
      return AutoSeatResult(
        updatedGuests: guests,
        newlyAssignedCount: 0,
        unseatedCount: 0,
        unseatedGuestNames: const [],
      );
    }

    final tableOccupancy = <String, int>{};
    for (final t in tables) {
      tableOccupancy[t.tableNumber] = 0;
    }

    final effectiveCapacity = <String, int>{};
    for (final t in tables) {
      effectiveCapacity[t.tableNumber] = (t.capacity - spareSeats).clamp(0, t.capacity);
    }

    // Partition guests: locked guests retain table and count towards occupancy
    final lockedGuests = <DraftGuest>[];
    final candidates = <DraftGuest>[];

    for (final g in guests) {
      if (g.rsvpStatus.toLowerCase() == 'declined') continue;

      if (g.seatLocked) {
        lockedGuests.add(g);
        if (g.tableNumber != null && tableOccupancy.containsKey(g.tableNumber)) {
          final heads = calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions);
          tableOccupancy[g.tableNumber!] = (tableOccupancy[g.tableNumber!] ?? 0) + heads;
        }
      } else if (onlyUnseated) {
        if (g.tableNumber != null && g.tableNumber!.isNotEmpty) {
          if (tableOccupancy.containsKey(g.tableNumber)) {
            final heads = calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions);
            tableOccupancy[g.tableNumber!] = (tableOccupancy[g.tableNumber!] ?? 0) + heads;
          }
        } else {
          candidates.add(g);
        }
      } else {
        candidates.add(g);
      }
    }

    // Cluster candidates by group
    final clusters = <List<DraftGuest>>[];
    if (keepGroups) {
      final groupBuckets = <int?, List<DraftGuest>>{};
      for (final g in candidates) {
        groupBuckets.putIfAbsent(g.groupId, () => []).add(g);
      }
      for (final entry in groupBuckets.entries) {
        if (entry.key == null) {
          for (final single in entry.value) {
            clusters.add([single]);
          }
        } else {
          clusters.add(entry.value);
        }
      }
    } else {
      for (final g in candidates) {
        clusters.add([g]);
      }
    }

    // Sort clusters descending by total heads, tie-break on first guest name and client key
    clusters.sort((a, b) {
      final aHeads = a.fold<int>(0, (sum, g) => sum + calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions));
      final bHeads = b.fold<int>(0, (sum, g) => sum + calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions));
      final headsCmp = bHeads.compareTo(aHeads);
      if (headsCmp != 0) return headsCmp;
      final nameCmp = a.first.snapshotName.compareTo(b.first.snapshotName);
      if (nameCmp != 0) return nameCmp;
      return a.first.clientKey.compareTo(b.first.clientKey);
    });

    final guestTableAssignments = <String, String>{};
    final unseatedNames = <String>[];
    var newlyAssigned = 0;

    for (final cluster in clusters) {
      final clusterHeads = cluster.fold<int>(
        0,
        (sum, g) => sum + calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions),
      );

      DraftTable? chosenTable;

      if (mode == 'balanced') {
        final eligible = tables.where((t) {
          final current = tableOccupancy[t.tableNumber] ?? 0;
          return current + clusterHeads <= (effectiveCapacity[t.tableNumber] ?? 0);
        }).toList();

        if (eligible.isNotEmpty) {
          eligible.sort((a, b) {
            final aOcc = tableOccupancy[a.tableNumber] ?? 0;
            final bOcc = tableOccupancy[b.tableNumber] ?? 0;
            final aRatio = aOcc / (a.capacity > 0 ? a.capacity : 1);
            final bRatio = bOcc / (b.capacity > 0 ? b.capacity : 1);
            final ratioCmp = aRatio.compareTo(bRatio);
            if (ratioCmp != 0) return ratioCmp;
            final occCmp = aOcc.compareTo(bOcc);
            if (occCmp != 0) return occCmp;
            return a.tableNumber.compareTo(b.tableNumber);
          });
          chosenTable = eligible.first;
        }
      } else {
        // Sequential
        for (final t in tables) {
          final current = tableOccupancy[t.tableNumber] ?? 0;
          if (current + clusterHeads <= (effectiveCapacity[t.tableNumber] ?? 0)) {
            chosenTable = t;
            break;
          }
        }
      }

      if (chosenTable != null) {
        tableOccupancy[chosenTable.tableNumber] =
            (tableOccupancy[chosenTable.tableNumber] ?? 0) + clusterHeads;
        for (final g in cluster) {
          guestTableAssignments[g.clientKey] = chosenTable.tableNumber;
          newlyAssigned++;
        }
      } else {
        // Cannot fit cluster intact. If cluster has multiple guests, try splitting
        if (cluster.length > 1) {
          for (final g in cluster) {
            final gHeads = calculatePartySeats(g.rsvpStatus, g.confirmedCompanions, g.allowedCompanions);
            DraftTable? singleTable;
            for (final t in tables) {
              final current = tableOccupancy[t.tableNumber] ?? 0;
              if (current + gHeads <= (effectiveCapacity[t.tableNumber] ?? 0)) {
                singleTable = t;
                break;
              }
            }
            if (singleTable != null) {
              tableOccupancy[singleTable.tableNumber] =
                  (tableOccupancy[singleTable.tableNumber] ?? 0) + gHeads;
              guestTableAssignments[g.clientKey] = singleTable.tableNumber;
              newlyAssigned++;
            } else {
              unseatedNames.add(g.snapshotName);
            }
          }
        } else {
          unseatedNames.add(cluster.first.snapshotName);
        }
      }
    }

    // Build updated guests list
    final updatedList = guests.map((g) {
      if (guestTableAssignments.containsKey(g.clientKey)) {
        return g.copyWith(tableNumber: guestTableAssignments[g.clientKey]);
      }
      return g;
    }).toList();

    return AutoSeatResult(
      updatedGuests: updatedList,
      newlyAssignedCount: newlyAssigned,
      unseatedCount: unseatedNames.length,
      unseatedGuestNames: unseatedNames,
    );
  }
}
