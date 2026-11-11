import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ==========================================
// DRIFT TABLE DEFINITIONS
// ==========================================

@DataClassName('LocalVenue')
class VenuesTable extends Table {
  @override
  String? get tableName => 'venues';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get city => text().withDefault(const Constant(''))();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get mapsUrl => text().withDefault(const Constant(''))();
  IntColumn get capacity => integer().nullable()();
  TextColumn get contactPhone => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalEvent')
class EventsTable extends Table {
  @override
  String? get tableName => 'events';

  IntColumn get id => integer()();
  IntColumn get organizerId => integer().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get endsAt => dateTime().nullable()();
  IntColumn get expectedGuests => integer().withDefault(const Constant(0))();
  BoolColumn get detailsChangedAfterInvite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  TextColumn get cancelReason => text().withDefault(const Constant(''))();
  IntColumn get venueId => integer().nullable()();
  TextColumn get venueName => text().withDefault(const Constant(''))();
  TextColumn get venueAddress => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get status => text().withDefault(const Constant('upcoming'))();

  // Denormalized guest summary counts for zero-request instant UI rendering
  IntColumn get totalGuests => integer().withDefault(const Constant(0))();
  IntColumn get confirmedGuests => integer().withDefault(const Constant(0))();
  IntColumn get declinedGuests => integer().withDefault(const Constant(0))();
  IntColumn get pendingGuests => integer().withDefault(const Constant(0))();
  IntColumn get checkedInGuests => integer().withDefault(const Constant(0))();
  IntColumn get confirmedPeople => integer().withDefault(const Constant(0))();

  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalTable')
class TablesTable extends Table {
  @override
  String? get tableName => 'tables';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  TextColumn get tableNumber => text()();
  IntColumn get capacity => integer().withDefault(const Constant(8))();
  IntColumn get seatedCount => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalDirectoryGuest')
class DirectoryGuestsTable extends Table {
  @override
  String? get tableName => 'directory_guests';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  IntColumn get defaultCompanions => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get groupIds => text().withDefault(const Constant('[]'))(); // Serialized JSON array of IDs
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalGuestGroup')
class GuestGroupsTable extends Table {
  @override
  String? get tableName => 'guest_groups';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get color => text().withDefault(const Constant('amber'))();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get memberCount => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalGuestGroupMembership')
class GuestGroupMembershipsTable extends Table {
  @override
  String? get tableName => 'guest_group_memberships';

  IntColumn get id => integer()();
  IntColumn get guestId => integer()();
  IntColumn get groupId => integer()();
  DateTimeColumn get addedAt => dateTime().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalEventGuest')
class EventGuestsTable extends Table {
  @override
  String? get tableName => 'event_guests';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  IntColumn get guestId => integer().nullable()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get snapshotName => text()();
  TextColumn get snapshotPhone => text().withDefault(const Constant(''))();
  IntColumn get allowedCompanions => integer().withDefault(const Constant(0))();
  IntColumn get confirmedCompanions => integer().withDefault(const Constant(0))();
  TextColumn get qrToken => text()();
  TextColumn get rsvpToken => text().withDefault(const Constant(''))();
  TextColumn get rsvpStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get rsvpSentAt => dateTime().nullable()();
  DateTimeColumn get rsvpRespondedAt => dateTime().nullable()();
  TextColumn get whatsappStatus => text().withDefault(const Constant('not_sent'))();
  IntColumn get tableId => integer().nullable()();
  TextColumn get tableNumber => text().nullable()();
  BoolColumn get isCheckedIn => boolean().withDefault(const Constant(false))();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [{qrToken}];
}

@DataClassName('LocalTask')
class TasksTable extends Table {
  @override
  String? get tableName => 'tasks';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get assignedToId => integer().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalStaffShift')
class StaffShiftsTable extends Table {
  @override
  String? get tableName => 'staff_shifts';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  IntColumn get staffId => integer()();
  TextColumn get gateName => text().withDefault(const Constant(''))();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  TextColumn get instructions => text().withDefault(const Constant(''))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class PendingScans extends Table {
  TextColumn get idempotencyKey => text()();
  IntColumn get eventId => integer()();
  TextColumn get qrToken => text()();
  IntColumn get companionsCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get scannedAt => dateTime()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))(); // pending, synced, duplicate, failed
  TextColumn get errorMessage => text().nullable()();

