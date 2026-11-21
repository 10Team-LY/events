import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/live_update/live_update_event.dart';
import 'package:events/src/core/live_update/live_update_service.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/sync/sync_service.dart';

class MockSyncService implements SyncService {
  int syncDeltaCallCount = 0;
  final List<String> callSources = [];

  @override
  Future<void> syncDelta({String? source, bool force = false}) async {
    syncDeltaCallCount++;
    if (source != null) callSources.add(source);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAuthProvider implements AuthProvider {
  bool authenticated = true;
  String currentTenantSlug = 'tenant_123';

  @override
  bool get isAuthenticated => authenticated;

  @override
  String? get tenantSlug => currentTenantSlug;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockConnectivityMonitor implements ConnectivityMonitor {
  bool online = true;
  final List<VoidCallback> _listeners = [];

  @override
  bool get isOnline => online;

  @override
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void triggerReconnect() {
    online = true;
    for (final l in _listeners) {
      l();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('LiveUpdateService Tests', () {
    late MockSyncService mockSync;
    late MockAuthProvider mockAuth;
    late MockConnectivityMonitor mockConn;
    late LiveUpdateService service;

    setUp(() {
      mockSync = MockSyncService();
      mockAuth = MockAuthProvider();
      mockConn = MockConnectivityMonitor();
      service = LiveUpdateService.withDependencies(
        syncService: mockSync,
        authProvider: mockAuth,
        connectivityMonitor: mockConn,
      );
    });

    tearDown(() {
      service.dispose();
    });

    test('Dispatches event, triggers delta sync, and emits on scopeStream', () async {
      final emittedEvents = <LiveUpdateEvent>[];
      final sub = service.scopeStream.listen(emittedEvents.add);

      final event = LiveUpdateEvent(
        scopes: {'notifications', 'events', 'event:42'},
        notificationId: 101,
        type: 'event_updated',
        eventId: 42,
        source: 'push_foreground',
        tenantSlug: 'tenant_123',
      );

      service.dispatch(event);

      // Allow microtask/async execution
      await Future.delayed(const Duration(milliseconds: 50));

      expect(mockSync.syncDeltaCallCount, 1);
      expect(mockSync.callSources, contains('live_update_event_updated'));
      expect(emittedEvents.length, 1);
      expect(emittedEvents.first.hasScope('event:42'), isTrue);
      expect(emittedEvents.first.hasScope('events'), isTrue);
      expect(service.lastDispatchedEvent, equals(event));

      await sub.cancel();
    });

    test('Dedupes duplicate bursts with same notificationId within window', () async {
      final event1 = LiveUpdateEvent(
        scopes: {'events'},
        notificationId: 202,
        type: 'event_updated',
        source: 'push_foreground',
        tenantSlug: 'tenant_123',
      );
      final event2 = LiveUpdateEvent(
        scopes: {'events'},
        notificationId: 202,
        type: 'event_updated',
        source: 'push_background',
        tenantSlug: 'tenant_123',
      );

      service.dispatch(event1);
      service.dispatch(event2); // Duplicate

      await Future.delayed(const Duration(milliseconds: 50));

      expect(mockSync.syncDeltaCallCount, 1); // Strictly single delta sync
    });

    test('Buffers offline scopes and drains on network reconnect', () async {
      mockConn.online = false; // Simulate offline state

      final event1 = LiveUpdateEvent(
        scopes: {'events', 'event:10'},
        type: 'event_updated',
        source: 'push_background',
        tenantSlug: 'tenant_123',
      );

      service.dispatch(event1);
      await Future.delayed(const Duration(milliseconds: 20));

      expect(mockSync.syncDeltaCallCount, 0); // No network sync while offline

      // Simulate network reconnection
      mockConn.triggerReconnect();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(mockSync.syncDeltaCallCount, 1);
      expect(mockSync.callSources, contains('live_update_reconnect_drain'));
    });

    test('Ignores events targeting a different tenant slug', () async {
      final event = LiveUpdateEvent(
        scopes: {'events'},
        notificationId: 303,
        type: 'staff_assigned',
        source: 'push_foreground',
        tenantSlug: 'other_tenant_999', // Mismatch!
      );

      service.dispatch(event);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(mockSync.syncDeltaCallCount, 0);
      expect(service.lastDispatchedEvent, isNull);
    });

    test('Ignores events when user is unauthenticated', () async {
      mockAuth.authenticated = false;

      final event = LiveUpdateEvent(
        scopes: {'notifications'},
        notificationId: 404,
        type: 'system_alert',
        source: 'push_foreground',
        tenantSlug: 'tenant_123',
      );

      service.dispatch(event);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(mockSync.syncDeltaCallCount, 0);
    });
  });
}
