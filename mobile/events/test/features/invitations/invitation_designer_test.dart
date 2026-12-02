import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/network/api_constants.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/sync/outbox_service.dart';
import 'package:events/src/core/utils/share_service.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/invitations/data/invitations_repository.dart';
import 'package:events/src/features/invitations/presentation/screens/invitation_designer_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

final Uint8List _kSamplePng = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _StubInvitationsRepository extends InvitationsRepository {
  int previewCardCalls = 0;
  int cancelledCalls = 0;
  bool throwRateLimitNext = false;
  final Map<String, dynamic> _catalogJson;

  _StubInvitationsRepository({required DioClient dioClient})
      : _catalogJson = {
          'schema': 1,
          'categories': [
            {'id': 'wedding', 'label_ar': 'زفاف', 'label_en': 'Wedding'},
          ],
          'templates': [
            {
              'id': 'wedding_royal_arch',
              'category': 'wedding',
              'name_ar': 'القوس الملكي',
              'name_en': 'Royal Arch',
              'thumb_url': '',
              'palettes': [
                {'id': 'gold', 'label_ar': 'ذهبي', 'label_en': 'Gold', 'swatch_hex': '#D4AF37'},
                {'id': 'emerald', 'label_ar': 'زمردي', 'label_en': 'Emerald', 'swatch_hex': '#046307'},
              ],
              'fields': [
                {
                  'key': 'groomName',
                  'label_ar': 'اسم العريس',
                  'label_en': 'Groom Name',
                  'required': true,
                  'max_length': 40,
                  'default': 'Ahmed',
                },
                {
                  'key': 'brideName',
                  'label_ar': 'اسم العروس',
                  'label_en': 'Bride Name',
                  'required': true,
                  'max_length': 40,
                  'default': 'Sara',
                },
              ],
            },
          ],
        },
        super(dioClient);

  @override
  Future<InvitationCatalog> fetchCatalog({bool forceRefresh = false}) async {
    return InvitationCatalog.fromJson(_catalogJson, etag: '"v1"');
  }

  @override
  Future<Uint8List> previewCard({
    required String templateId,
    String? paletteId,
    required Map<String, dynamic> fields,
    int? eventId,
    String? sampleGuestName,
    String messageLang = 'ar',
    CancelToken? cancelToken,
  }) async {
    previewCardCalls++;
    cancelToken?.whenCancel.then((_) {
      cancelledCalls++;
    });
    if (throwRateLimitNext) {
      throwRateLimitNext = false;
      throw const PreviewRateLimitedException(3);
    }
    await Future<void>.delayed(const Duration(milliseconds: 25));
    if (cancelToken?.isCancelled ?? false) {
      throw DioException(
        requestOptions: RequestOptions(path: ApiConstants.invitationsPreview),
        type: DioExceptionType.cancel,
      );
    }
    return _kSamplePng;
  }

  @override
  Future<MessagePreviewResult> previewMessage({
    int? eventId,
    String? templateId,
    Map<String, dynamic>? fields,
    String? messageText,
    String messageLang = 'ar',
    String? sampleGuestName,
    CancelToken? cancelToken,
  }) async {
    return MessageTemplateComposer.renderLocally(
      category: 'wedding',
      lang: messageLang,
      eventTitle: 'Wedding Celebration',
      date: DateTime.utc(2026, 12, 18, 19, 30),
      venueName: 'Al-Mahary Hall',
      venueAddress: 'Shatt Road',
      latitude: 32.8872,
      longitude: 13.1913,
      fields: fields ?? const {},
      customMessageText: messageText,
      guestName: sampleGuestName,
    );
  }
}

class _StubEventsRepository implements EventsRepository {
  Map<String, dynamic>? savedInvitationConfig;
  int markPassSentCount = 0;

  @override
  Future<void> updateEventInvitationConfig(
    int eventId,
    Map<String, dynamic> config,
  ) async {
    savedInvitationConfig = config;
  }