  @override
  Set<Column> get primaryKey => {idempotencyKey};
}

@DataClassName('LocalSyncMetadata')
class SyncMetadataTable extends Table {
  @override
  String? get tableName => 'sync_metadata';

  TextColumn get key => text()();
  Int64Column get cursor => int64().withDefault(Constant(BigInt.zero))();
  TextColumn get serverTime => text().nullable()();
  DateTimeColumn get lastBootstrapAt => dateTime().nullable()();
  DateTimeColumn get lastSyncAt => dateTime().nullable()();
  TextColumn get directoryMode => text().withDefault(const Constant('full'))();
  IntColumn get directoryTotal => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('LocalOutboxMutation')
class OutboxMutationsTable extends Table {
  @override
  String? get tableName => 'outbox_mutations';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get idempotencyKey => text()();
  TextColumn get endpoint => text()();
  TextColumn get httpMethod => text()(); // POST, PATCH, PUT, DELETE
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();
  IntColumn get expectedVersion => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('pending'))(); // pending, in_flight, failed
  TextColumn get errorMessage => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [{idempotencyKey}];
}

// ==========================================
// DRIFT DATABASE IMPLEMENTATION
// ==========================================

@DriftDatabase(tables: [
  VenuesTable,
  EventsTable,
  TablesTable,
  DirectoryGuestsTable,
  GuestGroupsTable,
  GuestGroupMembershipsTable,
  EventGuestsTable,
  TasksTable,
  StaffShiftsTable,
  PendingScans,
  SyncMetadataTable,
  OutboxMutationsTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'guestflow_events_db');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            for (final table in allTables) {
              await m.deleteTable(table.actualTableName);
              await m.createTable(table);
            }
          }
        },
      );

  // ---------- ATOMIC SYNC APPLICATION ----------

