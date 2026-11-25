import 'dart:convert';
import 'package:uuid/uuid.dart';

/// Immutable model representing an assigned or suggested staff member in an event draft.
class DraftStaffAssignment {
  final int staffId;
  final String staffName;
  final String staffPhone;
  final String role;
  final List<String> capabilities;
  final String gateName;
  final DateTime? shiftStart;
  final DateTime? shiftEnd;
  final String instructions;
  final bool included;
  final String? reason;
  final bool hasConflict;
  final Map<String, dynamic>? conflictDetails;

  const DraftStaffAssignment({
    required this.staffId,
    required this.staffName,
    this.staffPhone = '',
    required this.role,
    this.capabilities = const [],
    this.gateName = '',
    this.shiftStart,
    this.shiftEnd,
    this.instructions = '',
    this.included = true,
    this.reason,
    this.hasConflict = false,
    this.conflictDetails,
  });

  DraftStaffAssignment copyWith({
    int? staffId,
    String? staffName,
    String? staffPhone,
    String? role,
    List<String>? capabilities,
    String? gateName,
    DateTime? shiftStart,
    DateTime? shiftEnd,
    String? instructions,
    bool? included,
    String? reason,
    bool? hasConflict,
    Map<String, dynamic>? conflictDetails,
  }) {
    return DraftStaffAssignment(
      staffId: staffId ?? this.staffId,
      staffName: staffName ?? this.staffName,
      staffPhone: staffPhone ?? this.staffPhone,
      role: role ?? this.role,
      capabilities: capabilities ?? this.capabilities,
      gateName: gateName ?? this.gateName,
      shiftStart: shiftStart ?? this.shiftStart,
      shiftEnd: shiftEnd ?? this.shiftEnd,
      instructions: instructions ?? this.instructions,
      included: included ?? this.included,
      reason: reason ?? this.reason,
      hasConflict: hasConflict ?? this.hasConflict,
      conflictDetails: conflictDetails ?? this.conflictDetails,
    );
  }

  Map<String, dynamic> toJson() => {
        'staff_id': staffId,
        'staff_name': staffName,
        'staff_phone': staffPhone,
        'role': role,
        'capabilities': capabilities,
        'gate_name': gateName,
        'shift_start': shiftStart?.toIso8601String(),
        'shift_end': shiftEnd?.toIso8601String(),
        'instructions': instructions,
        'included': included,
        'reason': reason,
        'has_conflict': hasConflict,
        'conflict_details': conflictDetails,
      };