  @override
  Future<void> markPassSent(int passId, {OutboxService? outbox}) async {
    markPassSentCount++;
    if (outbox != null) {
      await outbox.enqueueMutation(
        endpoint: ApiConstants.eventPassMarkSent(passId),
        httpMethod: 'POST',
        payload: const {},
      );
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SpyOutboxService implements OutboxService {
  final List<String> enqueuedEndpoints = [];

  @override
  Future<String> enqueueMutation({
    required String endpoint,
    required String httpMethod,
    Map<String, dynamic>? payload,
    int expectedVersion = 1,
    String? idempotencyKey,
  }) async {
    enqueuedEndpoints.add('$httpMethod:$endpoint');
    return 'idem-1';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PngMockAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromBytes(_kSamplePng, 200, headers: {
      Headers.contentTypeHeader: ['image/png'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('MessageTemplateComposer & Backend Vector Parity', () {
    test('Matches all Phase 2 message_test_vectors.json fixtures', () {
      final fixtureFile = File(
        '../../backend/app/invitations/fixtures/message_test_vectors.json',
      );
      expect(fixtureFile.existsSync(), isTrue);
      final json = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final vectors = json['vectors'] as List<dynamic>;

      for (final raw in vectors) {
        final v = raw as Map<String, dynamic>;
        final ev = v['event'] as Map<String, dynamic>;
        final res = MessageTemplateComposer.renderLocally(
          category: v['category'] as String,
          lang: v['lang'] as String,
          eventTitle: ev['title'] as String,
          date: DateTime.parse(ev['date'] as String),
          venueName: ev['venue_name'] as String? ?? '',
          venueAddress: ev['venue_address'] as String? ?? '',
          city: ev['city'] as String? ?? '',
          latitude: (ev['latitude'] as num?)?.toDouble(),
          longitude: (ev['longitude'] as num?)?.toDouble(),
          fields: Map<String, dynamic>.from(v['fields'] as Map),
          customMessageText: v['message_text'] as String?,
          guestName: v['guest_name'] as String?,
        );

        for (final needle in (v['expected_contains'] as List<dynamic>)) {
          expect(res.text, contains(needle.toString()), reason: v['name'] as String);
        }
        for (final forbidden in (v['expected_not_contains'] as List<dynamic>? ?? [])) {
          expect(res.text, isNot(contains(forbidden.toString())));
        }
        expect(res.warningCodes, equals(v['expected_warnings']));
      }
    });

    test('Rejects unknown placeholders', () {
      expect(
        () => MessageTemplateComposer.validatePlaceholders('Hello {unknown_var}'),
        throwsFormatException,
      );
      expect(
        () => MessageTemplateComposer.validatePlaceholders('Hi {guest_name} at {venue_name}'),
        returnsNormally,
      );
    });
  });

  group('InvitationDesignerScreen Behavior & Save', () {
    testWidgets('Loads catalog, 600ms debounce, handles 429 cooldown & saves config',
        (tester) async {
      final dioClient = DioClient.withDio(Dio());
      final invRepo = _StubInvitationsRepository(dioClient: dioClient);
      final eventsRepo = _StubEventsRepository();
      Map<String, dynamic>? poppedConfig;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                final res = await Navigator.of(ctx).push<Map<String, dynamic>>(
                  MaterialPageRoute(
                    builder: (_) => InvitationDesignerScreen(
                      args: InvitationDesignerArgs(
                        eventId: 55,
                        eventTitle: 'Grand Wedding',
                        eventDate: DateTime.utc(2026, 12, 18, 19, 30),
                        venueName: 'Al-Mahary Hall',
                        initialConfig: const {
                          'template_id': 'wedding_royal_arch',
                          'palette_id': 'gold',
                        },
                      ),
                      repositoryOverride: invRepo,
                      eventsRepositoryOverride: eventsRepo,
                      previewDebounceDuration: const Duration(milliseconds: 50),
                      bypassConnectivityCheck: true,
                    ),
                  ),
                );
                poppedConfig = res;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(invRepo.previewCardCalls, greaterThanOrEqualTo(1));

      // Trigger 429 rate-limit banner
      invRepo.throwRateLimitNext = true;
      final targetField = find.byWidgetPredicate(
        (w) => w is EditableText,
        skipOffstage: false,
      ).first;
      await tester.ensureVisible(targetField);
      await tester.pumpAndSettle();
      await tester.enterText(targetField, 'Mahmoud');
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(find.textContaining('cooling down'), findsOneWidget);

      // Save design persists config to EventsRepository and pops result
      await tester.tap(find.text('Save Design'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      expect(eventsRepo.savedInvitationConfig, isNotNull);
      expect(eventsRepo.savedInvitationConfig?['template_id'], 'wedding_royal_arch');
      expect(eventsRepo.savedInvitationConfig?['fields']?['groomName'], 'Mahmoud');
      expect(poppedConfig?['template_id'], 'wedding_royal_arch');
    });
  });

  group('ShareService Caption & Outbox Mark-Sent Flow', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('share_svc_test_');
    });

    tearDown(() {
      try {
        if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
      } catch (_) {}
    });

    testWidgets('Shares cached pass PNG, shows post-share prompt, and marks pass sent',
        (tester) async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      final dioClient = DioClient.withDio(dio);
      dioClient.dio.httpClientAdapter = _PngMockAdapter();
      final invRepo = _StubInvitationsRepository(dioClient: dioClient);
      final eventsRepo = _StubEventsRepository();
      final spyOutbox = _SpyOutboxService();

      List<XFile>? sharedFiles;
      String? sharedText;
      final shareSvc = ShareService(
        dioClient: dioClient,
        eventsRepository: eventsRepo,
        invitationsRepository: invRepo,
        outboxService: spyOutbox,
        tempDirProvider: () async => tempRoot,
        shareInvoker: (files, {text, subject}) async {
          sharedFiles = files;
          sharedText = text;
          return const ShareResult('whatsapp', ShareResultStatus.success);
        },
      );

      bool? shareResult;
      String? shareErr;
      Future<bool>? pendingShare;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  pendingShare = shareSvc.sharePassCard(
                    ctx,
                    eventId: 55,
                    passId: 12,
                    eventTitle: 'Wedding Gala',
                    eventDate: DateTime.utc(2026, 12, 18, 19, 30),
                    venueName: 'Al-Mahary Hall',
                  ).then((v) {
                    shareResult = v;
                    return v;
                  }).catchError((e) {
                    shareErr = e.toString();
                    return false;
                  });
                },
                child: const Text('SharePass'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('SharePass'));
      await tester.pump();
      for (var i = 0; i < 20 && sharedFiles == null && shareErr == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();

      if (shareErr != null) debugPrint('SHARE_ERR: $shareErr');
      expect(shareErr, isNull);
      expect(sharedFiles, isNotNull);
      expect(sharedFiles!.single.path, contains('pass_55_12.png'));
      expect(sharedText, contains('Wedding Celebration'));

      // Post-share confirmation prompt
      expect(find.text('Did you send it?'), findsOneWidget);
      await tester.tap(find.text('Yes, Mark Sent'));
      await tester.runAsync(() => pendingShare!);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      expect(shareResult, isTrue);
      expect(eventsRepo.markPassSentCount, 1);
      expect(
        spyOutbox.enqueuedEndpoints,
        contains('POST:${ApiConstants.eventPassMarkSent(12)}'),
      );
    });
  });
}