  /// Apply changes and deletions across all entities inside a single atomic Drift transaction.
  Future<void> applySyncChanges({
    required Map<String, dynamic> changes,
    required Map<String, dynamic> deleted,
    int? cursor,
    String? serverTime,
    String? directoryMode,
    int? directoryTotal,
  }) async {
    await transaction(() async {
      // 1. Process deletions
      for (final entry in deleted.entries) {
        final entity = entry.key;
        final rawIds = entry.value;
        if (rawIds is! List || rawIds.isEmpty) continue;
        final ids = rawIds.map((e) => _parseInt(e)).where((e) => e > 0).toList();
        if (ids.isEmpty) continue;

        switch (entity) {
          case 'venues':
            await (delete(venuesTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'events':
            await (delete(eventsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'tables':
            await (delete(tablesTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'guests':
          case 'directory_guests':
            await (delete(directoryGuestsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'guest_groups':
            await (delete(guestGroupsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'guest_group_memberships':
            await (delete(guestGroupMembershipsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'event_guests':
            await (delete(eventGuestsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'tasks':
            await (delete(tasksTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'staff_shifts':
            await (delete(staffShiftsTable)..where((t) => t.id.isIn(ids))).go();
            break;
        }
      }

      // 2. Process upserts
      for (final entry in changes.entries) {
        final entity = entry.key;
        final rawList = entry.value;
        if (rawList is! List || rawList.isEmpty) continue;

        switch (entity) {
          case 'venues':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return VenuesTableCompanion(
                id: Value(_parseInt(m['id'])),
                name: Value(m['name']?.toString() ?? ''),
                description: Value(m['description']?.toString() ?? ''),
                address: Value(m['address']?.toString() ?? ''),
                city: Value(m['city']?.toString() ?? ''),
                latitude: Value(_parseDouble(m['latitude'])),
                longitude: Value(_parseDouble(m['longitude'])),
                mapsUrl: Value(m['maps_url']?.toString() ?? ''),
                capacity: Value(_parseNullableInt(m['capacity'])),
                contactPhone: Value(m['contact_phone']?.toString() ?? ''),
                isActive: Value(_parseBool(m['is_active'], true)),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(venuesTable, companions));
            break;

          case 'events':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final summary = m['guest_summary'] as Map<String, dynamic>?;
              return EventsTableCompanion(
                id: Value(_parseInt(m['id'])),
                organizerId: Value(_parseNullableInt(m['organizer'])),
                title: Value(m['title']?.toString() ?? ''),
                description: Value(m['description']?.toString() ?? ''),
                date: Value(_parseDateTime(m['date']) ?? DateTime.now()),
                endsAt: Value(_parseDateTime(m['ends_at'])),
                expectedGuests: Value(_parseInt(m['expected_guests'], 0)),
                detailsChangedAfterInvite: Value(_parseBool(m['details_changed_after_invite'], false)),
                cancelledAt: Value(_parseDateTime(m['cancelled_at'])),
                cancelReason: Value(m['cancel_reason']?.toString() ?? ''),
                venueId: Value(_parseNullableInt(m['venue'])),
                venueName: Value(m['venue_name']?.toString() ?? ''),
                venueAddress: Value(m['venue_address']?.toString() ?? ''),
                isActive: Value(_parseBool(m['is_active'], true)),
                status: Value(m['status']?.toString() ?? 'upcoming'),
                totalGuests: Value(_parseInt(summary?['total_guests'] ?? m['total_guests'], 0)),
                confirmedGuests: Value(_parseInt(summary?['confirmed'] ?? m['confirmed_guests'], 0)),
                declinedGuests: Value(_parseInt(summary?['declined'] ?? m['declined_guests'], 0)),
                pendingGuests: Value(_parseInt(summary?['pending'] ?? m['pending_guests'], 0)),
                checkedInGuests: Value(_parseInt(summary?['checked_in'] ?? m['checked_in_guests'], 0)),
                confirmedPeople: Value(_parseInt(summary?['confirmed_people'] ?? m['confirmed_people'], 0)),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(eventsTable, companions));
            break;

          case 'tables':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return TablesTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event'])),
                tableNumber: Value(m['table_number']?.toString() ?? ''),
                capacity: Value(_parseInt(m['capacity'], 8)),
                seatedCount: Value(_parseInt(m['seated_count'], 0)),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(tablesTable, companions));
            break;

          case 'guests':
          case 'directory_guests':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final rawGroupIds = m['group_ids'];
              final rawGroups = m['groups'];
              final extracted = <int>{};
              if (rawGroupIds is List) {
                for (final e in rawGroupIds) {
                  final gid = _parseInt(e);
                  if (gid > 0) extracted.add(gid);
                }
              }
              if (rawGroups is List) {
                for (final g in rawGroups) {
                  if (g is Map) {
                    final gid = _parseInt(g['id']);
                    if (gid > 0) extracted.add(gid);
                  } else if (g is int && g > 0) {
                    extracted.add(g);
                  }
                }
              }
              final groupIdsJson = jsonEncode(extracted.toList());
              return DirectoryGuestsTableCompanion(
                id: Value(_parseInt(m['id'])),
                name: Value(m['name']?.toString() ?? ''),
                phone: Value(m['phone']?.toString() ?? ''),
                defaultCompanions: Value(_parseInt(m['default_companions'], 0)),
                notes: Value(m['notes']?.toString() ?? ''),
                isActive: Value(_parseBool(m['is_active'], true)),
                groupIds: Value(groupIdsJson),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(directoryGuestsTable, companions));
            break;

          case 'guest_groups':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return GuestGroupsTableCompanion(
                id: Value(_parseInt(m['id'])),
                name: Value(m['name']?.toString() ?? ''),
                color: Value(m['color']?.toString() ?? 'amber'),
                description: Value(m['description']?.toString() ?? ''),
                memberCount: Value(_parseInt(m['member_count'], 0)),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(guestGroupsTable, companions));
            break;

          case 'guest_group_memberships':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return GuestGroupMembershipsTableCompanion(
                id: Value(_parseInt(m['id'])),
                guestId: Value(_parseInt(m['guest'] ?? m['guest_id'])),
                groupId: Value(_parseInt(m['group'] ?? m['group_id'])),
                addedAt: Value(_parseDateTime(m['added_at'])),
                version: Value(_parseInt(m['version'], 1)),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(guestGroupMembershipsTable, companions));
            break;

          case 'event_guests':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final name = m['name']?.toString() ?? m['snapshot_name']?.toString() ?? '';
              final phone = m['phone']?.toString() ?? m['snapshot_phone']?.toString() ?? '';
              return EventGuestsTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event'])),
                guestId: Value(_parseNullableInt(m['guest'])),
                name: Value(name),
                phone: Value(phone),
                snapshotName: Value(m['snapshot_name']?.toString() ?? name),
                snapshotPhone: Value(m['snapshot_phone']?.toString() ?? phone),
                allowedCompanions: Value(_parseInt(m['allowed_companions'], 0)),
                confirmedCompanions: Value(_parseInt(m['confirmed_companions'], 0)),
                qrToken: Value(m['qr_token']?.toString() ?? ''),
                rsvpToken: Value(m['rsvp_token']?.toString() ?? ''),
                rsvpStatus: Value(m['rsvp_status']?.toString() ?? 'pending'),
                rsvpSentAt: Value(_parseDateTime(m['rsvp_sent_at'])),
                rsvpRespondedAt: Value(_parseDateTime(m['rsvp_responded_at'])),
                whatsappStatus: Value(m['whatsapp_status']?.toString() ?? 'not_sent'),
                tableId: Value(_parseNullableInt(m['table'])),
                tableNumber: Value(m['table_number']?.toString()),
                isCheckedIn: Value(_parseBool(m['is_checked_in'], false)),
                source: Value(m['source']?.toString() ?? 'manual'),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(eventGuestsTable, companions));
            break;

          case 'tasks':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return TasksTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event'])),
                title: Value(m['title']?.toString() ?? ''),
                description: Value(m['description']?.toString() ?? ''),
                assignedToId: Value(_parseNullableInt(m['assigned_to'])),
                dueDate: Value(_parseDateTime(m['due_date'])),
                isCompleted: Value(_parseBool(m['is_completed'], false)),
                completedAt: Value(_parseDateTime(m['completed_at'])),
                priority: Value(m['priority']?.toString() ?? 'medium'),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(tasksTable, companions));
            break;

          case 'staff_shifts':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return StaffShiftsTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event'])),
                staffId: Value(_parseInt(m['staff'])),
                gateName: Value(m['gate_name']?.toString() ?? ''),
                startTime: Value(_parseDateTime(m['start_time']) ?? DateTime.now()),
                endTime: Value(_parseDateTime(m['end_time']) ?? DateTime.now()),
                instructions: Value(m['instructions']?.toString() ?? ''),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch((b) => b.insertAllOnConflictUpdate(staffShiftsTable, companions));
            break;
        }
      }

      // 3. Update Sync Metadata
      if (cursor != null) {
        final currentMeta = await (select(syncMetadataTable)
              ..where((t) => t.key.equals('sync_state')))
            .getSingleOrNull();

        final now = DateTime.now();
        await into(syncMetadataTable).insertOnConflictUpdate(
          SyncMetadataTableCompanion(
            key: const Value('sync_state'),
            cursor: Value(BigInt.from(cursor)),
            serverTime: Value(serverTime ?? currentMeta?.serverTime),
            lastBootstrapAt: Value(currentMeta?.lastBootstrapAt ?? now),
            lastSyncAt: Value(now),
            directoryMode: Value(directoryMode ?? currentMeta?.directoryMode ?? 'full'),
            directoryTotal: Value(directoryTotal ?? currentMeta?.directoryTotal ?? 0),
          ),
        );
      }
    });
  }

  /// Wipe all data cleanly upon logout or tenant switch to guarantee complete tenant isolation.
  Future<void> wipeAllData() async {
    await transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
  }

  // ---------- REACTIVE UI STREAMS ----------

  Stream<List<LocalEvent>> watchEvents() {
    return (select(eventsTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<LocalEvent?> watchEvent(int id) {
    return (select(eventsTable)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Stream<List<LocalVenue>> watchVenues() {
    return (select(venuesTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<List<LocalTable>> watchTables(int eventId) {
    return (select(tablesTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm(expression: t.tableNumber, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<List<LocalDirectoryGuest>> watchDirectoryGuests() {
    return (select(directoryGuestsTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<List<LocalGuestGroup>> watchGuestGroups() {
    return (select(guestGroupsTable)..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<List<LocalGuestGroupMembership>> watchGuestGroupMemberships() {
    return select(guestGroupMembershipsTable).watch();
  }

  Stream<List<LocalEventGuest>> watchEventGuests(int eventId) {
    return (select(eventGuestsTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<List<LocalTask>> watchTasks(int eventId) {
    return (select(tasksTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm(expression: t.dueDate, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<List<LocalStaffShift>> watchStaffShifts(int eventId) {
    return (select(staffShiftsTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm(expression: t.startTime, mode: OrderingMode.asc)]))
        .watch();
  }

  Stream<LocalSyncMetadata?> watchSyncMetadata() {
    return (select(syncMetadataTable)..where((t) => t.key.equals('sync_state'))).watchSingleOrNull();
  }

  Future<LocalSyncMetadata?> getSyncMetadata() {
    return (select(syncMetadataTable)..where((t) => t.key.equals('sync_state'))).getSingleOrNull();
  }

  // ---------- GATE SCANNER & OFFLINE COMPATIBILITY HELPERS ----------

  /// Look up guest by QR token from local cache
  Future<LocalEventGuest?> getGuestByQrToken(String qrToken) {
    return (select(eventGuestsTable)..where((t) => t.qrToken.equals(qrToken))).getSingleOrNull();
  }

  /// Search cached guests by name or phone for offline manual lookup
  Future<List<LocalEventGuest>> searchGuests(int eventId, String query) {
    return (select(eventGuestsTable)
          ..where((t) =>
              t.eventId.equals(eventId) &
              (t.name.contains(query) | t.phone.contains(query) | t.snapshotName.contains(query))))
        .get();
  }

  /// Mark guest as checked in locally
  Future<int> markGuestCheckedIn(String qrToken) {
    return (update(eventGuestsTable)..where((t) => t.qrToken.equals(qrToken))).write(
      const EventGuestsTableCompanion(isCheckedIn: Value(true)),
    );
  }

  /// Insert or replace pending scan
  Future<int> insertPendingScan(PendingScansCompanion scan) {
    return into(pendingScans).insertOnConflictUpdate(scan);
  }

  /// Get pending scans awaiting sync
  Future<List<PendingScan>> getPendingScans() {
    return (select(pendingScans)..where((t) => t.syncStatus.equals('pending'))).get();
  }

  /// Watch count of pending scans for the FAB badge
  Stream<int> watchPendingScansCount() {
    final countExpr = pendingScans.idempotencyKey.count();
    final query = selectOnly(pendingScans)
      ..addColumns([countExpr])
      ..where(pendingScans.syncStatus.equals('pending'));

    return query.map((row) => row.read(countExpr) ?? 0).watchSingle();
  }

  /// Update scan sync result
  Future<int> updateScanStatus(String idempotencyKey, String status, {String? error}) {
    return (update(pendingScans)..where((t) => t.idempotencyKey.equals(idempotencyKey))).write(
      PendingScansCompanion(
        syncStatus: Value(status),
        errorMessage: Value(error),
      ),
    );
  }
}

// ==========================================
// VALUE PARSING HELPERS
// ==========================================

DateTime? _parseDateTime(dynamic val) {
  if (val == null) return null;
  if (val is DateTime) return val;
  if (val is String && val.isNotEmpty) {
    try {
      return DateTime.parse(val);
    } catch (_) {}
  }
  return null;
}

double? _parseDouble(dynamic val) {
  if (val == null) return null;
  if (val is num) return val.toDouble();
  if (val is String && val.isNotEmpty) {
    return double.tryParse(val);
  }
  return null;
}

int _parseInt(dynamic val, [int fallback = 0]) {
  if (val == null) return fallback;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String && val.isNotEmpty) {
    return int.tryParse(val) ?? fallback;
  }
  return fallback;
}

int? _parseNullableInt(dynamic val) {
  if (val == null) return null;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String && val.isNotEmpty) {
    return int.tryParse(val);
  }
  return null;
}

bool _parseBool(dynamic val, [bool fallback = false]) {
  if (val == null) return fallback;
  if (val is bool) return val;
  if (val is num) return val != 0;
  if (val is String) {
    return val.toLowerCase() == 'true' || val == '1';
  }
  return fallback;
}
