import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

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
  BoolColumn get detailsChangedAfterInvite =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  TextColumn get cancelReason => text().withDefault(const Constant(''))();
  IntColumn get venueId => integer().nullable()();
  TextColumn get venueName => text().withDefault(const Constant(''))();
  TextColumn get venueAddress => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get status => text().withDefault(const Constant('upcoming'))();
  TextColumn get accessMode =>
      text().withDefault(const Constant('personal_invites'))();
  TextColumn get invitationConfigJson =>
      text().withDefault(const Constant('{}'))();

  // Denormalized guest summary counts for zero-request instant UI rendering
  IntColumn get totalGuests => integer().withDefault(const Constant(0))();
  IntColumn get confirmedGuests => integer().withDefault(const Constant(0))();
  IntColumn get declinedGuests => integer().withDefault(const Constant(0))();
  IntColumn get pendingGuests => integer().withDefault(const Constant(0))();
  IntColumn get checkedInGuests => integer().withDefault(const Constant(0))();
  IntColumn get confirmedPeople => integer().withDefault(const Constant(0))();
  IntColumn get createdById => integer().nullable()();
  BoolColumn get isSupervised => boolean().withDefault(const Constant(false))();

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
  BoolColumn get doNotMessage => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get groupIds => text().withDefault(
    const Constant('[]'),
  )(); // Serialized JSON array of IDs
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
  IntColumn get confirmedCompanions =>
      integer().withDefault(const Constant(0))();
  TextColumn get qrToken => text()();
  TextColumn get rsvpToken => text().withDefault(const Constant(''))();
  TextColumn get rsvpStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get rsvpSentAt => dateTime().nullable()();
  DateTimeColumn get rsvpRespondedAt => dateTime().nullable()();
  TextColumn get whatsappStatus =>
      text().withDefault(const Constant('not_sent'))();
  TextColumn get whatsappError => text().withDefault(const Constant(''))();
  DateTimeColumn get whatsappSentAt => dateTime().nullable()();
  DateTimeColumn get whatsappDeliveredAt => dateTime().nullable()();
  DateTimeColumn get whatsappReadAt => dateTime().nullable()();
  DateTimeColumn get whatsappFailedAt => dateTime().nullable()();
  TextColumn get rsvpSource => text().withDefault(const Constant('manual'))();
  BoolColumn get doNotMessage => boolean().withDefault(const Constant(false))();
  IntColumn get tableId => integer().nullable()();
  TextColumn get tableNumber => text().nullable()();
  BoolColumn get isCheckedIn => boolean().withDefault(const Constant(false))();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {qrToken},
  ];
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

@DataClassName('LocalStaff')
class StaffTable extends Table {
  @override
  String? get tableName => 'staff';

