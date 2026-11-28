import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/sync/sync_service.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/utils/external_launcher.dart';
import 'package:events/src/core/widgets/app_stacked_bar.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/presentation/screens/event_details_screen.dart';
import 'package:events/src/features/events/presentation/widgets/event_staff_tab.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/guests_provider.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class _FakeEventsRepository extends Fake implements EventsRepository {}

class _FakeStaffRepository extends Fake implements StaffRepository {
  int renotifyCalls = 0;
  int? lastRenotifyEventId;
  List<int>? lastRenotifyStaffIds;
  bool? lastRenotifyReadd;

  @override
  Future<({int renotifiedCount, List<int> skippedRateLimited})> renotifyEventStaff(
    int eventId,
    List<int> staffIds, {
    bool readd = false,
  }) async {
    renotifyCalls++;
    lastRenotifyEventId = eventId;
    lastRenotifyStaffIds = staffIds;
    lastRenotifyReadd = readd;
    return (renotifiedCount: staffIds.length, skippedRateLimited: <int>[]);
  }
}

class _FakeGuestRepository extends Fake implements GuestRepository {}

class _TestLauncherDelegate implements LauncherPlatformDelegate {
  final List<Uri> launchedUris = [];
  final List<String> copiedStrings = [];

  @override
  Future<bool> launch(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    launchedUris.add(uri);
    return true;
  }

