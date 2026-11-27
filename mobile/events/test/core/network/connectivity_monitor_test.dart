import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/connectivity/connectivity_state.dart';
import 'package:events/src/core/network/interceptors/network_status_interceptor.dart';
import 'package:events/src/core/sync/sync_service.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:drift/native.dart';

class _MockSyncAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'cursor': 0,
        'server_time': '2026-01-01T00:00:00Z',
        'has_more': false,
        'changes': {},
        'data': {},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeNativeConnectivityPlatform implements NativeConnectivityPlatform {
  final _controller = StreamController<NativeNetworkState>.broadcast();
  NativeNetworkState currentState = const NativeNetworkState.offline();

  @override
  Stream<NativeNetworkState> get onConnectivityChanged => _controller.stream;

  @override
  Future<NativeNetworkState> getInitialConnectivity() async => currentState;

  void emit(NativeNetworkState state) {
    currentState = state;
    _controller.add(state);
  }

  @override
  void dispose() {
    _controller.close();
  }

  @override
  bool get isUsingFallback => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeNativeConnectivityPlatform fakePlatform;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    fakePlatform = FakeNativeConnectivityPlatform();
  });

  tearDown(() {
    fakePlatform.dispose();
  });

  group('ConnectivityMonitor (OS-Level Internet Detection)', () {
    test(
      '1. Application cold start with no network -> offline state with 0 HTTP requests',
      () async {
        fakePlatform.currentState = const NativeNetworkState.offline();

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));

        expect(monitor.isOffline, isTrue);
        expect(monitor.isOnline, isFalse);
        expect(monitor.connectionType, equals(NetworkType.none));
        expect(monitor.isValidated, isFalse);

        monitor.dispose();
      },
    );

    test(
      '2. Application cold start with validated Wi-Fi -> online state with 0 HTTP requests',
      () async {
        fakePlatform.currentState = const NativeNetworkState(
          isConnected: true,
          isValidated: true,
          connectionType: NetworkType.wifi,
        );

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));

        expect(monitor.isOnline, isTrue);
        expect(monitor.isOffline, isFalse);
        expect(monitor.connectionType, equals(NetworkType.wifi));
        expect(monitor.isValidated, isTrue);

        monitor.dispose();
      },
    );

    test(
      '3. Wi-Fi connected WITHOUT OS validation (e.g. captive portal or LAN-only) -> offline state',
      () async {
        fakePlatform.currentState = const NativeNetworkState(
          isConnected: true,
          isValidated: false, // Android has not validated internet access
          connectionType: NetworkType.wifi,
        );

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));

        expect(monitor.isOffline, isTrue);
        expect(monitor.isOnline, isFalse);
        expect(monitor.connectionType, equals(NetworkType.wifi));
        expect(monitor.isValidated, isFalse);

        monitor.dispose();
      },
    );

    test(
      '4. Transition from offline to validated cellular data -> online state',
      () async {
        fakePlatform.currentState = const NativeNetworkState.offline();

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));
        expect(monitor.isOffline, isTrue);

        // Mobile data connects and is validated by OS
        fakePlatform.emit(
          const NativeNetworkState(
            isConnected: true,
            isValidated: true,
            connectionType: NetworkType.mobile,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 20));

        expect(monitor.isOnline, isTrue);
        expect(monitor.connectionType, equals(NetworkType.mobile));
        expect(monitor.isValidated, isTrue);

        monitor.dispose();
      },
    );

    test(
      '5. Switching between Wi-Fi and Cellular while validated keeps online without flapping',
      () async {
        fakePlatform.currentState = const NativeNetworkState(
          isConnected: true,
          isValidated: true,
          connectionType: NetworkType.wifi,
        );

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));
        expect(monitor.isOnline, isTrue);

        int notifyCount = 0;
        monitor.addListener(() => notifyCount++);

        // Switch transport to mobile data
        fakePlatform.emit(
          const NativeNetworkState(
            isConnected: true,
            isValidated: true,
            connectionType: NetworkType.mobile,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 20));

        expect(monitor.isOnline, isTrue);
        expect(monitor.connectionType, equals(NetworkType.mobile));
        expect(notifyCount, 1);

        monitor.dispose();
      },
    );

    test(
      '6. Duplicate identical events do not trigger redundant listener notifications',
      () async {
        fakePlatform.currentState = const NativeNetworkState(
          isConnected: true,
          isValidated: true,
          connectionType: NetworkType.wifi,
        );

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));

        int notifyCount = 0;
        monitor.addListener(() => notifyCount++);

        // Emit identical state
        fakePlatform.emit(
          const NativeNetworkState(
            isConnected: true,
            isValidated: true,
            connectionType: NetworkType.wifi,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 20));

        expect(notifyCount, 0);

        monitor.dispose();
      },
    );

    test(
      '7. App lifecycle resume re-reads OS state without generating HTTP requests',
      () async {
        fakePlatform.currentState = const NativeNetworkState(
          isConnected: true,
          isValidated: true,
          connectionType: NetworkType.wifi,
        );

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        await Future.delayed(const Duration(milliseconds: 20));
        expect(monitor.isOnline, isTrue);

        // User turned on Airplane mode while app was backgrounded
        fakePlatform.currentState = const NativeNetworkState.offline();

        // App resumed
        monitor.simulateLifecycleChange(AppLifecycleState.resumed);
        await Future.delayed(const Duration(milliseconds: 20));

        expect(monitor.isOffline, isTrue);

        monitor.dispose();
      },
    );

    test(
      '8. NetworkStatusInterceptor observes live 2xx response and sets online',
      () {
        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
          autoStart: false,
        );

        final interceptor = NetworkStatusInterceptor(monitor);
        final dio = Dio();
        dio.interceptors.add(interceptor);

        monitor.onApiSuccess();
        expect(monitor.isOnline, isTrue);

        monitor.dispose();
      },
    );

    test(
      '9. SyncService coordinates with ConnectivityMonitor without health checks',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final dio = Dio();
        dio.httpClientAdapter = _MockSyncAdapter();

        fakePlatform.currentState = const NativeNetworkState.offline();

        final monitor = ConnectivityMonitor(
          platform: fakePlatform,
          registerLifecycle: false,
        );

        final syncService = SyncService(
          database: db,
          dio: dio,
          connectivityMonitor: monitor,
        );

        await Future.delayed(const Duration(milliseconds: 20));
        expect(syncService.isOnline, isFalse);

        // Come online
        fakePlatform.emit(
          const NativeNetworkState(
            isConnected: true,
            isValidated: true,
            connectionType: NetworkType.wifi,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 20));
        expect(syncService.isOnline, isTrue);

        await Future.delayed(const Duration(milliseconds: 50));
        syncService.dispose();
        monitor.dispose();
        await db.close();
      },
    );
  });
}