  IntColumn get id => integer()();
  TextColumn get username => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get fullName => text()();
  TextColumn get phoneNumber => text().withDefault(const Constant(''))();
  TextColumn get role => text().withDefault(const Constant('staff'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get status => text().withDefault(const Constant('invited'))();
  IntColumn get assignedEventsCount =>
      integer().withDefault(const Constant(0))();
  TextColumn get assignedEventIds => text().withDefault(
    const Constant('[]'),
  )(); // Serialized JSON array of IDs
  DateTimeColumn get invitedAt => dateTime().nullable()();
  DateTimeColumn get lastLogin => dateTime().nullable()();
  DateTimeColumn get disabledAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  BoolColumn get mustChangePassword =>
      boolean().withDefault(const Constant(false))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalEventAssignment')
class MyEventAssignmentsTable extends Table {
  @override
  String? get tableName => 'my_event_assignments';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  IntColumn get staffId => integer()();
  TextColumn get role => text()();
  TextColumn get capabilities => text().withDefault(const Constant('[]'))();
  TextColumn get gateName => text().withDefault(const Constant(''))();
  DateTimeColumn get shiftStart => dateTime().nullable()();
  DateTimeColumn get shiftEnd => dateTime().nullable()();
  TextColumn get instructions => text().withDefault(const Constant(''))();
  TextColumn get responseStatus =>
      text().withDefault(const Constant('accepted'))();
  TextColumn get declineReasonCode => text().nullable()();
  TextColumn get declineNote => text().nullable()();
  DateTimeColumn get declinedAt => dateTime().nullable()();
  DateTimeColumn get respondedAt => dateTime().nullable()();
  DateTimeColumn get notifiedAt => dateTime().nullable()();
  DateTimeColumn get seenAt => dateTime().nullable()();
  DateTimeColumn get acceptedAt => dateTime().nullable()();
  TextColumn get staffName => text().withDefault(const Constant(''))();
  TextColumn get staffPhone => text().withDefault(const Constant(''))();
  IntColumn get replacedById => integer().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalCheckInLog')
class CheckInLogsTable extends Table {
  @override
  String? get tableName => 'checkin_logs';

  IntColumn get id => integer()();
  IntColumn get guestId => integer().nullable()();
  TextColumn get guestName => text().withDefault(const Constant(''))();
  IntColumn get passId => integer().nullable()();
  IntColumn get partySize => integer().withDefault(const Constant(1))();
  TextColumn get source => text().withDefault(const Constant('scan'))();
  IntColumn get staffId => integer().nullable()();
  TextColumn get staffName => text().withDefault(const Constant(''))();
  IntColumn get companionsCount => integer().withDefault(const Constant(0))();
  TextColumn get idempotencyKey => text().withDefault(const Constant(''))();
  DateTimeColumn get scannedAt => dateTime().nullable()();
  TextColumn get gateName => text().withDefault(const Constant(''))();
  DateTimeColumn get timestamp => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalEventHost')
class EventHostsTable extends Table {
  @override
  String? get tableName => 'event_hosts';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalEventPass')
class EventPassesTable extends Table {
  @override
  String? get tableName => 'event_passes';

  IntColumn get id => integer()();
  IntColumn get eventId => integer()();
  IntColumn get hostId => integer().nullable()();
  TextColumn get token => text()();
  TextColumn get previousToken => text().nullable()();
  TextColumn get label => text().withDefault(const Constant(''))();
  IntColumn get quota => integer().nullable()();
  DateTimeColumn get validFrom => dateTime().nullable()();
  DateTimeColumn get validUntil => dateTime().nullable()();
  DateTimeColumn get revokedAt => dateTime().nullable()();
  IntColumn get enteredCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get cardSentAt => dateTime().nullable()();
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
  TextColumn get syncStatus => text().withDefault(
    const Constant('pending'),
  )(); // pending, synced, duplicate, failed
  TextColumn get errorMessage => text().nullable()();

  @override
  Set<Column> get primaryKey => {idempotencyKey};
}

class PendingPassEntries extends Table {
  TextColumn get idempotencyKey => text()();
  IntColumn get eventId => integer()();
  TextColumn get passToken => text()();
  IntColumn get partySize => integer().withDefault(const Constant(1))();
  TextColumn get source => text().withDefault(const Constant('scan'))();
  DateTimeColumn get scannedAt => dateTime()();
  TextColumn get gateName => text().withDefault(const Constant(''))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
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
  TextColumn get status => text().withDefault(
    const Constant('pending'),
  )(); // pending, in_flight, failed
  TextColumn get errorMessage => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {idempotencyKey},
  ];
}

@DataClassName('LocalLoadedRange')
class LoadedRangesTable extends Table {
  @override
  String? get tableName => 'loaded_ranges';

  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  DateTimeColumn get loadedAt => dateTime()();
}

@DataClassName('LocalNotification')
class NotificationsTable extends Table {
  @override
  String? get tableName => 'notifications';

  IntColumn get id => integer()();
  IntColumn get recipientId => integer()();
  TextColumn get type => text()();
  TextColumn get params => text().withDefault(const Constant('{}'))();
  IntColumn get eventId => integer().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get readAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalEventDraft')
class EventDraftsTable extends Table {
  @override
  String? get tableName => 'event_drafts';

  TextColumn get draftId => text()(); // UUID v4, acts as draft ID and idempotency key
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();
  IntColumn get currentStep => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get tenantSlug => text()();
  TextColumn get sourceContext => text().nullable()(); // JSON string for calendar slot prefill

  @override
  Set<Column> get primaryKey => {draftId};
}

// ==========================================
// DRIFT DATABASE IMPLEMENTATION
// ==========================================

class EventStaffWithDetails {
  final LocalEventAssignment assignment;
  final LocalStaff? staff;

  const EventStaffWithDetails({required this.assignment, this.staff});

  int get staffId => assignment.staffId;
  String get displayName {
    final fromStaff = staff?.fullName.trim() ?? '';
    if (fromStaff.isNotEmpty) return fromStaff;
    final fromAssign = assignment.staffName.trim();
    if (fromAssign.isNotEmpty) return fromAssign;
    final uname = staff?.username.trim() ?? '';
    if (uname.isNotEmpty) return uname;
    return 'Staff #${assignment.staffId}';
  }

  String get phone {
    final fromAssign = assignment.staffPhone.trim();
    if (fromAssign.isNotEmpty) return fromAssign;
    return staff?.phoneNumber.trim() ?? '';
  }

  String get initials {
    final clean = displayName.trim();
    if (clean.isEmpty) return 'S';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${String.fromCharCode(parts[0].runes.first)}${String.fromCharCode(parts[1].runes.first)}'.toUpperCase();
    }
    return String.fromCharCode(clean.runes.first).toUpperCase();
  }
}

@DriftDatabase(
  tables: [
    VenuesTable,
    EventsTable,
    TablesTable,
    DirectoryGuestsTable,
    GuestGroupsTable,
    GuestGroupMembershipsTable,
    EventGuestsTable,
    TasksTable,
    StaffShiftsTable,
    StaffTable,
    MyEventAssignmentsTable,
    EventHostsTable,
    EventPassesTable,
    CheckInLogsTable,
    PendingScans,
    PendingPassEntries,
    SyncMetadataTable,
    OutboxMutationsTable,
    LoadedRangesTable,
    NotificationsTable,
    EventDraftsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 13;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'guestflow_events_db');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_events_calendar_range ON events (date, ends_at, venue_id, status);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_assignments_event_staff ON my_event_assignments (event_id, staff_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_checkin_logs_guest ON checkin_logs (guest_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_checkin_logs_pass ON checkin_logs (pass_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_event_passes_token ON event_passes (token);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_event_passes_event ON event_passes (event_id);',
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        for (final table in allTables) {
          await m.deleteTable(table.actualTableName);
          await m.createTable(table);
        }
      } else {
        if (from < 3) {
          await m.createTable(staffTable);
        }
        if (from < 4) {
          await m.createTable(loadedRangesTable);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_events_calendar_range ON events (date, ends_at, venue_id, status);',
          );
        }
        if (from < 5) {
          await m.createTable(notificationsTable);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_notifications_recipient_read ON notifications (recipient_id, is_read, created_at DESC);',
          );
        }
        if (from < 6) {
          await m.createTable(myEventAssignmentsTable);
          await m.createTable(checkInLogsTable);
          await m.addColumn(eventsTable, eventsTable.createdById);
          await m.addColumn(eventsTable, eventsTable.isSupervised);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_assignments_event_staff ON my_event_assignments (event_id, staff_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_checkin_logs_guest ON checkin_logs (guest_id);',
          );
        }
        if (from < 7) {
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN response_status TEXT NOT NULL DEFAULT 'accepted';");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN decline_reason_code TEXT;");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN decline_note TEXT;");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN declined_at INTEGER;");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN responded_at INTEGER;");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN notified_at INTEGER;");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN seen_at INTEGER;");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN staff_name TEXT NOT NULL DEFAULT '';");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN staff_phone TEXT NOT NULL DEFAULT '';");
          await customStatement("ALTER TABLE my_event_assignments ADD COLUMN replaced_by_id INTEGER;");
        }
        if (from < 8) {
          await m.createTable(eventDraftsTable);
        }
        if (from < 9) {
          await customStatement(
            'ALTER TABLE my_event_assignments ADD COLUMN accepted_at INTEGER;',
          );
        }
        if (from < 10) {
          await customStatement(
            "ALTER TABLE events ADD COLUMN access_mode TEXT NOT NULL DEFAULT 'personal_invites';",
          );
          await customStatement('''
            CREATE TABLE IF NOT EXISTS checkin_logs_v10 (
              id INTEGER NOT NULL PRIMARY KEY,
              guest_id INTEGER NULL,
              guest_name TEXT NOT NULL DEFAULT '',
              pass_id INTEGER NULL,
              party_size INTEGER NOT NULL DEFAULT 1,
              source TEXT NOT NULL DEFAULT 'scan',
              staff_id INTEGER NULL,
              staff_name TEXT NOT NULL DEFAULT '',
              companions_count INTEGER NOT NULL DEFAULT 0,
              idempotency_key TEXT NOT NULL DEFAULT '',
              scanned_at INTEGER NULL,
              gate_name TEXT NOT NULL DEFAULT '',
              timestamp INTEGER NOT NULL
            );
          ''');
          await customStatement('''
            INSERT INTO checkin_logs_v10 (
              id, guest_id, guest_name, staff_id, staff_name,
              companions_count, idempotency_key, scanned_at, gate_name, timestamp
            )
            SELECT
              id, guest_id, guest_name, staff_id, staff_name,
              companions_count, idempotency_key, scanned_at, gate_name, timestamp
            FROM checkin_logs;
          ''');
          await customStatement('DROP TABLE checkin_logs;');
          await customStatement('ALTER TABLE checkin_logs_v10 RENAME TO checkin_logs;');
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_checkin_logs_guest ON checkin_logs (guest_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_checkin_logs_pass ON checkin_logs (pass_id);',
          );
          await m.createTable(eventHostsTable);
          await m.createTable(eventPassesTable);
          await m.createTable(pendingPassEntries);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_event_passes_token ON event_passes (token);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_event_passes_event ON event_passes (event_id);',
          );
        }
        if (from < 11) {
          await customStatement(
            "ALTER TABLE events ADD COLUMN invitation_config_json TEXT NOT NULL DEFAULT '{}';",
          );
        }
        if (from < 12) {
          await customStatement(
            "ALTER TABLE event_guests ADD COLUMN whatsapp_error TEXT NOT NULL DEFAULT '';",
          );
          await customStatement(
            'ALTER TABLE event_guests ADD COLUMN whatsapp_sent_at INTEGER;',
          );
          await customStatement(
            'ALTER TABLE event_guests ADD COLUMN whatsapp_delivered_at INTEGER;',
          );
          await customStatement(
            'ALTER TABLE event_guests ADD COLUMN whatsapp_read_at INTEGER;',
          );
          await customStatement(
            'ALTER TABLE event_guests ADD COLUMN whatsapp_failed_at INTEGER;',
          );
          await customStatement(
            "ALTER TABLE event_guests ADD COLUMN rsvp_source TEXT NOT NULL DEFAULT 'manual';",
          );
        }
        if (from < 13) {
          await customStatement(
            'ALTER TABLE directory_guests ADD COLUMN do_not_message INTEGER NOT NULL DEFAULT 0;',
          );
          await customStatement(
            'ALTER TABLE event_guests ADD COLUMN do_not_message INTEGER NOT NULL DEFAULT 0;',
          );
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
        final ids = rawIds
            .map((e) => _parseInt(e))
            .where((e) => e > 0)
            .toList();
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
            await (delete(
              directoryGuestsTable,
            )..where((t) => t.id.isIn(ids))).go();
            break;
          case 'guest_groups':
            await (delete(guestGroupsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'guest_group_memberships':
            await (delete(
              guestGroupMembershipsTable,
            )..where((t) => t.id.isIn(ids))).go();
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
          case 'staff':
            await (delete(staffTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'event_staff':
            await (delete(myEventAssignmentsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'event_hosts':
            await (delete(eventHostsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'event_passes':
            await (delete(eventPassesTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'checkin_logs':
            await (delete(checkInLogsTable)..where((t) => t.id.isIn(ids))).go();
            break;
          case 'notifications':
            await (delete(notificationsTable)..where((t) => t.id.isIn(ids))).go();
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
            await batch(
              (b) => b.insertAllOnConflictUpdate(venuesTable, companions),
            );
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
                detailsChangedAfterInvite: Value(
                  _parseBool(m['details_changed_after_invite'], false),
                ),
                cancelledAt: Value(_parseDateTime(m['cancelled_at'])),
                cancelReason: Value(m['cancel_reason']?.toString() ?? ''),
                venueId: Value(
                  m['venue'] is Map
                      ? _parseNullableInt(m['venue']['id'])
                      : _parseNullableInt(m['venue_id'] ?? m['venue']),
                ),
                venueName: Value(m['venue_name']?.toString() ?? ''),
                venueAddress: Value(m['venue_address']?.toString() ?? ''),
                isActive: Value(_parseBool(m['is_active'], true)),
                status: Value(m['status']?.toString() ?? 'upcoming'),
                accessMode: Value(
                  m['access_mode']?.toString() ?? 'personal_invites',
                ),
                invitationConfigJson: Value(
                  m['invitation_config'] is Map
                      ? jsonEncode(m['invitation_config'])
                      : (m['invitation_config'] is String &&
                                (m['invitation_config'] as String).isNotEmpty
                            ? m['invitation_config'] as String
                            : '{}'),
                ),
                totalGuests: Value(
                  _parseInt(
                    summary?['total_guests'] ??
                        summary?['invited_count'] ??
                        m['total_guests'],
                    0,
                  ),
                ),
                confirmedGuests: Value(
                  _parseInt(summary?['confirmed'] ?? m['confirmed_guests'], 0),
                ),
                declinedGuests: Value(
                  _parseInt(summary?['declined'] ?? m['declined_guests'], 0),
                ),
                pendingGuests: Value(
                  _parseInt(summary?['pending'] ?? m['pending_guests'], 0),
                ),
                checkedInGuests: Value(
                  _parseInt(
                    summary?['checked_in'] ?? m['checked_in_guests'],
                    0,
                  ),
                ),
                confirmedPeople: Value(
                  _parseInt(
                    summary?['confirmed_people'] ??
                        summary?['confirmed_total'] ??
                        m['confirmed_people'],
                    0,
                  ),
                ),
                createdById: Value(
                  m['created_by'] is Map
                      ? _parseNullableInt(m['created_by']['id'])
                      : _parseNullableInt(m['created_by_id'] ?? m['created_by']),
                ),
                isSupervised: Value(_parseBool(m['is_supervised'], false)),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(eventsTable, companions),
            );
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
            await batch(
              (b) => b.insertAllOnConflictUpdate(tablesTable, companions),
            );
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
                doNotMessage: Value(_parseBool(m['do_not_message'], false)),
                isActive: Value(_parseBool(m['is_active'], true)),
                groupIds: Value(groupIdsJson),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) =>
                  b.insertAllOnConflictUpdate(directoryGuestsTable, companions),
            );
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
            await batch(
              (b) => b.insertAllOnConflictUpdate(guestGroupsTable, companions),
            );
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
            await batch(
              (b) => b.insertAllOnConflictUpdate(
                guestGroupMembershipsTable,
                companions,
              ),
            );
            break;

          case 'event_guests':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final name =
                  m['name']?.toString() ?? m['snapshot_name']?.toString() ?? '';
              final phone =
                  m['phone']?.toString() ??
                  m['snapshot_phone']?.toString() ??
                  '';
              final parsedEventId = _parseInt(
                m['event'] is Map ? m['event']['id'] : (m['event'] ?? m['event_id']),
              );
              final parsedTableId = _parseNullableInt(
                m['table'] is Map ? m['table']['id'] : (m['table'] ?? m['table_id']),
              );
              final tableNum = m['table_number']?.toString() ??
                  m['table_name']?.toString() ??
                  (m['table'] is Map ? m['table']['table_number']?.toString() : null);

              return EventGuestsTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(parsedEventId),
                guestId: Value(_parseNullableInt(m['guest'])),
                name: Value(name),
                phone: Value(phone),
                snapshotName: Value(m['snapshot_name']?.toString() ?? name),
                snapshotPhone: Value(m['snapshot_phone']?.toString() ?? phone),
                allowedCompanions: Value(_parseInt(m['allowed_companions'], 0)),
                confirmedCompanions: Value(
                  _parseInt(m['confirmed_companions'], 0),
                ),
                qrToken: Value(m['qr_token']?.toString() ?? ''),
                rsvpToken: Value(m['rsvp_token']?.toString() ?? ''),
                rsvpStatus: Value(m['rsvp_status']?.toString() ?? 'pending'),
                rsvpSentAt: Value(_parseDateTime(m['rsvp_sent_at'])),
                rsvpRespondedAt: Value(_parseDateTime(m['rsvp_responded_at'])),
                whatsappStatus: Value(
                  m['whatsapp_status']?.toString() ?? 'not_sent',
                ),
                whatsappError: Value(
                  m['whatsapp_error']?.toString() ?? '',
                ),
                whatsappSentAt: Value(
                  _parseDateTime(m['whatsapp_sent_at']),
                ),
                whatsappDeliveredAt: Value(
                  _parseDateTime(m['whatsapp_delivered_at']),
                ),
                whatsappReadAt: Value(
                  _parseDateTime(m['whatsapp_read_at']),
                ),
                whatsappFailedAt: Value(
                  _parseDateTime(m['whatsapp_failed_at']),
                ),
                rsvpSource: Value(
                  m['rsvp_source']?.toString() ?? 'manual',
                ),
                doNotMessage: Value(_parseBool(m['do_not_message'], false)),
                tableId: Value(parsedTableId),
                tableNumber: Value(tableNum),
                isCheckedIn: Value(_parseBool(m['is_checked_in'], false)),
                source: Value(m['source']?.toString() ?? 'manual'),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(eventGuestsTable, companions),
            );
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
            await batch(
              (b) => b.insertAllOnConflictUpdate(tasksTable, companions),
            );
            break;

          case 'staff_shifts':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return StaffShiftsTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event'])),
                staffId: Value(_parseInt(m['staff'])),
                gateName: Value(m['gate_name']?.toString() ?? ''),
                startTime: Value(
                  _parseDateTime(m['start_time']) ?? DateTime.now(),
                ),
                endTime: Value(_parseDateTime(m['end_time']) ?? DateTime.now()),
                instructions: Value(m['instructions']?.toString() ?? ''),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(staffShiftsTable, companions),
            );
            break;

          case 'staff':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              List<dynamic> eventIds = [];
              if (m['assigned_event_ids'] is List) {
                eventIds = m['assigned_event_ids'] as List;
              } else if (m['assigned_events'] is List) {
                eventIds = (m['assigned_events'] as List)
                    .map((e) => e is Map ? e['id'] : e)
                    .where((e) => e != null)
                    .toList();
              }
              return StaffTableCompanion(
                id: Value(_parseInt(m['id'])),
                username: Value(m['username']?.toString() ?? ''),
                email: Value(m['email']?.toString() ?? ''),
                fullName: Value(
                  m['full_name']?.toString() ?? m['name']?.toString() ?? '',
                ),
                phoneNumber: Value(
                  m['phone_number']?.toString() ?? m['phone']?.toString() ?? '',
                ),
                role: Value(m['role']?.toString() ?? 'staff'),
                isActive: Value(_parseBool(m['is_active'], true)),
                status: Value(m['status']?.toString() ?? 'invited'),
                assignedEventsCount: Value(
                  _parseInt(m['assigned_events_count'], eventIds.length),
                ),
                assignedEventIds: Value(jsonEncode(eventIds)),
                invitedAt: Value(_parseDateTime(m['invited_at'])),
                lastLogin: Value(_parseDateTime(m['last_login'])),
                disabledAt: Value(_parseDateTime(m['disabled_at'])),
                createdAt: Value(
                  _parseDateTime(m['date_joined'] ?? m['created_at']),
                ),
                mustChangePassword: Value(
                  _parseBool(m['must_change_password'], false),
                ),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(staffTable, companions),
            );
            break;

          case 'notifications':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final rawParams = m['params'];
              final paramsStr = rawParams is Map
                  ? jsonEncode(rawParams)
                  : (rawParams?.toString() ?? '{}');
              return NotificationsTableCompanion(
                id: Value(_parseInt(m['id'])),
                recipientId: Value(_parseInt(m['recipient'] ?? m['recipient_id'])),
                type: Value(m['type']?.toString() ?? ''),
                params: Value(paramsStr),
                eventId: Value(m['event'] != null ? _parseInt(m['event']) : null),
                isRead: Value(_parseBool(m['is_read'], false)),
                readAt: Value(_parseDateTime(m['read_at'])),
                createdAt: Value(_parseDateTime(m['created_at']) ?? DateTime.now()),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(notificationsTable, companions),
            );
            await _pruneNotificationsLocal(keepCount: 200);
            break;

          case 'event_staff':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final rawCaps = m['capabilities'];
              final capsStr = rawCaps is List
                  ? jsonEncode(rawCaps)
                  : (rawCaps?.toString() ?? '[]');
              return MyEventAssignmentsTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event_id'] ?? (m['event'] is Map ? m['event']['id'] : m['event']))),
                staffId: Value(_parseInt(m['staff_id'] ?? (m['staff'] is Map ? m['staff']['id'] : m['staff']))),
                role: Value(m['role']?.toString() ?? 'staff'),
                capabilities: Value(capsStr),
                gateName: Value(m['gate_name']?.toString() ?? ''),
                shiftStart: Value(_parseDateTime(m['shift_start'])),
                shiftEnd: Value(_parseDateTime(m['shift_end'])),
                instructions: Value(m['instructions']?.toString() ?? ''),
                responseStatus: Value(m['response_status']?.toString() ?? 'accepted'),
                declineReasonCode: Value(m['decline_reason_code']?.toString()),
                declineNote: Value(m['decline_note']?.toString()),
                declinedAt: Value(_parseDateTime(m['declined_at'])),
                respondedAt: Value(_parseDateTime(m['responded_at'])),
                notifiedAt: Value(_parseDateTime(m['notified_at'])),
                seenAt: Value(_parseDateTime(m['seen_at'])),
                acceptedAt: Value(_parseDateTime(m['accepted_at'])),
                staffName: Value(
                  m['staff_name']?.toString() ??
                      m['staff_full_name']?.toString() ??
                      m['staff_username']?.toString() ??
                      '',
                ),
                staffPhone: Value(m['staff_phone']?.toString() ?? ''),
                replacedById: Value(_parseNullableInt(m['replaced_by'])),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(myEventAssignmentsTable, companions),
            );
            break;

          case 'checkin_logs':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              final scannedAt = _parseDateTime(m['scanned_at']);
              final timestamp = _parseDateTime(m['timestamp']) ?? DateTime.now();
              return CheckInLogsTableCompanion(
                id: Value(_parseInt(m['id'])),
                guestId: Value(
                  _parseNullableInt(
                    m['guest_id'] ??
                        (m['guest'] is Map ? m['guest']['id'] : m['guest']),
                  ),
                ),
                guestName: Value(m['guest_name']?.toString() ?? ''),
                passId: Value(
                  _parseNullableInt(
                    m['pass_id'] ??
                        (m['pass'] is Map ? m['pass']['id'] : m['pass']) ??
                        m['event_pass'],
                  ),
                ),
                partySize: Value(_parseInt(m['party_size'], 1)),
                source: Value(m['source']?.toString() ?? 'scan'),
                staffId: Value(
                  _parseNullableInt(
                    m['staff_id'] ??
                        (m['staff'] is Map ? m['staff']['id'] : m['staff']),
                  ),
                ),
                staffName: Value(m['staff_name']?.toString() ?? ''),
                companionsCount: Value(_parseInt(m['companions_count'], 0)),
                idempotencyKey: Value(m['idempotency_key']?.toString() ?? ''),
                scannedAt: Value(scannedAt),
                gateName: Value(m['gate_name']?.toString() ?? ''),
                timestamp: Value(timestamp),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(checkInLogsTable, companions),
            );
            break;

          case 'event_hosts':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return EventHostsTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event_id'] ?? m['event'])),
                name: Value(m['name']?.toString() ?? ''),
                phone: Value(m['phone']?.toString() ?? ''),
                notes: Value(m['notes']?.toString() ?? ''),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(eventHostsTable, companions),
            );
            break;

          case 'event_passes':
            final companions = rawList.map((item) {
              final m = item as Map<String, dynamic>;
              return EventPassesTableCompanion(
                id: Value(_parseInt(m['id'])),
                eventId: Value(_parseInt(m['event_id'] ?? m['event'])),
                hostId: Value(_parseNullableInt(m['host_id'] ?? m['host'])),
                token: Value(m['token']?.toString() ?? ''),
                previousToken: Value(m['previous_token']?.toString()),
                label: Value(m['label']?.toString() ?? ''),
                quota: Value(_parseNullableInt(m['quota'])),
                validFrom: Value(_parseDateTime(m['valid_from'])),
                validUntil: Value(_parseDateTime(m['valid_until'])),
                revokedAt: Value(_parseDateTime(m['revoked_at'])),
                enteredCount: Value(_parseInt(m['entered_count'], 0)),
                cardSentAt: Value(_parseDateTime(m['card_sent_at'])),
                version: Value(_parseInt(m['version'], 1)),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              );
            }).toList();
            await batch(
              (b) => b.insertAllOnConflictUpdate(eventPassesTable, companions),
            );
            break;
        }
      }

      // 3. Update Sync Metadata
      if (cursor != null) {
        final currentMeta = await (select(
          syncMetadataTable,
        )..where((t) => t.key.equals('sync_state'))).getSingleOrNull();

        final now = DateTime.now();
        await into(syncMetadataTable).insertOnConflictUpdate(
          SyncMetadataTableCompanion(
            key: const Value('sync_state'),
            cursor: Value(BigInt.from(cursor)),
            serverTime: Value(serverTime ?? currentMeta?.serverTime),
            lastBootstrapAt: Value(currentMeta?.lastBootstrapAt ?? now),
            lastSyncAt: Value(now),
            directoryMode: Value(
              directoryMode ?? currentMeta?.directoryMode ?? 'full',
            ),
            directoryTotal: Value(
              directoryTotal ?? currentMeta?.directoryTotal ?? 0,
            ),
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

  // ---------- LOCAL EVENT DRAFTS ----------

  Future<void> saveDraft(EventDraftsTableCompanion draft) async {
    await into(eventDraftsTable).insertOnConflictUpdate(draft);
  }

  Future<LocalEventDraft?> getDraft(String draftId) {
    return (select(eventDraftsTable)..where((t) => t.draftId.equals(draftId))).getSingleOrNull();
  }

  Future<void> deleteDraft(String draftId) async {
    await (delete(eventDraftsTable)..where((t) => t.draftId.equals(draftId))).go();
  }

  Stream<List<LocalEventDraft>> watchDrafts({String? tenantSlug}) {
    final query = select(eventDraftsTable);
    if (tenantSlug != null && tenantSlug.isNotEmpty) {
      query.where((t) => t.tenantSlug.equals(tenantSlug));
    }
    query.orderBy([(t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc)]);
    return query.watch();
  }

  Future<List<LocalEventDraft>> getDrafts({String? tenantSlug}) {
    final query = select(eventDraftsTable);
    if (tenantSlug != null && tenantSlug.isNotEmpty) {
      query.where((t) => t.tenantSlug.equals(tenantSlug));
    }
    query.orderBy([(t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc)]);
    return query.get();
  }

  Stream<List<LocalEvent>> watchEvents() {
    debugPrint('[LOCAL_READ] Table: events');
    return (select(eventsTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Stream<LocalEvent?> watchEvent(int id) {
    debugPrint('[LOCAL_READ] Table: events, id: $id');
    return (select(
      eventsTable,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<LocalEvent?> getEvent(int id) {
    return (select(
      eventsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<LocalEvent>> getEvents() {
    return (select(eventsTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.asc),
          ]))
        .get();
  }

  Stream<List<LocalEvent>> watchEventsInRange({
    required DateTime from,
    required DateTime to,
    List<int>? venueIds,
    List<String>? statuses,
  }) {
    debugPrint('[LOCAL_READ] Table: events in range $from to $to');
    return (select(eventsTable)
          ..where((t) {
            final startsBeforeTo = t.date.isSmallerOrEqualValue(to);
            final endsAfterFrom =
                (t.endsAt.isNull() & t.date.isBiggerOrEqualValue(from)) |
                (t.endsAt.isNotNull() & t.endsAt.isBiggerOrEqualValue(from));
            var expr = startsBeforeTo & endsAfterFrom & t.isActive.equals(true);
            if (venueIds != null && venueIds.isNotEmpty) {
              expr = expr & t.venueId.isIn(venueIds);
            }
            if (statuses != null && statuses.isNotEmpty) {
              expr = expr & t.status.isIn(statuses);
            }
            return expr;
          })
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Future<bool> isRangeLoaded(DateTime from, DateTime to) async {
    final matches =
        await (select(loadedRangesTable)..where(
              (t) =>
                  t.startDate.isSmallerOrEqualValue(from) &
                  t.endDate.isBiggerOrEqualValue(to),
            ))
            .get();
    return matches.isNotEmpty;
  }

  Future<void> recordLoadedRange(DateTime from, DateTime to) async {
    await into(loadedRangesTable).insert(
      LoadedRangesTableCompanion.insert(
        startDate: from,
        endDate: to,
        loadedAt: DateTime.now(),
      ),
    );
  }

  Stream<List<LocalVenue>> watchVenues() {
    debugPrint('[LOCAL_READ] Table: venues');
    return (select(venuesTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Stream<List<LocalVenue>> watchAllVenues() {
    debugPrint('[LOCAL_READ] Table: venues (all)');
    return (select(venuesTable)..orderBy([
          (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
        ]))
        .watch();
  }

  Stream<LocalVenue?> watchVenue(int id) {
    debugPrint('[LOCAL_READ] Table: venues, id: $id');
    return (select(
      venuesTable,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<LocalVenue?> getVenue(int id) {
    return (select(
      venuesTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<LocalVenue>> getVenues() {
    return (select(venuesTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .get();
  }

  Future<List<LocalVenue>> getAllVenues() {
    return (select(venuesTable)..orderBy([
          (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
        ]))
        .get();
  }

  Future<void> upsertVenue(VenuesTableCompanion companion) {
    return into(venuesTable).insertOnConflictUpdate(companion);
  }

  Future<void> deleteVenue(int id) {
    return (delete(venuesTable)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<LocalStaff>> watchStaff() {
    debugPrint('[LOCAL_READ] Table: staff');
    return (select(staffTable)..orderBy([
          (t) => OrderingTerm(expression: t.fullName, mode: OrderingMode.asc),
        ]))
        .watch();
  }

  Future<List<LocalStaff>> getStaffList() {
    return (select(staffTable)..orderBy([
          (t) => OrderingTerm(expression: t.fullName, mode: OrderingMode.asc),
        ]))
        .get();
  }

  Future<LocalStaff?> getStaffMember(int id) {
    return (select(
      staffTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertStaff(StaffTableCompanion companion) {
    return into(staffTable).insertOnConflictUpdate(companion);
  }

  Future<void> deleteStaff(int id) {
    return (delete(staffTable)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<LocalTable>> watchTables(int eventId) {
    debugPrint('[LOCAL_READ] Table: tables, eventId: $eventId');
    return (select(tablesTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.tableNumber, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Stream<List<LocalDirectoryGuest>> watchDirectoryGuests() {
    debugPrint('[LOCAL_READ] Table: directory_guests');
    return (select(directoryGuestsTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Future<List<LocalDirectoryGuest>> getDirectoryGuests() {
    return (select(directoryGuestsTable)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .get();
  }

  Stream<List<LocalGuestGroup>> watchGuestGroups() {
    return (select(guestGroupsTable)..orderBy([
          (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
        ]))
        .watch();
  }

  Future<List<LocalGuestGroup>> getGuestGroups() {
    return (select(guestGroupsTable)..orderBy([
          (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
        ]))
        .get();
  }

  Stream<List<LocalGuestGroupMembership>> watchGuestGroupMemberships() {
    return select(guestGroupMembershipsTable).watch();
  }

  Future<List<LocalGuestGroupMembership>> getGuestGroupMemberships() {
    return select(guestGroupMembershipsTable).get();
  }

  Stream<List<LocalEventGuest>> watchEventGuests(int eventId) {
    debugPrint('[LOCAL_READ] Table: event_guests, eventId: $eventId');
    return (select(eventGuestsTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Future<List<LocalEventGuest>> getEventGuests(int eventId) {
    return (select(
      eventGuestsTable,
    )..where((t) => t.eventId.equals(eventId))).get();
  }

  Stream<List<LocalTask>> watchTasks(int eventId) {
    debugPrint('[LOCAL_READ] Table: tasks, eventId: $eventId');
    return (select(tasksTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.dueDate, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Stream<List<LocalTask>> watchTasksForEvent(int eventId) => watchTasks(eventId);
  Stream<List<LocalEventGuest>> watchGuestsForEvent(int eventId) => watchEventGuests(eventId);
  Stream<List<LocalTable>> watchTablesForEvent(int eventId) => watchTables(eventId);

  Stream<List<LocalStaffShift>> watchStaffShifts(int eventId) {
    return (select(staffShiftsTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.startTime, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Stream<LocalSyncMetadata?> watchSyncMetadata() {
    return (select(
      syncMetadataTable,
    )..where((t) => t.key.equals('sync_state'))).watchSingleOrNull();
  }

  Future<LocalSyncMetadata?> getSyncMetadata() {
    return (select(
      syncMetadataTable,
    )..where((t) => t.key.equals('sync_state'))).getSingleOrNull();
  }

  /// Statically stamps the currently active tenant slug in sync metadata for tenant isolation.
  Future<void> setActiveTenantSlug(String tenantSlug) async {
    await into(syncMetadataTable).insertOnConflictUpdate(
      SyncMetadataTableCompanion(
        key: const Value('active_tenant_slug'),
        serverTime: Value(tenantSlug),
      ),
    );
  }

  /// Returns the cached tenant slug associated with this local database instance.
  Future<String?> getActiveTenantSlug() async {
    final row = await (select(
      syncMetadataTable,
    )..where((t) => t.key.equals('active_tenant_slug'))).getSingleOrNull();
    return row?.serverTime;
  }

  /// Checks whether the initial database bootstrap completed successfully.
  Future<bool> isBootstrapComplete() async {
    final meta = await getSyncMetadata();
    return meta != null &&
        meta.lastBootstrapAt != null &&
        meta.cursor >= BigInt.zero;
  }

  /// Checks whether any Tier-1 local data (events or venues) is cached in Drift.
  Future<bool> hasTier1Data() async {
    final eventCountExpr = eventsTable.id.count();
    final eventRow = await (selectOnly(
      eventsTable,
    )..addColumns([eventCountExpr])).getSingleOrNull();
    final eventCount = eventRow?.read(eventCountExpr) ?? 0;
    if (eventCount > 0) return true;

    final venueCountExpr = venuesTable.id.count();
    final venueRow = await (selectOnly(
      venuesTable,
    )..addColumns([venueCountExpr])).getSingleOrNull();
    final venueCount = venueRow?.read(venueCountExpr) ?? 0;
    return venueCount > 0;
  }

  /// Returns the count of pending outbox mutations waiting for sync.
  Future<int> getPendingOutboxCount() async {
    final countExpr = outboxMutationsTable.id.count();
    final row =
        await (selectOnly(outboxMutationsTable)
              ..addColumns([countExpr])
              ..where(outboxMutationsTable.status.equals('pending')))
            .getSingleOrNull();
    return row?.read(countExpr) ?? 0;
  }

  /// Stream emitting the count of pending outbox mutations.
  Stream<int> watchPendingOutboxCount() {
    final countExpr = outboxMutationsTable.id.count();
    return (selectOnly(outboxMutationsTable)
          ..addColumns([countExpr])
          ..where(outboxMutationsTable.status.equals('pending')))
        .watchSingle()
        .map((row) => row.read(countExpr) ?? 0);
  }

  /// Enqueue an outbox mutation for background sync.
  Future<int> enqueueOutboxMutation({
    required String idempotencyKey,
    required String endpoint,
    required String httpMethod,
    String payloadJson = '{}',
    int expectedVersion = 1,
  }) {
    return into(outboxMutationsTable).insert(
      OutboxMutationsTableCompanion.insert(
        idempotencyKey: idempotencyKey,
        endpoint: endpoint,
        httpMethod: httpMethod,
        payloadJson: Value(payloadJson),
        expectedVersion: Value(expectedVersion),
        createdAt: DateTime.now(),
        attempts: const Value(0),
        status: const Value('pending'),
      ),
    );
  }

  /// Get pending or stalled outbox mutations ordered by id (FIFO).
  Future<List<LocalOutboxMutation>> getPendingOutboxMutations() {
    return (select(outboxMutationsTable)
          ..where(
            (t) => t.status.equals('pending') | t.status.equals('in_flight'),
          )
          ..orderBy([
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
          ]))
        .get();
  }

  /// Update the status of an outbox mutation.
  Future<int> updateOutboxMutationStatus(
    int id, {
    required String status,
    String? errorMessage,
    int? attempts,
  }) {
    return (update(outboxMutationsTable)..where((t) => t.id.equals(id))).write(
      OutboxMutationsTableCompanion(
        status: Value(status),
        errorMessage: Value(errorMessage),
        attempts: attempts != null ? Value(attempts) : const Value.absent(),
      ),
    );
  }

  /// Delete an outbox mutation after successful sync and reconciliation.
  Future<int> deleteOutboxMutation(int id) {
    return (delete(outboxMutationsTable)..where((t) => t.id.equals(id))).go();
  }

  /// Watch single staff member by id.
  Stream<LocalStaff?> watchStaffMember(int id) {
    debugPrint('[LOCAL_READ] Table: staff, id: $id');
    return (select(
      staffTable,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// Watch single directory guest by id.
  Stream<LocalDirectoryGuest?> watchDirectoryGuest(int id) {
    debugPrint('[LOCAL_READ] Table: directory_guests, id: $id');
    return (select(
      directoryGuestsTable,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// Watch single event guest by id.
  Stream<LocalEventGuest?> watchEventGuest(int id) {
    debugPrint('[LOCAL_READ] Table: event_guests, id: $id');
    return (select(
      eventGuestsTable,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// Watch events for a specific venue.
  Stream<List<LocalEvent>> watchEventsForVenue(int venueId) {
    debugPrint('[LOCAL_READ] Table: events, venueId: $venueId');
    return (select(eventsTable)
          ..where((t) => t.venueId.equals(venueId) & t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  /// Returns total count of cached business entities in SQLite.
  Future<int> getTotalCachedCount() async {
    int total = 0;
    final vCount = await (selectOnly(
      venuesTable,
    )..addColumns([venuesTable.id.count()])).getSingleOrNull();
    total += vCount?.read(venuesTable.id.count()) ?? 0;

    final eCount = await (selectOnly(
      eventsTable,
    )..addColumns([eventsTable.id.count()])).getSingleOrNull();
    total += eCount?.read(eventsTable.id.count()) ?? 0;

    final gCount = await (selectOnly(
      directoryGuestsTable,
    )..addColumns([directoryGuestsTable.id.count()])).getSingleOrNull();
    total += gCount?.read(directoryGuestsTable.id.count()) ?? 0;

    final egCount = await (selectOnly(
      eventGuestsTable,
    )..addColumns([eventGuestsTable.id.count()])).getSingleOrNull();
    total += egCount?.read(eventGuestsTable.id.count()) ?? 0;

    final tCount = await (selectOnly(
      tasksTable,
    )..addColumns([tasksTable.id.count()])).getSingleOrNull();
    total += tCount?.read(tasksTable.id.count()) ?? 0;

    final sCount = await (selectOnly(
      staffTable,
    )..addColumns([staffTable.id.count()])).getSingleOrNull();
    total += sCount?.read(staffTable.id.count()) ?? 0;

    return total;
  }

  // ---------- GATE SCANNER & OFFLINE COMPATIBILITY HELPERS ----------

  /// Look up guest by QR token from local cache
  Future<LocalEventGuest?> getGuestByQrToken(String qrToken) {
    return (select(
      eventGuestsTable,
    )..where((t) => t.qrToken.equals(qrToken))).getSingleOrNull();
  }

  /// Search cached guests by name or phone for offline manual lookup
  Future<List<LocalEventGuest>> searchGuests(int eventId, String query) {
    return (select(eventGuestsTable)..where(
          (t) =>
              t.eventId.equals(eventId) &
              (t.name.contains(query) |
                  t.phone.contains(query) |
                  t.snapshotName.contains(query)),
        ))
        .get();
  }

  /// Mark guest as checked in locally
  Future<int> markGuestCheckedIn(String qrToken) {
    return (update(eventGuestsTable)..where((t) => t.qrToken.equals(qrToken)))
        .write(const EventGuestsTableCompanion(isCheckedIn: Value(true)));
  }

  /// Mark guest as not checked in locally (undo check-in)
  Future<int> markGuestNotCheckedIn(int guestId) {
    return (update(eventGuestsTable)..where((t) => t.id.equals(guestId)))
        .write(const EventGuestsTableCompanion(isCheckedIn: Value(false)));
  }

  Future<int> markGuestNotCheckedInByQr(String qrToken) {
    return (update(eventGuestsTable)..where((t) => t.qrToken.equals(qrToken)))
        .write(const EventGuestsTableCompanion(isCheckedIn: Value(false)));
  }

  /// Update guest allowed companions locally
  Future<int> updateEventGuestCompanions(int guestId, int allowedCompanions) {
    return (update(eventGuestsTable)..where((t) => t.id.equals(guestId))).write(
      EventGuestsTableCompanion(
        allowedCompanions: Value(allowedCompanions),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Insert or replace pending scan
  Future<int> insertPendingScan(PendingScansCompanion scan) {
    return into(pendingScans).insertOnConflictUpdate(scan);
  }

  /// Get pending scans awaiting sync
  Future<List<PendingScan>> getPendingScans() {
    return (select(
      pendingScans,
    )..where((t) => t.syncStatus.equals('pending'))).get();
  }

  /// Watch combined count of pending guest scans and pending pass entries for the FAB badge
  Stream<int> watchPendingScansCount() {
    return customSelect(
      "SELECT "
      "(SELECT COUNT(*) FROM pending_scans WHERE sync_status = 'pending') + "
      "(SELECT COUNT(*) FROM pending_pass_entries WHERE sync_status = 'pending') AS total",
      readsFrom: {pendingScans, pendingPassEntries},
    ).map((row) => row.read<int>('total')).watchSingle();
  }

  /// Insert or replace pending pass entry
  Future<int> insertPendingPassEntry(PendingPassEntriesCompanion entry) {
    return into(pendingPassEntries).insertOnConflictUpdate(entry);
  }

  /// Get pending pass entries awaiting sync
  Future<List<PendingPassEntry>> getPendingPassEntries() {
    return (select(pendingPassEntries)
          ..where((t) => t.syncStatus.equals('pending'))
          ..orderBy([(t) => OrderingTerm.asc(t.scannedAt)]))
        .get();
  }

  /// Update pass entry sync result
  Future<int> updatePassEntryStatus(
    String idempotencyKey,
    String status, {
    String? error,
  }) {
    return (update(
      pendingPassEntries,
    )..where((t) => t.idempotencyKey.equals(idempotencyKey))).write(
      PendingPassEntriesCompanion(
        syncStatus: Value(status),
        errorMessage: Value(error),
      ),
    );
  }

  // ---------- EVENT PASSES & HOSTS ----------

  Future<LocalEventPass?> getPassByTokenOrPrevious(String token) async {
    final direct = await (select(eventPassesTable)
          ..where((t) => t.token.equals(token))
          ..limit(1))
        .getSingleOrNull();
    if (direct != null) return direct;
    return (select(eventPassesTable)
          ..where((t) => t.previousToken.equals(token))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<LocalEventPass>> getPassesForEvent(int eventId) {
    return (select(eventPassesTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<int> getPendingCountForPass(LocalEventPass pass) async {
    final rows = await (select(pendingPassEntries)
          ..where((t) {
            var pred = t.syncStatus.equals('pending');
            if (pass.previousToken != null && pass.previousToken!.isNotEmpty) {
              pred =
                  pred &
                  (t.passToken.equals(pass.token) |
                      t.passToken.equals(pass.previousToken!));
            } else {
              pred = pred & t.passToken.equals(pass.token);
            }
            return pred;
          }))
        .get();
    var sum = 0;
    for (final r in rows) {
      sum += r.partySize;
    }
    return sum;
  }

  Future<List<EventPassWithLiveCount>> getPassesWithLiveCountsForEvent(
    int eventId,
  ) async {
    final passes = await getPassesForEvent(eventId);
    if (passes.isEmpty) return const [];
    final pendingRows = await (select(pendingPassEntries)
          ..where(
            (t) =>
                t.eventId.equals(eventId) & t.syncStatus.equals('pending'),
          ))
        .get();
    return passes.map((p) {
      var pending = 0;
      for (final r in pendingRows) {
        if (r.passToken == p.token ||
            (p.previousToken != null && r.passToken == p.previousToken)) {
          pending += r.partySize;
        }
      }
      return EventPassWithLiveCount(pass: p, pendingCount: pending);
    }).toList();
  }

  Stream<List<EventPassWithLiveCount>> watchPassesWithLiveCountsForEvent(
    int eventId,
  ) {
    return customSelect(
      'SELECT 1',
      readsFrom: {eventPassesTable, pendingPassEntries},
    ).watch().asyncMap((_) => getPassesWithLiveCountsForEvent(eventId));
  }

  Stream<List<LocalEventHost>> watchEventHostsForEvent(int eventId) {
    return (select(eventHostsTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<PassEntryStats> getPassEntryStats(int eventId) async {
    final passes = await getPassesWithLiveCountsForEvent(eventId);
    final totalEntered = passes.fold<int>(
      0,
      (sum, item) => sum + item.liveEnteredCount,
    );
    final quotaValues =
        passes.map((p) => p.pass.quota).whereType<int>().toList();
    final totalQuota = quotaValues.length == passes.length && passes.isNotEmpty
        ? quotaValues.fold<int>(0, (a, b) => a + b)
        : null;

    final passIds = passes.map((p) => p.pass.id).toSet();
    final logs = passIds.isEmpty
        ? <LocalCheckInLog>[]
        : await (select(checkInLogsTable)
              ..where((t) => t.passId.isIn(passIds)))
            .get();

    final cutoff15m = DateTime.now().subtract(const Duration(minutes: 15));
    var last15Min = 0;
    final hourly = <int, int>{};

    for (final log in logs) {
      final ts = (log.scannedAt ?? log.timestamp).toLocal();
      if (ts.isAfter(cutoff15m)) {
        last15Min += log.partySize;
      }
      hourly[ts.hour] = (hourly[ts.hour] ?? 0) + log.partySize;
    }

    final pendingRows = await (select(pendingPassEntries)
          ..where(
            (t) => t.eventId.equals(eventId) & t.syncStatus.equals('pending'),
          ))
        .get();
    for (final p in pendingRows) {
      final ts = p.scannedAt.toLocal();
      if (ts.isAfter(cutoff15m)) {
        last15Min += p.partySize;
      }
      hourly[ts.hour] = (hourly[ts.hour] ?? 0) + p.partySize;
    }

    return PassEntryStats(
      totalEntered: totalEntered,
      totalQuota: totalQuota,
      last15MinEntered: last15Min,
      hourlyBuckets: hourly,
    );
  }

  Stream<PassEntryStats> watchPassEntryStats(int eventId) {
    return customSelect(
      'SELECT 1',
      readsFrom: {eventPassesTable, pendingPassEntries, checkInLogsTable},
    ).watch().asyncMap((_) => getPassEntryStats(eventId));
  }

  /// Watches aggregated pass headcount/quota totals grouped by event ID.
  Stream<Map<int, ({int passCount, int enteredTotal, int? quotaTotal, bool hasSent})>>
      watchPassTotalsByEvent() {
    return customSelect(
      'SELECT 1',
      readsFrom: {eventPassesTable, pendingPassEntries},
    ).watch().asyncMap((_) async {
      final passes = await select(eventPassesTable).get();
      final pendingRows = await (select(pendingPassEntries)
            ..where((t) => t.syncStatus.equals('pending')))
          .get();

      final pendingByPassToken = <String, int>{};
      for (final r in pendingRows) {
        pendingByPassToken[r.passToken] =
            (pendingByPassToken[r.passToken] ?? 0) + r.partySize;
      }

      final byEvent = <int, List<LocalEventPass>>{};
      for (final p in passes) {
        (byEvent[p.eventId] ??= <LocalEventPass>[]).add(p);
      }

      final result =
          <int, ({int passCount, int enteredTotal, int? quotaTotal, bool hasSent})>{};
      for (final entry in byEvent.entries) {
        var entered = 0;
        var hasSent = false;
        var allHaveQuota = true;
        var quotaSum = 0;

        for (final p in entry.value) {
          var pending = pendingByPassToken[p.token] ?? 0;
          if (p.previousToken != null && p.previousToken!.isNotEmpty) {
            pending += pendingByPassToken[p.previousToken!] ?? 0;
          }
          entered += p.enteredCount + pending;
          if (p.cardSentAt != null) hasSent = true;
          if (p.quota == null) {
            allHaveQuota = false;
          } else {
            quotaSum += p.quota!;
          }
        }

        result[entry.key] = (
          passCount: entry.value.length,
          enteredTotal: entered,
          quotaTotal: allHaveQuota && entry.value.isNotEmpty ? quotaSum : null,
          hasSent: hasSent,
        );
      }
      return result;
    });
  }

  /// Update scan sync result
  Future<int> updateScanStatus(
    String idempotencyKey,
    String status, {
    String? error,
  }) {
    return (update(
      pendingScans,
    )..where((t) => t.idempotencyKey.equals(idempotencyKey))).write(
      PendingScansCompanion(
        syncStatus: Value(status),
        errorMessage: Value(error),
      ),
    );
  }

  // ---------- NOTIFICATIONS QUERIES ----------

  /// Watch reactive notifications from Drift SQLite
  Stream<List<LocalNotification>> watchNotifications({bool? unreadOnly}) {
    debugPrint('[LOCAL_READ] Table: notifications');
    final query = select(notificationsTable);
    if (unreadOnly == true) {
      query.where((t) => t.isRead.equals(false));
    }
    query.orderBy([
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
    ]);
    return query.watch();
  }

  /// Watch count of unread notifications for badge rendering
  Stream<int> watchUnreadNotificationCount() {
    final countExpr = notificationsTable.id.count();
    final query = selectOnly(notificationsTable)
      ..addColumns([countExpr])
      ..where(notificationsTable.isRead.equals(false));
    return query.map((row) => row.read(countExpr) ?? 0).watchSingle();
  }

  /// Optimistic mark notifications read locally
  Future<void> markNotificationsReadLocal(List<int> ids) {
    final now = DateTime.now();
    return (update(notificationsTable)..where((t) => t.id.isIn(ids))).write(
      NotificationsTableCompanion(
        isRead: const Value(true),
        readAt: Value(now),
      ),
    );
  }

  /// Optimistic mark all notifications read locally
  Future<void> markAllNotificationsReadLocal() {
    final now = DateTime.now();
    return (update(notificationsTable)..where((t) => t.isRead.equals(false))).write(
      NotificationsTableCompanion(
        isRead: const Value(true),
        readAt: Value(now),
      ),
    );
  }

  /// Upsert batch of notifications (e.g. from keyset pagination) and keep max 200 locally
  Future<void> upsertNotifications(List<NotificationsTableCompanion> list) async {
    if (list.isEmpty) return;
    await batch(
      (b) => b.insertAllOnConflictUpdate(notificationsTable, list),
    );
    await _pruneNotificationsLocal(keepCount: 200);
  }

  /// Prune oldest notifications to keep local SQLite storage lean (cap ~200 items)
  Future<void> _pruneNotificationsLocal({int keepCount = 200}) async {
    final rows = await (select(notificationsTable)
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
          ]))
        .get();
    if (rows.length > keepCount) {
      final excess = rows.sublist(keepCount);
      final excessIds = excess.map((r) => r.id).toList();
      await (delete(notificationsTable)..where((t) => t.id.isIn(excessIds))).go();
    }
  }

  /// Watch reactive unseen count from sync metadata for bell badge
  Stream<int> watchUnseenNotificationCount() {
    return (select(syncMetadataTable)..where((t) => t.key.equals('notif_unseen_count')))
        .watchSingleOrNull()
        .map((meta) => meta?.directoryTotal ?? 0);
  }

  /// Get unseen count from sync metadata
  Future<int> getUnseenNotificationCount() async {
    final meta = await (select(syncMetadataTable)
          ..where((t) => t.key.equals('notif_unseen_count')))
        .getSingleOrNull();
    return meta?.directoryTotal ?? 0;
  }

  /// Set unseen count in sync metadata
  Future<void> setUnseenNotificationCount(int count) {
    return into(syncMetadataTable).insertOnConflictUpdate(
      SyncMetadataTableCompanion(
        key: const Value('notif_unseen_count'),
        directoryTotal: Value(count),
      ),
    );
  }

  static const String _lastSelectedVenueKey = 'last_selected_venue_id';

  /// Persist the organizer's most recently selected venue ID in sync_metadata
  /// without requiring a schema migration (wiped automatically on logout/switch).
  Future<void> setLastSelectedVenueId(int venueId) {
    if (venueId <= 0) return Future.value();
    return into(syncMetadataTable).insertOnConflictUpdate(
      SyncMetadataTableCompanion(
        key: const Value(_lastSelectedVenueKey),
        directoryTotal: Value(venueId),
      ),
    );
  }

  /// Resolve the organizer's previous active venue locally in O(1):
  /// checks explicit selection metadata first, then falls back to the most
  /// recently updated event's active venue.
  Future<LocalVenue?> getDefaultPreviousActiveVenue() async {
    final meta = await (select(syncMetadataTable)
          ..where((t) => t.key.equals(_lastSelectedVenueKey)))
        .getSingleOrNull();
    final savedVenueId = meta?.directoryTotal ?? 0;
    if (savedVenueId > 0) {
      final savedVenue = await (select(venuesTable)
            ..where(
              (t) => t.id.equals(savedVenueId) & t.isActive.equals(true),
            ))
          .getSingleOrNull();
      if (savedVenue != null) return savedVenue;
    }

    final latestEventVenue = await (select(venuesTable).join([
      innerJoin(eventsTable, eventsTable.venueId.equalsExp(venuesTable.id)),
    ])
          ..where(venuesTable.isActive.equals(true))
          ..orderBy([
            OrderingTerm.desc(eventsTable.updatedAt),
            OrderingTerm.desc(eventsTable.id),
          ])
          ..limit(1))
        .getSingleOrNull();

    return latestEventVenue?.readTable(venuesTable);
  }

  // ---------- MY EVENT ASSIGNMENTS ----------

  Stream<List<LocalEventAssignment>> watchMyAssignments() {
    debugPrint('[LOCAL_READ] Table: my_event_assignments');
    return (select(myEventAssignmentsTable)
          ..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .watch();
  }

  Future<List<LocalEventAssignment>> getMyAssignments() {
    return select(myEventAssignmentsTable).get();
  }

  Future<LocalEventAssignment?> getAssignmentForEvent(int eventId, {int? staffId}) {
    final query = select(myEventAssignmentsTable)
      ..where((t) {
        var pred = t.eventId.equals(eventId);
        if (staffId != null) {
          pred = pred & t.staffId.equals(staffId);
        }
        return pred;
      })
      ..limit(1);
    return query.getSingleOrNull();
  }

  Stream<LocalEventAssignment?> watchAssignmentForEvent(int eventId, {int? staffId}) {
    final query = select(myEventAssignmentsTable)
      ..where((t) {
        var pred = t.eventId.equals(eventId);
        if (staffId != null) {
          pred = pred & t.staffId.equals(staffId);
        }
        return pred;
      })
      ..limit(1);
    return query.watchSingleOrNull();
  }

  Stream<List<LocalEventAssignment>> watchAssignmentsForEvent(int eventId) {
    debugPrint('[LOCAL_READ] Table: my_event_assignments for event: $eventId');
    return (select(myEventAssignmentsTable)
          ..where((t) => t.eventId.equals(eventId))
          ..orderBy([(t) => OrderingTerm.asc(t.staffName)]))
        .watch();
  }

  /// Watches EventStaff rows joined with local StaffTable for reactive UI display.
  Stream<List<EventStaffWithDetails>> watchEventStaff(int eventId) {
    debugPrint('[LOCAL_READ] Table: my_event_assignments JOIN staff for event: $eventId');
    final query = select(myEventAssignmentsTable).join([
      leftOuterJoin(
        staffTable,
        staffTable.id.equalsExp(myEventAssignmentsTable.staffId),
      ),
    ])
      ..where(myEventAssignmentsTable.eventId.equals(eventId))
      ..orderBy([OrderingTerm.asc(myEventAssignmentsTable.staffName)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return EventStaffWithDetails(
          assignment: row.readTable(myEventAssignmentsTable),
          staff: row.readTableOrNull(staffTable),
        );
      }).toList();
    });
  }

  Future<List<LocalEventAssignment>> getAssignmentsForEvent(int eventId) {
    return (select(myEventAssignmentsTable)
          ..where((t) => t.eventId.equals(eventId)))
        .get();
  }

  Stream<int> watchDeclinedStaffCount(int eventId) {
    return (select(myEventAssignmentsTable)
          ..where((t) =>
              t.eventId.equals(eventId) & t.responseStatus.equals('declined')))
        .watch()
        .map((list) => list.length);
  }

  Future<void> markAssignmentSeenLocal(int eventId, {int? staffId}) async {
    final now = DateTime.now();
    final query = update(myEventAssignmentsTable)
      ..where((t) {
        var pred = t.eventId.equals(eventId);
        if (staffId != null) {
          pred = pred & t.staffId.equals(staffId);
        }
        return pred;
      });
    await query.write(MyEventAssignmentsTableCompanion(
      seenAt: Value(now),
    ));
  }

  Future<void> declineAssignmentLocal(
    int eventId, {
    required String reasonCode,
    String? note,
    int? staffId,
  }) async {
    final now = DateTime.now();
    final query = update(myEventAssignmentsTable)
      ..where((t) {
        var pred = t.eventId.equals(eventId);
        if (staffId != null) {
          pred = pred & t.staffId.equals(staffId);
        }
        return pred;
      });
    await query.write(MyEventAssignmentsTableCompanion(
      responseStatus: const Value('declined'),
      declineReasonCode: Value(reasonCode),
      declineNote: Value(note ?? ''),
      declinedAt: Value(now),
      respondedAt: Value(now),
    ));

    // Optimistically remove the event from the local cached events table so it disappears immediately from Today/Events
    await (delete(eventsTable)..where((t) => t.id.equals(eventId))).go();
  }

  Future<void> acceptAssignmentLocal(int eventId, {int? staffId}) async {
    final now = DateTime.now();
    final query = update(myEventAssignmentsTable)
      ..where((t) {
        var pred = t.eventId.equals(eventId);
        if (staffId != null) {
          pred = pred & t.staffId.equals(staffId);
        }
        return pred;
      });
    await query.write(MyEventAssignmentsTableCompanion(
      responseStatus: const Value('accepted'),
      respondedAt: Value(now),
    ));
  }

  Future<void> upsertMyAssignment(MyEventAssignmentsTableCompanion assignment) {
    return into(myEventAssignmentsTable).insertOnConflictUpdate(assignment);
  }

  Future<void> upsertMyAssignments(
    List<MyEventAssignmentsTableCompanion> list,
  ) async {
    await batch(
      (b) => b.insertAllOnConflictUpdate(myEventAssignmentsTable, list),
    );
  }

  // ---------- CHECK-IN LOGS ----------

  Stream<List<LocalCheckInLog>> watchCheckInLogsForEvent(int eventId) {
    debugPrint('[LOCAL_READ] Table: checkin_logs for event: $eventId');
    final query = select(checkInLogsTable).join([
      leftOuterJoin(
        eventGuestsTable,
        eventGuestsTable.id.equalsExp(checkInLogsTable.guestId),
      ),
      leftOuterJoin(
        eventPassesTable,
        eventPassesTable.id.equalsExp(checkInLogsTable.passId),
      ),
    ])
      ..where(
        eventGuestsTable.eventId.equals(eventId) |
            eventPassesTable.eventId.equals(eventId),
      )
      ..orderBy([OrderingTerm.desc(checkInLogsTable.timestamp)]);
    return query.map((row) => row.readTable(checkInLogsTable)).watch();
  }

  Future<LocalCheckInLog?> getCheckInLogForGuest(int guestId) {
    return (select(checkInLogsTable)
          ..where((t) => t.guestId.equals(guestId))
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> upsertCheckInLog(CheckInLogsTableCompanion log) {
    return into(checkInLogsTable).insertOnConflictUpdate(log);
  }

  Future<void> deleteCheckInLogForGuest(int guestId) {
    return (delete(
      checkInLogsTable,
    )..where((t) => t.guestId.equals(guestId))).go();
  }

  Future<void> deleteOptimisticCheckInLogByKey(String idempotencyKey) {
    return (delete(checkInLogsTable)
          ..where(
            (t) => t.idempotencyKey.equals(idempotencyKey) & t.id.isSmallerThanValue(0),
          ))
        .go();
  }

  Future<Map<String, int>> getGateCheckInCounts(int eventId) async {
    final query = select(checkInLogsTable).join([
      leftOuterJoin(
        eventGuestsTable,
        eventGuestsTable.id.equalsExp(checkInLogsTable.guestId),
      ),
      leftOuterJoin(
        eventPassesTable,
        eventPassesTable.id.equalsExp(checkInLogsTable.passId),
      ),
    ])..where(
        eventGuestsTable.eventId.equals(eventId) |
            eventPassesTable.eventId.equals(eventId),
      );
    final rows = await query.get();
    final counts = <String, int>{};
    for (final row in rows) {
      final log = row.readTable(checkInLogsTable);
      final gate = log.gateName.isEmpty ? 'Main Gate' : log.gateName;
      final increment = log.passId != null ? log.partySize : (1 + log.companionsCount);
      counts[gate] = (counts[gate] ?? 0) + increment;
    }
    return counts;
  }

  /// Derives MARASAM delivery and RSVP counters locally from Drift for an event.
  Stream<InvitationStatusCounters> watchInvitationCounters(int eventId) {
    return watchEventGuests(eventId).map((rows) {
      var queued = 0;
      var sent = 0;
      var delivered = 0;
      var read = 0;
      var failed = 0;
      var notSent = 0;
      var accepted = 0;
      var declined = 0;
      var noReply = 0;
      for (final g in rows) {
        switch (g.whatsappStatus.toLowerCase()) {
          case 'queued':
            queued++;
            break;
          case 'sent':
            sent++;
            break;
          case 'delivered':
            delivered++;
            break;
          case 'read':
            read++;
            break;
          case 'failed':
            failed++;
            break;
          default:
            notSent++;
            break;
        }
        switch (g.rsvpStatus.toLowerCase()) {
          case 'confirmed':
            accepted++;
            break;
          case 'declined':
            declined++;
            break;
          default:
            noReply++;
            break;
        }
      }
      return InvitationStatusCounters(
        total: rows.length,
        notSent: notSent,
        queued: queued,
        sent: sent,
        delivered: delivered,
        read: read,
        failed: failed,
        accepted: accepted,
        declined: declined,
        noReply: noReply,
      );
    });
  }

  /// Derives per-event guest + sent invitation summary counters locally from Drift.
  Stream<Map<int, LocalEventGuestSummary>> watchEventGuestSummariesByEvent() {
    return select(eventGuestsTable).watch().map((rows) {
      final result = <int, _MutableGuestSummary>{};
      for (final g in rows) {
        final acc = result.putIfAbsent(g.eventId, () => _MutableGuestSummary());
        acc.total++;
        acc.totalPeople += 1 + g.allowedCompanions;
        final wa = g.whatsappStatus.toLowerCase();
        if (wa == 'sent' || wa == 'delivered' || wa == 'read') {
          acc.sent++;
        }
        switch (g.rsvpStatus.toLowerCase()) {
          case 'confirmed':
            acc.confirmed++;
            acc.confirmedTotal += 1 + g.confirmedCompanions;
            break;
          case 'declined':
            acc.declined++;
            break;
          default:
            acc.pending++;
            break;
        }
        if (g.isCheckedIn) {
          acc.checkedIn++;
        }
      }
      return {
        for (final entry in result.entries) entry.key: entry.value.toSummary(),
      };
    });
  }

  /// Counts workspace records stored locally in Drift for account-deletion impact summary.
  Future<WorkspaceDeleteCounts> getWorkspaceDeleteCounts() async {
    final row = await customSelect(
      'SELECT '
      '(SELECT COUNT(*) FROM events) AS events_count, '
      '(SELECT COUNT(*) FROM directory_guests) AS guests_count, '
      '(SELECT COUNT(*) FROM event_guests) AS invitations_count, '
      '(SELECT COUNT(*) FROM venues) AS venues_count, '
      '(SELECT COUNT(*) FROM staff) AS staff_count, '
      '(SELECT COUNT(*) FROM checkin_logs) AS checkins_count, '
      "(SELECT COUNT(*) FROM events WHERE status = 'live') AS live_events_count",
    ).getSingle();
    return WorkspaceDeleteCounts(
      eventsCount: (row.data['events_count'] as int?) ?? 0,
      guestsCount: (row.data['guests_count'] as int?) ?? 0,
      invitationsCount: (row.data['invitations_count'] as int?) ?? 0,
      venuesCount: (row.data['venues_count'] as int?) ?? 0,
      staffCount: (row.data['staff_count'] as int?) ?? 0,
      checkInsCount: (row.data['checkins_count'] as int?) ?? 0,
      liveEventsCount: (row.data['live_events_count'] as int?) ?? 0,
    );
  }
}

class WorkspaceDeleteCounts {
  final int eventsCount;
  final int guestsCount;
  final int invitationsCount;
  final int venuesCount;
  final int staffCount;
  final int checkInsCount;
  final int liveEventsCount;

  const WorkspaceDeleteCounts({
    this.eventsCount = 0,
    this.guestsCount = 0,
    this.invitationsCount = 0,
    this.venuesCount = 0,
    this.staffCount = 0,
    this.checkInsCount = 0,
    this.liveEventsCount = 0,
  });

  bool get hasLiveEvent => liveEventsCount > 0;
}

class _MutableGuestSummary {
  int total = 0;
  int totalPeople = 0;
  int sent = 0;
  int confirmed = 0;
  int confirmedTotal = 0;
  int declined = 0;
  int pending = 0;
  int checkedIn = 0;

  LocalEventGuestSummary toSummary() => LocalEventGuestSummary(
        total: total,
        totalPeople: totalPeople,
        sent: sent,
        confirmed: confirmed,
        confirmedTotal: confirmedTotal,
        declined: declined,
        pending: pending,
        checkedIn: checkedIn,
      );
}

class LocalEventGuestSummary {
  final int total;
  final int totalPeople;
  final int sent;
  final int confirmed;
  final int confirmedTotal;
  final int declined;
  final int pending;
  final int checkedIn;

  const LocalEventGuestSummary({
    this.total = 0,
    this.totalPeople = 0,
    this.sent = 0,
    this.confirmed = 0,
    this.confirmedTotal = 0,
    this.declined = 0,
    this.pending = 0,
    this.checkedIn = 0,
  });
}

class InvitationStatusCounters {
  final int total;
  final int notSent;
  final int queued;
  final int sent;
  final int delivered;
  final int read;
  final int failed;
  final int accepted;
  final int declined;
  final int noReply;

  const InvitationStatusCounters({
    this.total = 0,
    this.notSent = 0,
    this.queued = 0,
    this.sent = 0,
    this.delivered = 0,
    this.read = 0,
    this.failed = 0,
    this.accepted = 0,
    this.declined = 0,
    this.noReply = 0,
  });

  int get totalSentOut => sent + delivered + read;
}

class EventPassWithLiveCount {
  final LocalEventPass pass;
  final int pendingCount;

  const EventPassWithLiveCount({
    required this.pass,
    required this.pendingCount,
  });

  int get liveEnteredCount => pass.enteredCount + pendingCount;
  bool get hasQuota => pass.quota != null;
  bool get isOverOrAtQuota => pass.quota != null && liveEnteredCount >= pass.quota!;
}

class PassEntryStats {
  final int totalEntered;
  final int? totalQuota;
  final int last15MinEntered;
  final Map<int, int> hourlyBuckets;

  const PassEntryStats({
    this.totalEntered = 0,
    this.totalQuota,
    this.last15MinEntered = 0,
    this.hourlyBuckets = const {},
  });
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
  if (val is Map && val['id'] != null) return _parseInt(val['id'], fallback);
  if (val is String && val.isNotEmpty) {
    return int.tryParse(val) ?? fallback;
  }
  return fallback;
}

int? _parseNullableInt(dynamic val) {
  if (val == null) return null;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is Map && val['id'] != null) return _parseNullableInt(val['id']);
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
