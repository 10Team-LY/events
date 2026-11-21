import 'dart:async';
import 'package:flutter/foundation.dart';

import '../network/connectivity/connectivity_monitor.dart';
import '../providers/auth_provider.dart';
import '../sync/sync_service.dart';
import 'live_update_event.dart';

/// Abstract contract for LiveUpdateService (Dependency Inversion / SOLID)
abstract class ILiveUpdateService {
  void dispatch(LiveUpdateEvent event);
  Stream<LiveUpdateEvent> get scopeStream;
  LiveUpdateEvent? get lastDispatchedEvent;
  void attachSyncService(SyncService syncService);
  void attachAuthProvider(AuthProvider authProvider);
  void attachConnectivityMonitor(ConnectivityMonitor connectivityMonitor);
  void dispose();
}

/// Central service responsible for targeted real-time screen refreshes.
/// Coalesces push wake-up triggers, runs exactly one delta sync, and notifies
/// active mounted screens/providers over a broadcast stream.
class LiveUpdateService implements ILiveUpdateService {
  static LiveUpdateService? _instance;
  static LiveUpdateService get instance => _instance ??= LiveUpdateService._internal();

  SyncService? _syncService;
  AuthProvider? _authProvider;
  ConnectivityMonitor? _connectivityMonitor;

  final StreamController<LiveUpdateEvent> _scopeController =
      StreamController<LiveUpdateEvent>.broadcast();

  final Map<int, DateTime> _recentNotificationDedupeMap = {};
  static const Duration _dedupeWindow = Duration(minutes: 5);

  final Set<String> _pendingOfflineScopes = {};
  LiveUpdateEvent? _lastDispatchedEvent;

  LiveUpdateService._internal();

  @visibleForTesting
  factory LiveUpdateService.withDependencies({
    SyncService? syncService,
    AuthProvider? authProvider,
    ConnectivityMonitor? connectivityMonitor,
  }) {
    final s = LiveUpdateService._internal();
    if (syncService != null) s.attachSyncService(syncService);
    if (authProvider != null) s.attachAuthProvider(authProvider);
    if (connectivityMonitor != null) s.attachConnectivityMonitor(connectivityMonitor);
    return s;
  }

  @override
  Stream<LiveUpdateEvent> get scopeStream => _scopeController.stream;

  @override
  LiveUpdateEvent? get lastDispatchedEvent => _lastDispatchedEvent;

  @override
  void attachSyncService(SyncService syncService) {
    _syncService = syncService;
  }

  @override
  void attachAuthProvider(AuthProvider authProvider) {
    _authProvider = authProvider;
  }

  @override
  void attachConnectivityMonitor(ConnectivityMonitor connectivityMonitor) {
    _connectivityMonitor = connectivityMonitor;
    _connectivityMonitor?.addListener(_onConnectivityChanged);
  }

  void _onConnectivityChanged() {
    if (_connectivityMonitor?.isOnline == true && _pendingOfflineScopes.isNotEmpty) {
      debugPrint('[LIVE_UPDATE_DRAIN] Reconnected. Draining ${_pendingOfflineScopes.length} pending scopes.');
      final drainedScopes = Set<String>.from(_pendingOfflineScopes);
      _pendingOfflineScopes.clear();
      dispatch(
        LiveUpdateEvent(
          scopes: drainedScopes,
          type: 'reconnect_drain',
          source: 'reconnect',
        ),
      );
    }
  }

  @override
  void dispatch(LiveUpdateEvent event) {
    debugPrint('[LIVE_UPDATE_RECEIVED] Source: ${event.source}, Type: ${event.type}, Scopes: [${event.scopes.join(', ')}]');

    // 1. Session & Multi-Tenant Guard
    if (_authProvider != null && !_authProvider!.isAuthenticated) {
      debugPrint('[LIVE_UPDATE_IGNORED] User unauthenticated. Discarding update.');
      return;
    }

    if (event.tenantSlug != null &&
        _authProvider?.tenantSlug != null &&
        event.tenantSlug != _authProvider!.tenantSlug) {
      debugPrint('[LIVE_UPDATE_TENANT_MISMATCH] Event tenant (${event.tenantSlug}) != active session (${_authProvider?.tenantSlug}). Ignored.');
      return;
    }

    // 2. Sliding window deduplication by notification ID
    if (event.notificationId != null) {
      _pruneDedupeCache();
      final lastSeen = _recentNotificationDedupeMap[event.notificationId];
      if (lastSeen != null && DateTime.now().difference(lastSeen) < _dedupeWindow) {
        debugPrint('[LIVE_UPDATE_DEDUPED] Notification #${event.notificationId} arrived within dedupe window. Skipping redundant sync.');
        return;
      }
      _recentNotificationDedupeMap[event.notificationId!] = DateTime.now();
    }

    _lastDispatchedEvent = event;

    // 3. Offline Guard: Buffer scopes if currently disconnected
    final isOnline = _connectivityMonitor?.isOnline ?? true;
    if (!isOnline) {
      _pendingOfflineScopes.addAll(event.scopes);
      debugPrint('[LIVE_UPDATE_OFFLINE] Device offline. Buffered scopes for reconnect: [${_pendingOfflineScopes.join(', ')}]');
      return;
    }

    // 4. Trigger single-flight Delta Sync to pull updated records into Drift SQLite
    // Note: SyncService already coalesces concurrent calls and handles in-flight locks
    unawaited(_executeSyncAndEmit(event));
  }

  Future<void> _executeSyncAndEmit(LiveUpdateEvent event) async {
    try {
      debugPrint('[LIVE_UPDATE_SYNC] Triggering coalesced delta sync for scopes: [${event.scopes.join(', ')}]');
      if (_syncService != null) {
        await _syncService!.syncDelta(
          source: 'live_update_${event.type}',
          force: true,
        );
      }
      debugPrint('[LIVE_UPDATE_EMITTED] Delta sync complete. Broadcasting scopes to active screens.');
    } catch (e) {
      debugPrint('[LIVE_UPDATE_SYNC_WARN] Delta sync failed or partial: $e');
    } finally {
      // Always broadcast scopes to listeners so open screens can refresh local queries or animate highlights
      if (!_scopeController.isClosed) {
        _scopeController.add(event);
      }
    }
  }

  void _pruneDedupeCache() {
    final now = DateTime.now();
    _recentNotificationDedupeMap.removeWhere((_, time) => now.difference(time) > _dedupeWindow);
  }

  @override
  void dispose() {
    _connectivityMonitor?.removeListener(_onConnectivityChanged);
    _scopeController.close();
  }
}