  @override
  Future<void> copyToClipboard(String text) async {
    copiedStrings.add(text);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late _TestLauncherDelegate fakeLauncher;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fakeLauncher = _TestLauncherDelegate();
    ExternalLauncher.setDelegateForTesting(fakeLauncher);
  });

  tearDown(() async {
    ExternalLauncher.resetDelegate();
    await db.close();
  });

  Widget wrapWithProviders(
    Widget child, {
    required EventsProvider eventsProvider,
    required StaffProvider staffProvider,
    required GuestsProvider guestsProvider,
  }) {
    final eventsRepo = _FakeEventsRepository();
    final staffRepo = _FakeStaffRepository();
    final guestRepo = _FakeGuestRepository();
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: db),
        Provider<AppDatabase?>.value(value: db),
        Provider<SyncService?>.value(value: null),
        Provider<EventsRepository>.value(value: eventsRepo),
        Provider<StaffRepository>.value(value: staffRepo),
        Provider<GuestRepository>.value(value: guestRepo),
        ChangeNotifierProvider<EventsProvider>.value(value: eventsProvider),
        ChangeNotifierProvider<StaffProvider>.value(value: staffProvider),
        ChangeNotifierProvider<GuestsProvider>.value(value: guestsProvider),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.light().copyWith(
          extensions: const [AppColors.light],
        ),
        home: child,
      ),
    );
  }

  Future<void> cleanupWidgetTest(
    WidgetTester tester,
    EventsProvider eventsProvider,
    StaffProvider staffProvider,
    GuestsProvider guestsProvider,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    eventsProvider.dispose();
    staffProvider.dispose();
    guestsProvider.dispose();
    // Flush Drift StreamQueryStore markAsClosed zero-duration timer inside FakeAsync
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> seedEventFixture() async {
    await db.applySyncChanges(
      cursor: 10,
      changes: {
        'venues': [
          {
            'id': 7,
            'name': 'Al-Faisaliah Hall',
            'address': 'King Fahd Rd, Riyadh',
            'city': 'Riyadh',
            'latitude': 24.6901,
            'longitude': 46.6852,
            'capacity': 400,
            'version': 1,
          },
        ],
        'events': [
          {
            'id': 10,
            'title': 'MARASAM Summit',
            'date': DateTime.now().add(const Duration(days: 3)).toIso8601String(),
            'venue_id': 7,
            'venue_name': 'Al-Faisaliah Hall',
            'venue_address': 'King Fahd Rd, Riyadh',
            'status': 'upcoming',
            'expected_guests': 20,
            'invited_count': 6,
            'confirmed_total': 2,
            'guest_summary': {
              'total_people': 6,
              'invited_count': 6,
              'confirmed_total': 2,
              'total_guests': 3,
              'confirmed': 2,
              'declined': 1,
              'pending': 3,
              'checked_in': 0,
            },
            'version': 1,
          },
        ],
        'staff': [
          {
            'id': 55,
            'username': 'noura_gate',
            'email': 'noura@marasam.sa',
            'full_name': 'Noura Al-Qahtani',
            'phone_number': '+966501112233',
            'role': 'staff',
            'is_active': true,
            'status': 'active',
            'assigned_event_ids': [10],
            'version': 1,
          },
        ],
        'event_staff': [
          {
            'id': 901,
            'event': 10,
            'staff': 55,
            'staff_name': 'Noura Al-Qahtani',
            'staff_phone': '+966501112233',
            'role_label': 'Gate Lead',
            'gate_name': 'Gate A',
            'response_status': 'accepted',
            'accepted_at': DateTime.now().toIso8601String(),
            'can_scan': true,
            'can_manage_guests': false,
            'can_manage_tables': false,
            'can_view_reports': false,
            'version': 1,
          },
        ],
        'event_guests': [
          {
            'id': 301,
            'event': 10,
            'name': 'Confirmed Guest',
            'phone': '+966500000001',
            'qr_token': 'qr-301',
            'allowed_companions': 1,
            'confirmed_companions': 1,
            'rsvp_status': 'confirmed',
            'is_checked_in': false,
            'version': 1,
          },
          {
            'id': 302,
            'event': 10,
            'name': 'Declined Guest',
            'phone': '+966500000002',
            'qr_token': 'qr-302',
            'allowed_companions': 0,
            'confirmed_companions': 0,
            'rsvp_status': 'declined',
            'is_checked_in': false,
            'version': 1,
          },
          {
            'id': 303,
            'event': 10,
            'name': 'Pending Guest',
            'phone': '+966500000003',
            'qr_token': 'qr-303',
            'allowed_companions': 2,
            'confirmed_companions': 0,
            'rsvp_status': 'pending',
            'is_checked_in': false,
            'version': 1,
          },
        ],
      },
      deleted: const {},
    );
  }

  group('EventDetailsScreen 4 Defects Regression Tests', () {
    test('watchEventStaff joins event_staff + staff and removes on tombstone delete', () async {
      await seedEventFixture();

      final rows = await db.watchEventStaff(10).first;
      expect(rows.length, equals(1));
      expect(rows.first.displayName, equals('Noura Al-Qahtani'));
      expect(rows.first.assignment.gateName, equals('Gate A'));
      expect(rows.first.assignment.acceptedAt, isNotNull);

      await db.applySyncChanges(
        cursor: 11,
        changes: const {},
        deleted: const {
          'event_staff': [901],
        },
      );

      final afterDelete = await db.watchEventStaff(10).first;
      expect(afterDelete, isEmpty);
    });

    test('getAssignmentForEvent handles multiple teammate rows without throwing StateError', () async {
      await seedEventFixture();
      await db.applySyncChanges(
        cursor: 11,
        changes: {
          'event_staff': [
            {
              'id': 902,
              'event': 10,
              'staff': 56,
              'staff_name': 'Omar Gate',
              'staff_phone': '+966509991122',
              'role_label': 'Gate Scanner',
              'gate_name': 'Gate B',
              'response_status': 'accepted',
              'accepted_at': DateTime.now().toIso8601String(),
              'can_scan': true,
              'can_manage_guests': false,
              'can_manage_tables': false,
              'can_view_reports': false,
              'version': 1,
            },
          ],
        },
        deleted: const {},
      );

      final single = await db.getAssignmentForEvent(10);
      expect(single, isNotNull);
      final specific = await db.getAssignmentForEvent(10, staffId: 56);
      expect(specific?.staffId, equals(56));
    });

    testWidgets(
      'Defect 1, 2, 3: renders EventStaff card, opens resolved LocalVenue directions, and displays Declined overview + AppStackedBar',
      (tester) async {
        await tester.runAsync(() => seedEventFixture());

        final eventsProvider = EventsProvider(_FakeEventsRepository(), database: db);
        final staffProvider = StaffProvider(_FakeStaffRepository(), database: db);
        final guestsProvider = GuestsProvider(_FakeGuestRepository(), database: db);

        await tester.pumpWidget(
          wrapWithProviders(
            const EventDetailsScreen(eventId: 10),
            eventsProvider: eventsProvider,
            staffProvider: staffProvider,
            guestsProvider: guestsProvider,
          ),
        );
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pumpAndSettle();

        final listView = find.byType(ListView).first;

        // Defect 2: Directions button resolves LocalVenue (24.6901, 46.6852) from Drift by event.venueId
        final directionsBtn = find.byIcon(Icons.directions_rounded);
        expect(directionsBtn, findsOneWidget);
        await tester.tap(directionsBtn);
        await tester.pump();
        expect(fakeLauncher.launchedUris, isNotEmpty);
        expect(
          fakeLauncher.launchedUris.first.toString(),
          contains('24.6901,46.6852'),
        );

        // Defect 3: Attendance overview shows Declined count and AppStackedBar (headcounts: 1 confirmed, 1 declined, 1 pending)
        expect(find.text('Attendance Overview'), findsOneWidget);
        expect(find.text('Declined'), findsOneWidget);
        final stackedBar = tester.widget<AppStackedBar>(find.byType(AppStackedBar));
        expect(stackedBar.confirmed, equals(1));
        expect(stackedBar.declined, equals(1));
        expect(stackedBar.pending, equals(1));

        // Defect 1: Assigned Gate Staff card streams EventStaff rows
        await tester.drag(listView, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(find.text('Noura Al-Qahtani'), findsOneWidget);

        await cleanupWidgetTest(tester, eventsProvider, staffProvider, guestsProvider);
      },
    );

    testWidgets(
      'Defect 4: tapping staff card in EventStaffTab shows labeled actions with distinct icons and working Re-notify',
      (tester) async {
        await tester.runAsync(() => seedEventFixture());

        final fakeStaffRepo = _FakeStaffRepository();
        final eventsProvider = EventsProvider(_FakeEventsRepository(), database: db);
        final staffProvider = StaffProvider(fakeStaffRepo, database: db);
        final guestsProvider = GuestsProvider(_FakeGuestRepository(), database: db);

        await tester.pumpWidget(
          wrapWithProviders(
            const Scaffold(body: EventStaffTab(eventId: 10)),
            eventsProvider: eventsProvider,
            staffProvider: staffProvider,
            guestsProvider: guestsProvider,
          ),
        );
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pumpAndSettle();

        final staffText = find.text('Noura Al-Qahtani');
        expect(staffText, findsOneWidget);

        await tester.tap(staffText);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // Every action displays visible text label beneath an unambiguous icon
        expect(find.text('Call'), findsOneWidget);
        expect(find.text('WhatsApp'), findsOneWidget);
        expect(find.text('Add again'), findsOneWidget);
        expect(find.text('Replace'), findsOneWidget);
        expect(find.text('Remove'), findsOneWidget);
        expect(find.byIcon(Icons.person_add_alt_1_rounded), findsOneWidget);
        expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);
        expect(find.byIcon(Icons.sync_rounded), findsNothing);
        expect(find.byIcon(Icons.person_add_rounded), findsNothing);

        // Tapping Add again closes sheet, invokes StaffRepository.renotifyEventStaff(readd: true), and shows toast
        await tester.tap(find.text('Add again'));
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(fakeStaffRepo.renotifyCalls, equals(1));
        expect(fakeStaffRepo.lastRenotifyEventId, equals(10));
        expect(fakeStaffRepo.lastRenotifyStaffIds, equals([55]));
        expect(fakeStaffRepo.lastRenotifyReadd, isTrue);
        expect(find.text('Staff re-added and notified successfully'), findsOneWidget);

        // Drain AppToast auto-dismiss timer cleanly before teardown
        await tester.pump(const Duration(seconds: 4));
        await cleanupWidgetTest(tester, eventsProvider, staffProvider, guestsProvider);
      },
    );
  });
}
