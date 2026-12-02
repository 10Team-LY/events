import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/features/home/data/repositories/dashboard_repository.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';
import 'package:events/src/features/home/presentation/views/qr_scanner_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _MockAdapter implements HttpClientAdapter {
  final Map<String, dynamic> Function(RequestOptions options) handler;
  _MockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final res = handler(options);
    return ResponseBody.fromString(
      jsonEncode(res['data']),
      res['statusCode'] as int? ?? 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Widget _wrapWithApp(
  Widget child, {
  required CheckInSyncService syncService,
  Locale locale = const Locale('en'),
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckInSyncService>.value(value: syncService),
    ],
    child: MaterialApp(
      locale: locale,
      theme: AppTheme.lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;
  late DashboardRepository repository;
  late CheckInSyncService syncService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'));
    dio.httpClientAdapter = _MockAdapter((_) => {'statusCode': 200, 'data': {}});
    repository = DashboardRepository(DioClient(dio: dio), db);
    syncService = CheckInSyncService(database: db, repository: repository);
  });

  tearDown(() async {
    syncService.dispose();
    await db.close();
  });

  group('Event Pass Core - Drift, Prefix Routing & Batch Sync', () {
    test('applySyncChanges stores event_passes, event_hosts, access_mode and wipeAllData clears them', () async {
      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 1,
              'title': 'Al-Noor Reception',
              'date': '2026-12-01T18:00:00Z',
              'status': 'live',
              'access_mode': 'event_pass',
              'version': 1,
            }
          ],
          'event_hosts': [
            {
              'id': 10,
              'event': 1,
              'name': 'Groom Father',
              'phone': '+218912345678',
              'notes': 'VIP family entrance',
              'version': 1,
            }
          ],
          'event_passes': [
            {
              'id': 100,
              'event': 1,
              'host': 10,
              'token': '11111111-2222-3333-4444-555555555555',
              'previous_token': '00000000-2222-3333-4444-555555555555',
              'label': 'Groom Side',
              'quota': 150,
              'entered_count': 42,
              'version': 1,
            }
          ],
          'checkin_logs': [
            {
              'id': 500,
              'guest': null,
              'guest_name': '',
              'pass': 100,
              'party_size': 4,
              'source': 'scan',
              'gate_name': 'Gate A',
              'timestamp': '2026-12-01T18:10:00Z',
            }
          ],
        },
        deleted: const {},
      );

      final event = await db.getEvent(1);
      expect(event?.accessMode, 'event_pass');

      final passesWithLive = await db.getPassesWithLiveCountsForEvent(1);
      expect(passesWithLive.length, 1);
      expect(passesWithLive.first.pass.enteredCount, 42);
      expect(passesWithLive.first.liveEnteredCount, 42);

      final hosts = await db.watchEventHostsForEvent(1).first;
      expect(hosts.length, 1);
      expect(hosts.first.phone, '+218912345678');

      final logs = await db.watchCheckInLogsForEvent(1).first;
      expect(logs.length, 1);
      expect(logs.first.guestId, isNull);
      expect(logs.first.passId, 100);
      expect(logs.first.partySize, 4);

      await db.wipeAllData();
      expect(await db.getPassesWithLiveCountsForEvent(1), isEmpty);
      expect(await db.watchEventHostsForEvent(1).first, isEmpty);
      expect(await db.watchPendingScansCount().first, 0);
    });

    test('GFP1 prefix routing distinguishes passes from legacy guest QR', () async {
      expect(
        CheckInSyncService.isPassQrPayload('GFP1:11111111-2222-3333-4444-555555555555'),
        isTrue,
      );
      expect(
        CheckInSyncService.isPassQrPayload('11111111-2222-3333-4444-555555555555'),
        isFalse,
      );
      expect(
        CheckInSyncService.extractPassToken(' GFP1:abc-123 '),
        'abc-123',
      );
    });

    test('offline pass entry updates live enteredCount, pending count, and syncs batch with envelope', () async {
      RequestOptions? capturedSyncReq;
      dio.httpClientAdapter = _MockAdapter((opts) {
        if (opts.path.contains('check-in/sync')) {
          capturedSyncReq = opts;
          final scans = (opts.data['scans'] as List).cast<Map<String, dynamic>>();
          return {
            'statusCode': 200,
            'data': {
              'results': scans
                  .map(
                    (s) => {
                      'idempotency_key': s['idempotency_key'],
                      'status': 'accepted',
                      'flags': <String>[],
                      'entered_count': 13,
                      'pass_id': 100,
                    },
                  )
                  .toList(),
              'changes': {
                'event_passes': [
                  {
                    'id': 100,
                    'event': 1,
                    'token': 'pass-uuid-1',
                    'label': 'Main Pass',
                    'quota': 50,
                    'entered_count': 13,
                    'version': 2,
                  }
                ],
                'checkin_logs': [
                  {
                    'id': 9001,
                    'guest': null,
                    'pass': 100,
                    'party_size': 3,
                    'source': 'scan',
                    'timestamp': DateTime.now().toIso8601String(),
                  }
                ],
              },
              'deleted': const <String, dynamic>{},
            },
          };
        }
        return {'statusCode': 200, 'data': {}};
      });

      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 1,
              'title': 'Conference',
              'date': DateTime.now().toIso8601String(),
              'ends_at': DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
              'status': 'live',
              'access_mode': 'event_pass',
              'version': 1,
            }
          ],
          'event_passes': [
            {
              'id': 100,
              'event': 1,
              'token': 'pass-uuid-1',
              'label': 'Main Pass',
              'quota': 50,
              'valid_from': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
              'valid_until': DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
              'entered_count': 10,
              'version': 1,
            }
          ],
        },
        deleted: const {},
      );

      // Simulate offline mode by toggling lookup/recording before sync
      final outcome = await syncService.recordPassEntry(
        eventId: 1,
        passToken: 'GFP1:pass-uuid-1',
        partySize: 3,
        source: 'scan',
      );
      while (syncService.isSyncing) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      if (capturedSyncReq == null) {
        await syncService.syncPendingScans();
      }

      expect(outcome.success, isTrue);
      expect(outcome.enteredCount, 13);
      expect(capturedSyncReq, isNotNull);
      final sentScans = (capturedSyncReq!.data['scans'] as List).cast<Map<String, dynamic>>();
      expect(sentScans.length, 1);
      expect(sentScans.first['type'], 'pass_entry');
      expect(sentScans.first['pass_token'], 'pass-uuid-1');
      expect(sentScans.first['party_size'], 3);

      // Reconciled server state: server enteredCount = 13, pending = 0
      final passesAfter = await db.getPassesWithLiveCountsForEvent(1);
      expect(passesAfter.first.pass.enteredCount, 13);
      expect(passesAfter.first.pendingCount, 0);
      expect(passesAfter.first.liveEnteredCount, 13);
      expect(await db.watchPendingScansCount().first, 0);
    });
  });

  group('Event Pass Scanner Widget Tests', () {
    testWidgets('QRScannerView routes GFP1 pass scan, shows quota alert when full, and supports Walk-ins multi-pass picker', (tester) async {
      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 2,
              'title': 'Royal Wedding',
              'date': DateTime.now().toIso8601String(),
              'ends_at': DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
              'status': 'live',
              'access_mode': 'event_pass',
              'version': 1,
            }
          ],
          'event_passes': [
            {
              'id': 201,
              'event': 2,
              'token': 'bride-pass-uuid',
              'label': 'Bride Family',
              'quota': 100,
              'valid_from': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
              'valid_until': DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
              'entered_count': 100,
              'version': 1,
            },
            {
              'id': 202,
              'event': 2,
              'token': 'groom-pass-uuid',
              'previous_token': 'groom-old-uuid',
              'label': 'Groom Family',
              'quota': 100,
              'valid_from': DateTime.now().add(const Duration(hours: 2)).toIso8601String(),
              'valid_until': DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
              'entered_count': 20,
              'version': 1,
            },
            {
              'id': 203,
              'event': 2,
              'token': 'revoked-pass-uuid',
              'label': 'Revoked Side',
              'quota': 50,
              'revoked_at': DateTime.now().toIso8601String(),
              'entered_count': 5,
              'version': 1,
            },
          ],
        },
        deleted: const {},
      );

      late Future<void> Function(String) triggerScan;

      await tester.pumpWidget(
        _wrapWithApp(
          QRScannerView(
            eventId: 2,
            scannerBuilder: (context, onRawBarcode) {
              triggerScan = onRawBarcode;
              return const SizedBox.expand();
            },
          ),
          syncService: syncService,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Scan Bride Pass (100/100 -> soft quota alert!)
      final scanFuture1 = triggerScan('GFP1:bride-pass-uuid');
      await tester.pumpAndSettle();

      expect(find.text('Royal Wedding'), findsOneWidget);
      expect(find.text('Bride Family'), findsOneWidget);
      expect(find.text('Alert: Quota Reached'), findsOneWidget);
      expect(find.text('Admit Despite Quota'), findsOneWidget);
      expect(find.text('5'), findsOneWidget); // quick party chip 5

      // Select chip 3 and confirm
      await tester.tap(find.text('3'));
      await tester.pump();
      await tester.tap(find.text('Admit Despite Quota'));
      await tester.pumpAndSettle();
      await scanFuture1;

      // Wait beyond 1.5s debounce for next test scan
      await tester.pump(const Duration(milliseconds: 1600));

      // 2. Scan revoked pass -> alert sheet
      final scanFuture2 = triggerScan('GFP1:revoked-pass-uuid');
      await tester.pumpAndSettle();
      expect(find.text('Pass Revoked'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await scanFuture2;

      await tester.pump(const Duration(milliseconds: 1600));

      // 3. Scan replaced previousToken -> alert sheet
      final scanFuture3 = triggerScan('GFP1:groom-old-uuid');
      await tester.pumpAndSettle();
      expect(find.text('Pass Replaced'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await scanFuture3;

      // 4. Tap Walk-ins button -> opens PassPickerSheet for 2 active passes -> pick Groom Family -> outside validity warning
      await tester.tap(find.text('Walk-ins'));
      await tester.pumpAndSettle();
      expect(find.text('Select Event Pass'), findsOneWidget);
      expect(find.text('Groom Family'), findsOneWidget);

      await tester.tap(find.text('Groom Family'));
      await tester.pumpAndSettle();
      expect(
        find.text('Warning: Current time is outside the pass validity window.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirm Entry'));
      await tester.pumpAndSettle();

      // Drain AppToast 3s timer & Drift stream close timers before teardown
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });
  });
}