  factory DraftStaffAssignment.fromJson(Map<String, dynamic> json) {
    return DraftStaffAssignment(
      staffId: json['staff_id'] as int? ?? 0,
      staffName: json['staff_name'] as String? ?? '',
      staffPhone: json['staff_phone'] as String? ?? '',
      role: json['role'] as String? ?? 'gate_scanner',
      capabilities: (json['capabilities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      gateName: json['gate_name'] as String? ?? '',
      shiftStart: json['shift_start'] != null
          ? DateTime.tryParse(json['shift_start'] as String)
          : null,
      shiftEnd: json['shift_end'] != null
          ? DateTime.tryParse(json['shift_end'] as String)
          : null,
      instructions: json['instructions'] as String? ?? '',
      included: json['included'] as bool? ?? true,
      reason: json['reason'] as String?,
      hasConflict: json['has_conflict'] as bool? ?? false,
      conflictDetails: json['conflict_details'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toRequestPayload() => {
        'staff_id': staffId,
        'role': role,
        'capabilities': capabilities,
        'gate_name': gateName,
        'shift_start': shiftStart?.toUtc().toIso8601String(),
        'shift_end': shiftEnd?.toUtc().toIso8601String(),
        'instructions': instructions,
      };
}

/// Immutable model representing a guest in the local draft.
class DraftGuest {
  final int? guestId; // Nullable if quick-added/imported without directory id yet
  final String snapshotName;
  final String snapshotPhone;
  final int allowedCompanions;
  final int confirmedCompanions;
  final String rsvpStatus; // 'pending', 'confirmed', 'declined'
  final int? groupId;
  final String? groupName;
  final String? tableNumber;
  final bool seatLocked;
  final String source; // 'directory', 'quick_add', 'contacts'

  const DraftGuest({
    this.guestId,
    required this.snapshotName,
    required this.snapshotPhone,
    this.allowedCompanions = 0,
    this.confirmedCompanions = 0,
    this.rsvpStatus = 'pending',
    this.groupId,
    this.groupName,
    this.tableNumber,
    this.seatLocked = false,
    this.source = 'directory',
  });

  /// Unique client-side key for referencing this guest across tables and seating.
  String get clientKey => guestId != null ? 'id_$guestId' : 'phone_$snapshotPhone';

  DraftGuest copyWith({
    int? guestId,
    String? snapshotName,
    String? snapshotPhone,
    int? allowedCompanions,
    int? confirmedCompanions,
    String? rsvpStatus,
    int? groupId,
    String? groupName,
    String? tableNumber,
    bool clearTableNumber = false,
    bool? seatLocked,
    String? source,
  }) {
    return DraftGuest(
      guestId: guestId ?? this.guestId,
      snapshotName: snapshotName ?? this.snapshotName,
      snapshotPhone: snapshotPhone ?? this.snapshotPhone,
      allowedCompanions: allowedCompanions ?? this.allowedCompanions,
      confirmedCompanions: confirmedCompanions ?? this.confirmedCompanions,
      rsvpStatus: rsvpStatus ?? this.rsvpStatus,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      tableNumber: clearTableNumber ? null : (tableNumber ?? this.tableNumber),
      seatLocked: seatLocked ?? this.seatLocked,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toJson() => {
        'guest_id': guestId,
        'snapshot_name': snapshotName,
        'snapshot_phone': snapshotPhone,
        'allowed_companions': allowedCompanions,
        'confirmed_companions': confirmedCompanions,
        'rsvp_status': rsvpStatus,
        'group_id': groupId,
        'group_name': groupName,
        'table_number': tableNumber,
        'seat_locked': seatLocked,
        'source': source,
      };

  factory DraftGuest.fromJson(Map<String, dynamic> json) {
    return DraftGuest(
      guestId: json['guest_id'] as int?,
      snapshotName: json['snapshot_name'] as String? ?? '',
      snapshotPhone: json['snapshot_phone'] as String? ?? '',
      allowedCompanions: json['allowed_companions'] as int? ?? 0,
      confirmedCompanions: json['confirmed_companions'] as int? ?? 0,
      rsvpStatus: json['rsvp_status'] as String? ?? 'pending',
      groupId: json['group_id'] as int?,
      groupName: json['group_name'] as String?,
      tableNumber: json['table_number'] as String?,
      seatLocked: json['seat_locked'] as bool? ?? false,
      source: json['source'] as String? ?? 'directory',
    );
  }

  Map<String, dynamic> toRequestPayload() => {
        if (guestId != null) 'guest_id': guestId,
        'snapshot_name': snapshotName,
        'snapshot_phone': snapshotPhone,
        'allowed_companions': allowedCompanions,
        if (tableNumber != null && tableNumber!.isNotEmpty) 'table_number': tableNumber,
        'seat_locked': seatLocked,
      };
}

/// Immutable model representing a table in the local draft.
class DraftTable {
  final String tableNumber;
  final String name;
  final int capacity;
  final String shape; // 'round', 'rect'
  final String zone;
  final double? posX;
  final double? posY;

  const DraftTable({
    required this.tableNumber,
    required this.name,
    required this.capacity,
    this.shape = 'round',
    this.zone = '',
    this.posX,
    this.posY,
  });

  DraftTable copyWith({
    String? tableNumber,
    String? name,
    int? capacity,
    String? shape,
    String? zone,
    double? posX,
    double? posY,
  }) {
    return DraftTable(
      tableNumber: tableNumber ?? this.tableNumber,
      name: name ?? this.name,
      capacity: capacity ?? this.capacity,
      shape: shape ?? this.shape,
      zone: zone ?? this.zone,
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
    );
  }

  Map<String, dynamic> toJson() => {
        'table_number': tableNumber,
        'name': name,
        'capacity': capacity,
        'shape': shape,
        'zone': zone,
        'pos_x': posX,
        'pos_y': posY,
      };

  factory DraftTable.fromJson(Map<String, dynamic> json) {
    return DraftTable(
      tableNumber: json['table_number']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      capacity: json['capacity'] as int? ?? 10,
      shape: json['shape'] as String? ?? 'round',
      zone: json['zone'] as String? ?? '',
      posX: (json['pos_x'] as num?)?.toDouble(),
      posY: (json['pos_y'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toRequestPayload() => {
        'table_number': tableNumber,
        'name': name,
        'capacity': capacity,
        'shape': shape,
        'zone': zone,
        if (posX != null) 'pos_x': posX,
        if (posY != null) 'pos_y': posY,
      };
}

/// The entire in-memory state of the event creation wizard.
class EventDraftPayload {
  final String title;
  final String description;
  final int? venueId;
  final String venueName;
  final String venueAddress;
  final DateTime? date;
  final DateTime? endsAt;
  final int expectedGuests;
  final bool publish;
  final List<DraftStaffAssignment> staff;
  final List<DraftGuest> guests;
  final List<DraftTable> tables;

  const EventDraftPayload({
    this.title = '',
    this.description = '',
    this.venueId,
    this.venueName = '',
    this.venueAddress = '',
    this.date,
    this.endsAt,
    this.expectedGuests = 0,
    this.publish = false,
    this.staff = const [],
    this.guests = const [],
    this.tables = const [],
  });

  EventDraftPayload copyWith({
    String? title,
    String? description,
    int? venueId,
    bool clearVenueId = false,
    String? venueName,
    String? venueAddress,
    DateTime? date,
    DateTime? endsAt,
    int? expectedGuests,
    bool? publish,
    List<DraftStaffAssignment>? staff,
    List<DraftGuest>? guests,
    List<DraftTable>? tables,
  }) {
    return EventDraftPayload(
      title: title ?? this.title,
      description: description ?? this.description,
      venueId: clearVenueId ? null : (venueId ?? this.venueId),
      venueName: venueName ?? this.venueName,
      venueAddress: venueAddress ?? this.venueAddress,
      date: date ?? this.date,
      endsAt: endsAt ?? this.endsAt,
      expectedGuests: expectedGuests ?? this.expectedGuests,
      publish: publish ?? this.publish,
      staff: staff ?? this.staff,
      guests: guests ?? this.guests,
      tables: tables ?? this.tables,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'venue_id': venueId,
        'venue_name': venueName,
        'venue_address': venueAddress,
        'date': date?.toIso8601String(),
        'ends_at': endsAt?.toIso8601String(),
        'expected_guests': expectedGuests,
        'publish': publish,
        'staff': staff.map((s) => s.toJson()).toList(),
        'guests': guests.map((g) => g.toJson()).toList(),
        'tables': tables.map((t) => t.toJson()).toList(),
      };

  factory EventDraftPayload.fromJson(Map<String, dynamic> json) {
    return EventDraftPayload(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      venueId: json['venue_id'] as int?,
      venueName: json['venue_name'] as String? ?? '',
      venueAddress: json['venue_address'] as String? ?? '',
      date: json['date'] != null ? DateTime.tryParse(json['date'] as String) : null,
      endsAt: json['ends_at'] != null ? DateTime.tryParse(json['ends_at'] as String) : null,
      expectedGuests: json['expected_guests'] as int? ?? 0,
      publish: json['publish'] as bool? ?? false,
      staff: (json['staff'] as List<dynamic>?)
              ?.map((e) => DraftStaffAssignment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      guests: (json['guests'] as List<dynamic>?)
              ?.map((e) => DraftGuest.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      tables: (json['tables'] as List<dynamic>?)
              ?.map((e) => DraftTable.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toRequestPayload({required String draftId}) => {
        'draft_id': draftId,
        'publish': publish,
        'event': {
          'title': title,
          'description': description,
          'venue_id': venueId,
          'date': date?.toUtc().toIso8601String(),
          'ends_at': endsAt?.toUtc().toIso8601String(),
          'expected_guests': expectedGuests,
        },
        'staff': staff.where((s) => s.included).map((s) => s.toRequestPayload()).toList(),
        'guests': guests.map((g) => g.toRequestPayload()).toList(),
        'tables': tables.map((t) => t.toRequestPayload()).toList(),
      };
}

/// Typed immutable root wrapper for drafts persisted in SQLite.
class EventDraft {
  final String draftId;
  final EventDraftPayload payload;
  final int currentStep; // 0..4 (0-based in UI)
  final DateTime createdAt;
  final DateTime updatedAt;
  final String tenantSlug;
  final Map<String, dynamic>? sourceContext;

  const EventDraft({
    required this.draftId,
    required this.payload,
    this.currentStep = 0,
    required this.createdAt,
    required this.updatedAt,
    required this.tenantSlug,
    this.sourceContext,
  });

  factory EventDraft.create({
    String? draftId,
    String tenantSlug = '',
    Map<String, dynamic>? sourceContext,
    EventDraftPayload? initialPayload,
  }) {
    final now = DateTime.now();
    return EventDraft(
      draftId: draftId ?? const Uuid().v4(),
      payload: initialPayload ?? const EventDraftPayload(),
      currentStep: 0,
      createdAt: now,
      updatedAt: now,
      tenantSlug: tenantSlug,
      sourceContext: sourceContext,
    );
  }

  EventDraft copyWith({
    String? draftId,
    EventDraftPayload? payload,
    int? currentStep,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? tenantSlug,
    Map<String, dynamic>? sourceContext,
  }) {
    return EventDraft(
      draftId: draftId ?? this.draftId,
      payload: payload ?? this.payload,
      currentStep: currentStep ?? this.currentStep,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tenantSlug: tenantSlug ?? this.tenantSlug,
      sourceContext: sourceContext ?? this.sourceContext,
    );
  }

  Map<String, dynamic> toJson() => {
        'draft_id': draftId,
        'payload': payload.toJson(),
        'current_step': currentStep,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'tenant_slug': tenantSlug,
        'source_context': sourceContext,
      };

  factory EventDraft.fromJson(Map<String, dynamic> json) {
    return EventDraft(
      draftId: json['draft_id'] as String? ?? const Uuid().v4(),
      payload: json['payload'] != null
          ? EventDraftPayload.fromJson(json['payload'] as Map<String, dynamic>)
          : const EventDraftPayload(),
      currentStep: json['current_step'] as int? ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      tenantSlug: json['tenant_slug'] as String? ?? '',
      sourceContext: json['source_context'] as Map<String, dynamic>?,
    );
  }

  String serializePayload() => jsonEncode(payload.toJson());

  static EventDraftPayload deserializePayload(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      return EventDraftPayload.fromJson(decoded);
    } catch (_) {
      return const EventDraftPayload();
    }
  }
}
