import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/api_constants.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/utils/share_service.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/presentation/providers/guests_provider.dart';
import 'package:events/src/features/guests/presentation/widgets/guest_details_sheet.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';
import 'package:events/src/features/invitations/data/invitations_repository.dart';
import 'package:events/src/features/invitations/presentation/widgets/event_invitations_tab.dart';
import 'package:events/src/features/invitations/presentation/widgets/send_invitations_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class _StubPhase5Adapter implements HttpClientAdapter {
  final List<String> calls = [];
  bool readyState = true;
  int bulkSendPosts = 0;
  int campaignPosts = 0;
  int pauseCalls = 0;
  String? lastSendFilter;
  String? lastActionMode;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    Map<String, dynamic> bodyJson = const {};
    if (options.data is Map) {
      bodyJson = Map<String, dynamic>.from(options.data as Map);
    }

    if (options.path == ApiConstants.invitationsMessagingReadiness) {
      return ResponseBody.fromString(
        jsonEncode({
          'ready': readyState,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'template_name': 'marasam_invitation_rsvp',
          'template_approved': true,
          'pacing_seconds_per_message': 2.0,
          'estimated_seconds': 6,
          'counts': {
            'total_guests': 5,
            'valid_phones': readyState ? 5 : 0,
            'unsent': 2,
            'no_reply': 3,
            'failed': 1,
          },
          'checks': [
            {
              'key': 'provider_channel',
              'ok': true,
              'label_ar': 'قناة الإرسال جاهزة',
              'label_en': 'Sandbox channel ready',
              'required': true,
            },
            {
              'key': 'recipients_phones',
              'ok': readyState,
              'label_ar': 'أرقام هواتف صالحة',
              'label_en': readyState
                  ? 'Valid recipient phones (5/5)'
                  : 'Valid recipient phones (0/5)',
              'required': true,
            },
          ],
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsMessagePreview) {
      return ResponseBody.fromString(
        jsonEncode({
          'text': 'مرحباً Salma، يسعدنا دعوتكم لحفل الزفاف',
          'warnings': [],
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsCampaigns(99) &&
        options.method == 'GET') {
      return ResponseBody.fromString(
        jsonEncode({
          'results': [
            {
              'id': '00000000-0000-0000-0000-000000000099',
              'event_id': 99,
              'name': 'Autumn Wave',
              'target_filter': 'unsent',
              'message_lang': 'ar',
              'status': 'paused',
              'consent_accepted': true,
              'pacing_seconds': 1.5,
              'estimated_remaining_seconds': 3,
              'total_targets': 5,
              'queued_count': 1,
              'sent_count': 2,
              'delivered_count': 1,
              'read_count': 1,
              'failed_count': 1,
            },
          ],
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsCampaigns(99) &&
        options.method == 'POST') {
      campaignPosts++;
      lastActionMode = bodyJson['action_mode']?.toString();
      return ResponseBody.fromString(
        jsonEncode({
          'campaign': {
            'id': '00000000-0000-0000-0000-000000000100',
            'event_id': 99,
            'name': 'Autumn Wave',
            'target_filter': bodyJson['filter'] ?? 'unsent',
            'status': lastActionMode == 'draft' ? 'draft' : 'sending',
            'total_targets': 2,
            'queued_count': lastActionMode == 'draft' ? 0 : 2,
          },
          'queued_count': lastActionMode == 'draft' ? 0 : 2,
          'skipped_count': 0,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'changes': const {},
          'deleted': const {},
        }),
        lastActionMode == 'draft' ? 201 : 200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationsSend(99) &&
        options.method == 'POST') {
      bulkSendPosts++;
      lastSendFilter = bodyJson['filter']?.toString();
      return ResponseBody.fromString(
        jsonEncode({
          'queued_count': 1,
          'skipped_count': 0,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'outbox_ids': ['bulk-1'],
          'changes': const {},
          'deleted': const {},
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path.contains('/pause/')) {
      pauseCalls++;
      return ResponseBody.fromString(
        jsonEncode({
          'campaign': {
            'id': '00000000-0000-0000-0000-000000000099',
            'event_id': 99,
            'name': 'Autumn Wave',
            'status': 'paused',
            'total_targets': 5,
          },
          'changes': const {},
          'deleted': const {},
        }),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    }

    if (options.path == ApiConstants.invitationGuestCard(99, 5)) {
      return ResponseBody.fromBytes(
        Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
        200,
        headers: {Headers.contentTypeHeader: ['image/png']},
      );
    }

    return ResponseBody.fromString('{}', 200);
  }
}

class _OnlineMonitor extends ChangeNotifier implements ConnectivityMonitor {
  @override
  bool get isOnline => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEventsRepo extends Fake implements EventsRepository {}

class _FakeDashboardRepo extends Fake implements DashboardRepository {}

class _FakeGuestsProvider extends Fake implements GuestsProvider {}

Future<void> _seedPhase5Data(AppDatabase db) async {
  await db.applySyncChanges(
    changes: {
      'events': [
        {
          'id': 99,
          'title': 'Royal Wedding',
          'date': '2026-12-25T20:00:00Z',
          'access_mode': 'personal_invites',
          'invitation_config': {'template_id': 'wedding_royal_arch'},
          'version': 1,
        },
      ],
      'event_guests': [
        {
          'id': 1,
          'event': 99,
          'name': 'Amina Hassan',
          'phone': '+218911111111',
          'rsvp_status': 'pending',
          'whatsapp_status': 'queued',
          'qr_token': 'qr-1',
          'rsvp_token': 'r-1',
          'version': 1,
        },
        {
          'id': 2,
          'event': 99,
          'name': 'Bilal Omar',
          'phone': '+218912222222',
          'rsvp_status': 'pending',
          'whatsapp_status': 'sent',
          'whatsapp_sent_at': '2026-12-20T10:00:00Z',
          'qr_token': 'qr-2',
          'rsvp_token': 'r-2',
          'version': 1,
        },
        {
          'id': 3,
          'event': 99,
          'name': 'Dina Ali',
          'phone': '+218913333333',
          'rsvp_status': 'confirmed',
          'rsvp_source': 'whatsapp',
          'whatsapp_status': 'read',
          'whatsapp_sent_at': '2026-12-20T10:00:00Z',
          'whatsapp_delivered_at': '2026-12-20T10:01:00Z',
          'whatsapp_read_at': '2026-12-20T10:02:00Z',
          'table_number': 'T-07',
          'qr_token': 'qr-3',
          'rsvp_token': 'r-3',
          'version': 1,
        },
        {
          'id': 4,
          'event': 99,
          'name': 'Fadi Tariq',
          'phone': '+218914444444',
          'rsvp_status': 'declined',
          'rsvp_source': 'whatsapp',
          'whatsapp_status': 'delivered',
          'table_number': 'T-02',
          'qr_token': 'qr-declined',
          'rsvp_token': 'r-4',
          'version': 1,
        },
        {
          'id': 5,
          'event': 99,
          'name': 'Noura Salem',
          'phone': '+218915555555',
          'rsvp_status': 'pending',
          'whatsapp_status': 'failed',
          'whatsapp_error': 'Phone not registered',
          'whatsapp_failed_at': '2026-12-20T10:05:00Z',
          'qr_token': 'qr-5',
          'rsvp_token': 'r-5',
          'version': 1,
        },
      ],
    },
    deleted: const {},
  );
}

void main() {
  group('Phase 5 Local-First Drift Counters & Wipe', () {
    test('watchInvitationCounters, guest summaries & wipeAllData work cleanly', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedPhase5Data(db);

      final counters = await db.watchInvitationCounters(99).first;
      expect(counters.total, 5);
      expect(counters.queued, 1);
      expect(counters.sent, 1);
      expect(counters.delivered, 1);
      expect(counters.read, 1);
      expect(counters.failed, 1);
      expect(counters.accepted, 1);
      expect(counters.declined, 1);
      expect(counters.noReply, 3);

      final perEvent = await db.watchEventGuestSummariesByEvent().first;
      expect(perEvent[99]?.sent, 3); // sent + delivered + read
      expect(perEvent[99]?.confirmed, 1);
      expect(perEvent[99]?.declined, 1);
      expect(perEvent[99]?.pending, 3);

      await db.wipeAllData();
      expect(await db.getEventGuests(99), isEmpty);
      await db.close();
    });

    test('Gate CheckInSyncService prompts on declined guest, allows pending, blocks duplicate', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedPhase5Data(db);
      final service = CheckInSyncService(
        database: db,
        repository: _FakeDashboardRepo(),
        connectivityMonitor: _OnlineMonitor(),
      );

      // 1. Declined guest -> amber confirmation prompt, NOT checked in yet
      final declinedRes = await service.recordTicketScan(
        eventId: 99,
        qrToken: 'qr-declined',
      );
      expect(declinedRes.result, ScanValidationResult.declinedNeedsConfirm);
      expect(declinedRes.tableNumber, 'T-02');
      var declinedGuest = await db.getGuestByQrToken('qr-declined');
      expect(declinedGuest?.isCheckedIn, isFalse);

      // 2. Organizer confirms override -> checks in
      final overrideRes = await service.recordTicketScan(
        eventId: 99,
        qrToken: 'qr-declined',
        confirmDeclinedOverride: true,
      );
      expect(overrideRes.result, ScanValidationResult.valid);
      declinedGuest = await db.getGuestByQrToken('qr-declined');
      expect(declinedGuest?.isCheckedIn, isTrue);

      // 3. Repeat scan -> duplicate alert
      final dupRes = await service.recordTicketScan(
        eventId: 99,
        qrToken: 'qr-declined',
      );
      expect(dupRes.result, ScanValidationResult.alreadyCheckedIn);

      // 4. Pending guest -> direct entry allowed
      final pendingRes = await service.recordTicketScan(
        eventId: 99,
        qrToken: 'qr-2',
      );
      expect(pendingRes.result, ScanValidationResult.valid);

      service.dispose();
      await db.close();
    });
  });

  group('Phase 5 UI: Invitations Center, Readiness, Consent, Bulk Retry & Guest Timeline', () {
    testWidgets('SendInvitationsSheet gates on readiness & consent and supports Save for Later',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedPhase5Data(db);
      final dio = DioClient(dio: Dio());
      final adapter = _StubPhase5Adapter()..readyState = true;
      dio.dio.httpClientAdapter = adapter;
      final repo = InvitationsRepository(dio, database: db);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppDatabase>.value(value: db),
            Provider<InvitationsRepository>.value(value: repo),
            ChangeNotifierProvider<ConnectivityMonitor>(
              create: (_) => _OnlineMonitor(),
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
            home: const Scaffold(body: SendInvitationsSheet(eventId: 99)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Messaging Readiness'), findsOneWidget);
      expect(find.textContaining('Estimated time:'), findsOneWidget);

      // Before consent is checked, tapping Send Now does NOT call API
      await tester.ensureVisible(find.text('Send Now'));
      await tester.tap(find.text('Send Now'));
      await tester.pumpAndSettle();
      expect(adapter.campaignPosts, 0);

      // Save for Later works as draft without blocking
      await tester.ensureVisible(find.text('Save for Later'));
      await tester.tap(find.text('Save for Later'));
      await tester.pumpAndSettle();
      expect(adapter.campaignPosts, 1);
      expect(adapter.lastActionMode, 'draft');

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('EventInvitationsTab renders local counters, filters, 1-call bulk Retry Failed & Share Manually',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      late List<LocalEventGuest> guests;
      late InvitationStatusCounters counters;
      await tester.runAsync(() async {
        await _seedPhase5Data(db);
        guests = await db.getEventGuests(99);
        counters = await db.watchInvitationCounters(99).first;
      });

      final dio = DioClient(dio: Dio());
      final adapter = _StubPhase5Adapter();
      dio.dio.httpClientAdapter = adapter;
      final repo = InvitationsRepository(dio, database: db);
      final tempDir = Directory.systemTemp.createTempSync('p5_share_');
      addTearDown(() {
        try {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });

      String? sharedText;
      final shareService = ShareService(
        dioClient: dio,
        eventsRepository: _FakeEventsRepo(),
        invitationsRepository: repo,
        tempDirProvider: () async => tempDir,
        shareInvoker: (files, {text, subject}) async {
          sharedText = text;
          return const ShareResult('ok', ShareResultStatus.success);
        },
      );

      final event = EventSummaryModel(
        id: 99,
        title: 'Royal Wedding',
        date: DateTime.utc(2026, 12, 25, 20),
        accessMode: 'personal_invites',
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppDatabase>.value(value: db),
            Provider<InvitationsRepository>.value(value: repo),
            Provider<ShareService>.value(value: shareService),
            ChangeNotifierProvider<ConnectivityMonitor>(
              create: (_) => _OnlineMonitor(),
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
            home: Scaffold(
              body: EventInvitationsTab(
                event: event,
                guests: guests,
                counters: counters,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final verticalScroll = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ).first;

      // Bulk retry button sends ONE request with filter='failed'
      await tester.scrollUntilVisible(
        find.text('Retry Failed (1)'),
        200.0,
        scrollable: verticalScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry Failed (1)'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(adapter.bulkSendPosts, 1);
      expect(adapter.lastSendFilter, 'failed');

      // Bulk resend no-reply sends ONE request with filter='no_reply'
      await tester.scrollUntilVisible(
        find.text('Resend No Reply (3)'),
        200.0,
        scrollable: verticalScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resend No Reply (3)'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(adapter.bulkSendPosts, 2);
      expect(adapter.lastSendFilter, 'no_reply');

      // Filter by Failed shows Noura Salem & Share Manually
      await tester.scrollUntilVisible(
        find.text('Failed (1)'),
        120.0,
        scrollable: verticalScroll,
      );
      await tester.pumpAndSettle();
      final horizontalChipsScroll = find.ancestor(
        of: find.text('Queued (1)'),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Failed (1)'),
        150.0,
        scrollable: horizontalChipsScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Failed (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Noura Salem'), findsOneWidget);
      expect(find.text('Amina Hassan'), findsNothing);

      // Share Manually downloads guest card & invokes ShareService
      await tester.scrollUntilVisible(
        find.text('Share Manually'),
        200.0,
        scrollable: verticalScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share Manually'));
      await tester.pump();
      for (var i = 0; i < 25 && sharedText == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();
      expect(sharedText, contains('Salma'));

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('GuestDetailsSheet shows Read timestamp and WhatsApp RSVP source', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedPhase5Data(db);
      final localGuest = (await db.getEventGuests(99)).firstWhere((g) => g.id == 3);
      final guestModel = GuestItemModel.fromLocal(localGuest);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GuestDetailsSheet(
              guest: guestModel,
              provider: _FakeGuestsProvider(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Delivered at'), findsOneWidget);
      expect(find.text('Read at'), findsOneWidget);
      expect(find.textContaining('WhatsApp'), findsWidgets);
    });
  });
}
