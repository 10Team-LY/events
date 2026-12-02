import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/api_constants.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/presentation/screens/event_details_screen.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/guests_provider.dart';
import 'package:events/src/features/guests/presentation/widgets/guest_selection_bottom_bar.dart';
import 'package:events/src/features/invitations/data/invitations_repository.dart';
import 'package:events/src/features/invitations/presentation/widgets/send_invitations_sheet.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _StubPhase4Adapter implements HttpClientAdapter {
  final List<String> paths = [];
  int sendCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add('${options.method} ${options.path}');

    if (options.path == ApiConstants.invitationsMessagingReadiness) {
      return ResponseBody.fromString(
        jsonEncode({
          'ready': true,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'template_name': 'marasam_invitation_rsvp',
          'template_approved': true,
          'pacing_seconds_per_message': 1.5,
          'estimated_seconds': 3,
          'counts': {
            'total_guests': 4,
            'valid_phones': 4,
            'unsent': 2,
            'no_reply': 3,
            'failed': 0,
          },
          'checks': [
            {
              'key': 'provider_channel',
              'ok': true,
              'label_ar': 'قناة التجربة جاهزة',
              'label_en': 'Sandbox channel ready',
              'required': true,
            },
          ],
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsCampaigns(42)) {
      sendCount++;
      return ResponseBody.fromString(
        jsonEncode({
          'campaign': {
            'id': 'camp-42',
            'event_id': 42,
            'name': 'Gala Night',
            'target_filter': 'unsent',
            'status': 'sending',
            'total_targets': 2,
            'queued_count': 2,
          },
          'queued_count': 2,
          'skipped_count': 0,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'outbox_ids': ['out-1', 'out-2'],
          'changes': const {},
          'deleted': const {},
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsDeliveryStats(42)) {
      return ResponseBody.fromString(
        jsonEncode({
          'event_id': 42,
          'access_mode': 'personal_invites',
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'summary': {
            'total_guests': 4,
            'not_sent': 2,
            'queued': 0,
            'sent': 1,
            'delivered': 1,
            'failed': 0,
            'confirmed': 1,
            'declined': 0,
            'pending': 3,
          },
          'deliveries': [],
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsSend(42)) {
      sendCount++;
      return ResponseBody.fromString(
        jsonEncode({
          'queued_count': 2,
          'skipped_count': 0,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'outbox_ids': ['out-1', 'out-2'],
          'changes': {
            'event_guests': [
              {
                'id': 101,
                'event': 42,
                'name': 'Salma',
                'phone': '+218912345678',
                'rsvp_status': 'pending',
                'whatsapp_status': 'queued',
                'qr_token': 'q1',
                'rsvp_token': 'r1',
                'version': 2,
              },
            ],
          },
          'deleted': {},
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsResendGuest(42, 101)) {
      return ResponseBody.fromString(
        jsonEncode({
          'queued_count': 1,
          'message_kind': 'qr_session_card',
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'changes': {
            'event_guests': [
              {
                'id': 101,
                'event': 42,
                'name': 'Salma',
                'phone': '+218912345678',
                'rsvp_status': 'confirmed',
                'whatsapp_status': 'sent',
                'qr_token': 'q1',
                'rsvp_token': 'r1',
                'version': 3,
              },
            ],
          },
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsSimulateWebhook(42)) {
      return ResponseBody.fromString(
        jsonEncode({
          'applied': 1,
          'guest_id': 101,
          'rsvp_status': 'confirmed',
          'whatsapp_status': 'delivered',
          'changes': {
            'event_guests': [
              {
                'id': 101,
                'event': 42,
                'name': 'Salma',
                'phone': '+218912345678',
                'rsvp_status': 'confirmed',
                'whatsapp_status': 'delivered',
                'qr_token': 'q1',
                'rsvp_token': 'r1',
                'version': 4,
              },
            ],
          },
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    return ResponseBody.fromString('{}', 404);
  }
}

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isOwner => true;

  @override
  bool get isStaff => false;

  @override
  bool get isAuthenticated => true;

  @override
  String? get role => 'organizer';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGuestsProvider extends ChangeNotifier implements GuestsProvider {
  final int _eventId = 42;
  final Set<int> _selected = {101, 102};

  @override
  int? get currentEventId => _eventId;

  @override
  Set<int> get selectedIds => _selected;

  @override
  int get selectedCount => _selected.length;

  @override
  bool get isSelectionMode => _selected.isNotEmpty;

  @override
  List<GuestItemModel> get guests => [
        GuestItemModel(
          id: 101,
          eventId: 42,
          name: 'Salma',
          phone: '+218912345678',
          qrToken: 'q1',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
        GuestItemModel(
          id: 102,
          eventId: 42,
          name: 'Tariq',
          phone: '+218923456789',
          qrToken: 'q2',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      ];

  @override
  void clearSelection() {
    _selected.clear();
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOnlineMonitor extends ChangeNotifier implements ConnectivityMonitor {
  @override
  bool get isOnline => true;

  @override
  bool get isOffline => false;

  @override
  bool get isValidated => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEventsRepo extends Fake implements EventsRepository {}

class _FakeGuestRepo extends Fake implements GuestRepository {}

class _FakeStaffRepo extends Fake implements StaffRepository {}

void main() {
  group('InvitationsRepository Phase 4 WhatsApp Dispatch & Drift Reconciliation', () {
    test('sendInvitations, resend & simulateWebhook reconcile guest changes into Drift', () async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 42,
              'title': 'Gala Night',
              'date': '2026-12-20T19:00:00Z',
              'access_mode': 'personal_invites',
              'version': 1,
            },
          ],
          'event_guests': [
            {
              'id': 101,
              'event': 42,
              'name': 'Salma',
              'phone': '+218912345678',
              'rsvp_status': 'pending',
              'whatsapp_status': 'not_sent',
              'qr_token': 'q1',
              'rsvp_token': 'r1',
              'version': 1,
            },
          ],
        },
        deleted: const {},
      );

      final dio = DioClient(dio: Dio());
      final adapter = _StubPhase4Adapter();
      dio.dio.httpClientAdapter = adapter;
      final repo = InvitationsRepository(dio, database: db);

      final sendRes = await repo.sendInvitations(eventId: 42);
      expect(sendRes.queuedCount, 2);
      expect(sendRes.isPlaceholder, isTrue);
      expect(adapter.sendCount, 1);

      var guests = await db.getEventGuests(42);
      expect(guests.first.whatsappStatus, 'queued');

      final resendRes = await repo.resendGuestInvitation(eventId: 42, eventGuestId: 101);
      expect(resendRes.queuedCount, 1);
      guests = await db.getEventGuests(42);
      expect(guests.first.whatsappStatus, 'sent');

      await repo.simulateWebhook(eventId: 42, eventGuestId: 101, action: 'confirm');
      guests = await db.getEventGuests(42);
      expect(guests.first.rsvpStatus, 'confirmed');
      expect(guests.first.whatsappStatus, 'delivered');

      await db.close();
    });
  });

  group('Phase 4 UI Surfaces (SendInvitationsSheet, SelectionBar & Details)', () {
    testWidgets('SendInvitationsSheet renders sandbox notice, stats & dispatches bulk at 320px/200%',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      final dio = DioClient(dio: Dio());
      final adapter = _StubPhase4Adapter();
      dio.dio.httpClientAdapter = adapter;
      final repo = InvitationsRepository(dio, database: db);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppDatabase>.value(value: db),
            Provider<InvitationsRepository>.value(value: repo),
            ChangeNotifierProvider<ConnectivityMonitor>(
              create: (_) => _FakeOnlineMonitor(),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const Scaffold(body: SendInvitationsSheet(eventId: 42)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Placeholder Sandbox active'), findsOneWidget);
      expect(find.textContaining('Sandbox channel ready'), findsOneWidget);
      expect(find.text('Send Now'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(Checkbox),
        200.0,
        scrollable: find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Send Now'));
      await tester.tap(find.text('Send Now'));
      await tester.pumpAndSettle();
      expect(adapter.sendCount, 1);

      await tester.pump(const Duration(seconds: 4));
      await db.close();
    });

    testWidgets('GuestSelectionBottomBar enables Send Invitations and EventDetailsScreen hides it for event_pass',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 42,
              'title': 'Personal Event',
              'date': '2026-12-20T19:00:00Z',
              'access_mode': 'personal_invites',
              'version': 1,
            },
            {
              'id': 43,
              'title': 'Pass Event',
              'date': '2026-12-21T19:00:00Z',
              'access_mode': 'event_pass',
              'version': 1,
            },
          ],
        },
        deleted: const {},
      );

      final fakeGuests = _FakeGuestsProvider();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GuestSelectionBottomBar(provider: fakeGuests),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Send Invitations'), findsOneWidget);

      final evProv = EventsProvider(_FakeEventsRepo(), database: db);
      final gProv = GuestsProvider(_FakeGuestRepo(), database: db);
      final sProv = StaffProvider(_FakeStaffRepo(), database: db);

      // personal_invites shows Send Invitations quick action
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppDatabase>.value(value: db),
            ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuthProvider()),
            ChangeNotifierProvider<EventsProvider>.value(value: evProv),
            ChangeNotifierProvider<GuestsProvider>.value(value: gProv),
            ChangeNotifierProvider<StaffProvider>.value(value: sProv),
            ChangeNotifierProvider<ConnectivityMonitor>(
              create: (_) => ConnectivityMonitor(),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: EventDetailsScreen(eventId: 42),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Send Invitations'), findsOneWidget);

      // event_pass does not show Send Invitations quick action
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppDatabase>.value(value: db),
            ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuthProvider()),
            ChangeNotifierProvider<EventsProvider>.value(value: evProv),
            ChangeNotifierProvider<GuestsProvider>.value(value: gProv),
            ChangeNotifierProvider<StaffProvider>.value(value: sProv),
            ChangeNotifierProvider<ConnectivityMonitor>(
              create: (_) => ConnectivityMonitor(),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: EventDetailsScreen(key: ValueKey(43), eventId: 43),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Send Invitations'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      evProv.dispose();
      gProv.dispose();
      sProv.dispose();
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
