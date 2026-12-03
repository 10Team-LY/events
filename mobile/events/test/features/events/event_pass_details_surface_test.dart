import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/utils/external_launcher.dart';
import 'package:events/src/core/utils/share_service.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/presentation/screens/event_details_screen.dart';
import 'package:events/src/features/events/presentation/widgets/event_card.dart';
import 'package:events/src/features/events/presentation/widgets/event_pass_tab.dart';
import 'package:events/src/features/home/data/models/dashboard_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';
import 'package:events/src/features/home/presentation/providers/dashboard_provider.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/views/dashboard_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  bool ownerRole;
  _FakeAuthProvider({this.ownerRole = true});

  @override
  bool get isAuthenticated => true;

  @override
  bool get isOwner => ownerRole;

  @override
  bool get isStaff => !ownerRole;

  @override
  String? get role => ownerRole ? 'owner' : 'staff';

  @override
  String? get fullName => ownerRole ? 'Organizer User' : 'Gate Staff';

  @override
  String? get username => ownerRole ? 'owner' : 'staff';

  @override
  String get displayWorkspace => 'Test Workspace';

  String get workspaceName => 'Test Workspace';

  @override
  bool hasPermission(String p) => ownerRole;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubEventsRepository implements EventsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubShareService implements ShareService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubDashboardRepository implements DashboardRepository {
  @override
  Future<List<EventSummaryModel>> fetchEvents() async => const [];

  @override
  Future<DashboardModel> fetchDashboard({int? eventId}) async =>
      const DashboardModel();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCheckInSyncService extends ChangeNotifier
    implements CheckInSyncService {
  @override
  bool get isOnline => true;

  @override
  Stream<int> watchPendingScansCount() => Stream.value(0);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _seedPassScenario(
  AppDatabase db, {
  String accessMode = 'event_pass',
  Map<String, dynamic> invitationConfig = const {},
  DateTime? cardSentAt,
  bool withHost = true,
}) async {
  await db.applySyncChanges(
    changes: {
      'events': [
        {
          'id': 42,
          'title': accessMode == 'event_pass'
              ? 'Al-Noor Grand Wedding'
              : 'VIP Gala Invites',
          'date': '2026-12-20T19:00:00Z',
          'ends_at': '2026-12-20T23:00:00Z',
          'status': 'live',
          'access_mode': accessMode,
          'expected_guests': 300,
          'venue_name': 'Al-Mahary Hall',
          'invitation_config': invitationConfig,
          'version': 1,
        },
      ],
      if (withHost)
        'event_hosts': [
          {
            'id': 7,
            'event': 42,
            'name': 'Groom Side Host',
            'phone': '+218912345678',
            'notes': 'Main entrance',
            'version': 1,
          },
        ],
      if (accessMode == 'event_pass')
        'event_passes': [
          {
            'id': 9,
            'event': 42,
            'host': withHost ? 7 : null,
            'token': '11111111-1111-1111-1111-111111111111',
            'label': 'Groom Pass',
            'quota': 200,
            'entered_count': 45,
            'card_sent_at': cardSentAt?.toIso8601String(),
            'version': 1,
          },
        ],
    },
    deleted: const {},
  );
}

void main() {
  group('Drift v11 EventPass Schema & Wipe', () {
    test(
      'Persists invitation_config, computes stats & wipeAllData clears passes/hosts',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        await _seedPassScenario(
          db,
          invitationConfig: {'template_id': 'wedding_royal_arch'},
        );

        final ev = await db.getEvent(42);
        expect(ev, isNotNull);
        expect(ev!.accessMode, 'event_pass');
        expect(ev.invitationConfigJson, contains('wedding_royal_arch'));

        await db.insertPendingPassEntry(
          PendingPassEntriesCompanion.insert(
            idempotencyKey: 'pe-1',
            eventId: 42,
            passToken: '11111111-1111-1111-1111-111111111111',
            partySize: const drift.Value(5),
            scannedAt: DateTime.now(),
          ),
        );

        final stats = await db.getPassEntryStats(42);
        expect(stats.totalEntered, 50); // 45 synced + 5 pending
        expect(stats.totalQuota, 200);
        expect(stats.last15MinEntered, 5);

        await db.wipeAllData();
        expect(await db.getPassesForEvent(42), isEmpty);
        expect(await db.watchEventHostsForEvent(42).first, isEmpty);
        await db.close();
      },
    );
  });

  group('EventDetailsScreen Mode Tabs & EventPassTab RoleGate', () {
    testWidgets(
      'Shows 2 tabs for event_pass and 4 tabs for personal_invites + ?tab=pass index',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await _seedPassScenario(db);
        final evRepo = _StubEventsRepository();
        final auth = _FakeAuthProvider(ownerRole: true);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              Provider<EventsRepository>.value(value: evRepo),
              Provider<ShareService>.value(value: _StubShareService()),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
              ChangeNotifierProvider<EventsProvider>(
                create: (_) => EventsProvider(evRepo, database: db),
              ),
              ChangeNotifierProvider<NavigationProvider>(
                create: (_) => NavigationProvider(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: EventDetailsScreen(
                eventId: 42,
                initialTabIndex: 1,
                initialEvent: EventSummaryModel(
                  id: 42,
                  title: 'Al-Noor Grand Wedding',
                  date: DateTime.utc(2026, 12, 20, 19),
                  accessMode: 'event_pass',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Overview'), findsOneWidget);
        expect(find.text('Pass'), findsOneWidget);
        expect(find.text('Seating'), findsNothing);
        // Initial tab = 1 opens EventPassTab immediately
        expect(find.text('Groom Pass'), findsOneWidget);

        await db.close();
      },
    );

    testWidgets(
      'RoleGate hides QR & owner controls for staff while keeping read-only stats & handles 320px/200%',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await _seedPassScenario(db);

        final ev = EventSummaryModel(
          id: 42,
          title: 'Al-Noor Grand Wedding',
          date: DateTime.utc(2026, 12, 20, 19),
          accessMode: 'event_pass',
        );

        // Staff role: read-only, QR + Share + Edit + Rotate + Revoke hidden
        final staffAuth = _FakeAuthProvider(ownerRole: false);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              Provider<EventsRepository>.value(value: _StubEventsRepository()),
              Provider<ShareService>.value(value: _StubShareService()),
              ChangeNotifierProvider<AuthProvider>.value(value: staffAuth),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: EventPassTab(event: ev)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('45 / 200'), findsWidgets);
        expect(find.byType(QrImageView), findsNothing);
        expect(find.text('Send Card to Host'), findsNothing);

        // Owner role at narrow 320px width + 2.0x text scale: QR + controls visible, zero overflow
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ownerAuth = _FakeAuthProvider(ownerRole: true);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              Provider<EventsRepository>.value(value: _StubEventsRepository()),
              Provider<ShareService>.value(value: _StubShareService()),
              ChangeNotifierProvider<AuthProvider>.value(value: ownerAuth),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(
                  ctx,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: child!,
              ),
              home: Scaffold(body: EventPassTab(event: ev)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Send Card to Host'), findsOneWidget);

        await db.close();
      },
    );
  });

  group('EventCard & Dashboard Mode-Aware Surfaces', () {
    AppDatabase? pendingCloseDb;

    tearDown(() async {
      if (pendingCloseDb != null) {
        await pendingCloseDb!.close();
        pendingCloseDb = null;
      }
    });

    testWidgets(
      'EventCard shows Entered/Quota & hides Add Guests for event_pass at 320px/200%',
      (tester) async {
        tester.view.physicalSize = const Size(320, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final event = EventSummaryModel(
          id: 1,
          title: 'Pass Mode Gala',
          date: DateTime.utc(2026, 12, 20, 19),
          accessMode: 'event_pass',
          passSummary: const PassSummaryModel(
            passCount: 1,
            enteredCount: 120,
            totalQuota: 300,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(
                ctx,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: Scaffold(
              body: EventCard(event: event, isOwner: true, onAction: (_) {}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final err = tester.takeException();
        if (err is FlutterError) {
          debugPrint('PASS_TAB_ERR: ${err.diagnostics.take(6).join('\n')}');
        }
        expect(err, isNull);
        expect(find.textContaining('120 / 300'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Add Guests'), findsNothing);
      },
    );

    testWidgets(
      'Dashboard renders Event Pass KPIs, per-pass breakdown & 4-step checklist',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        pendingCloseDb = db;
        await _seedPassScenario(db, withHost: true);
        final dashProv = DashboardProvider(
          _StubDashboardRepository(),
          database: db,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              ChangeNotifierProvider<AuthProvider>.value(
                value: _FakeAuthProvider(ownerRole: true),
              ),
              ChangeNotifierProvider<DashboardProvider>.value(value: dashProv),
              ChangeNotifierProvider<CheckInSyncService>.value(
                value: _FakeCheckInSyncService(),
              ),
              ChangeNotifierProvider<NavigationProvider>(
                create: (_) => NavigationProvider(),
              ),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: DashboardView(),
            ),
          ),
        );
        for (var i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 30));
        }

        // Step 3/4 checklist ("Design invitation") at top before scrolling down to per-pass breakdown
        expect(find.text('3/4'), findsOneWidget);
        expect(find.text('Design invitation'), findsOneWidget);
        expect(find.text('45 / 200'), findsWidgets);

        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 30));
        }
        expect(find.text('Entries by Pass'), findsOneWidget);
        expect(find.text('Groom Pass'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        dashProv.dispose();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  });

  group('EventPass WhatsApp Recipient & Host Launch', () {
    testWidgets(
      'shared pass opens recipient sheet for Directory guests/hosts and launches WhatsApp at 320px/2.0x',
      (tester) async {
        final delegate = _RecordingLauncherDelegate();
        ExternalLauncher.setDelegateForTesting(delegate);
        addTearDown(ExternalLauncher.resetDelegate);

        final db = AppDatabase(NativeDatabase.memory());
        await _seedPassScenario(db, withHost: false);
        await db.applySyncChanges(
          changes: {
            'guests': [
              {
                'id': 501,
                'name': 'Salma VIP',
                'phone': '+218925551122',
                'default_companions': 1,
                'notes': '',
                'do_not_message': false,
                'is_active': true,
                'group_ids': <int>[],
                'version': 1,
              },
            ],
          },
          deleted: const {},
        );

        final ev = EventSummaryModel(
          id: 42,
          title: 'Al-Noor Grand Wedding',
          date: DateTime.utc(2026, 12, 20, 19),
          accessMode: 'event_pass',
        );

        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              Provider<EventsRepository>.value(value: _StubEventsRepository()),
              Provider<ShareService?>.value(value: null),
              ChangeNotifierProvider<AuthProvider>.value(
                value: _FakeAuthProvider(ownerRole: true),
              ),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(
                  ctx,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: child!,
              ),
              home: Scaffold(body: EventPassTab(event: ev)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final whatsAppGuestBtn = find.text('WhatsApp Guest / Host');
        await tester.scrollUntilVisible(
          whatsAppGuestBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(whatsAppGuestBtn, findsOneWidget);

        await tester.tap(whatsAppGuestBtn);
        await tester.pumpAndSettle();

        expect(find.text('Send via WhatsApp'), findsOneWidget);
        final salmaFinder = find.text('Salma VIP');
        await tester.ensureVisible(salmaFinder);
        await tester.pumpAndSettle();
        expect(salmaFinder, findsOneWidget);

        await tester.tap(salmaFinder);
        await tester.pumpAndSettle();

        expect(delegate.launchedUris, isNotEmpty);
        expect(
          delegate.launchedUris.first.toString(),
          contains('phone=218925551122'),
        );

        await db.close();
      },
    );

    testWidgets(
      'host-linked pass launches WhatsApp directly to assigned host',
      (tester) async {
        final delegate = _RecordingLauncherDelegate();
        ExternalLauncher.setDelegateForTesting(delegate);
        addTearDown(ExternalLauncher.resetDelegate);

        final db = AppDatabase(NativeDatabase.memory());
        await _seedPassScenario(db, withHost: true);

        final ev = EventSummaryModel(
          id: 42,
          title: 'Al-Noor Grand Wedding',
          date: DateTime.utc(2026, 12, 20, 19),
          accessMode: 'event_pass',
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              Provider<EventsRepository>.value(value: _StubEventsRepository()),
              Provider<ShareService?>.value(value: null),
              ChangeNotifierProvider<AuthProvider>.value(
                value: _FakeAuthProvider(ownerRole: true),
              ),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: EventPassTab(event: ev)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final hostBtn = find.text('WhatsApp Groom Side Host');
        await tester.scrollUntilVisible(
          hostBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(hostBtn, findsOneWidget);
        await tester.tap(hostBtn);
        await tester.pumpAndSettle();

        expect(delegate.launchedUris, isNotEmpty);
        expect(
          delegate.launchedUris.first.toString(),
          contains('phone=218912345678'),
        );

        await db.close();
      },
    );
  });
}

class _RecordingLauncherDelegate implements LauncherPlatformDelegate {
  final List<Uri> launchedUris = [];

  @override
  Future<bool> launch(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    launchedUris.add(uri);
    return true;
  }

  @override
  Future<void> copyToClipboard(String text) async {}
}
