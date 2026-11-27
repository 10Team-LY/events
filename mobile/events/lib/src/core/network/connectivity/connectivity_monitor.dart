import 'dart:async';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'connectivity_state.dart';

/// Centralized, event-driven connectivity monitor that acts as the single source
/// of truth for operating system network availability and internet validation.
///
/// Principles:
/// - ZERO backend health-check requests, pings, or polling loops.
/// - Obtains connectivity information strictly from operating system network callbacks
///   (Android ConnectivityManager with NET_CAPABILITY_VALIDATED, iOS NWPathMonitor).
/// - Exposes a minimal, deduplicated observable state.
/// - Completely lifecycle-aware with zero background resource consumption.
class ConnectivityMonitor with WidgetsBindingObserver, ChangeNotifier {
  final NativeConnectivityPlatform _platform;

  ConnectivityState _state = ConnectivityState.initial();
  ConnectivityState get state => _state;

  bool get isOnline => _state.isOnline;
  bool get isOffline => _state.isOffline;
  bool get isReconnecting => _state.isReconnecting;
  bool get isChecking => _state.isChecking;
  NetworkType get connectionType => _state.networkType;
  bool get isValidated => _state.isValidated;
  DateTime? get lastOnlineAt => _state.lastOnlineAt;
  DateTime? get lastChangedAt => _state.lastChangedAt;

  StreamSubscription<NativeNetworkState>? _subscription;
  DateTime? _lastOnlineAt;
  bool _isDisposed = false;

  ConnectivityMonitor({
    NativeConnectivityPlatform? platform,
    bool autoStart = true,
    bool registerLifecycle = true,
  }) : _platform = platform ?? NativeConnectivityPlatform() {
    if (registerLifecycle) {
      WidgetsBinding.instance.addObserver(this);
    }
    if (autoStart) {
      init();
    }
  }

  /// Initialize native connectivity monitoring.
  void init() {
    _subscription = _platform.onConnectivityChanged.listen(
      _handleNativeNetworkEvent,
    );
    _checkInitialConnectivity();
  }

  Future<void> _checkInitialConnectivity() async {
    try {
      final initial = await _platform.getInitialConnectivity();
      _handleNativeNetworkEvent(initial);
    } catch (_) {
      _updateState(
        ConnectivityState.offline(
          networkType: NetworkType.none,
          isValidated: false,
          lastOnlineAt: _lastOnlineAt,
        ),
      );
    }
  }

  void _handleNativeNetworkEvent(NativeNetworkState event) {
    if (_isDisposed) return;

    if (!event.isConnected || !event.isValidated) {
      // OS reports no connection or unvalidated network (e.g. captive portal or LAN-only)
      if (_state.isOffline &&
          _state.networkType == event.connectionType &&
          _state.isValidated == event.isValidated) {
        return;
      }

      _updateState(
        ConnectivityState.offline(
          networkType: event.connectionType,
          isValidated: event.isValidated,
          lastOnlineAt: _lastOnlineAt,
        ),
      );
      return;
    }

    // OS confirms connection is validated for internet
    if (_state.isOnline &&
        _state.networkType == event.connectionType &&
        _state.isValidated == event.isValidated) {
      return;
    }

    final now = DateTime.now();
    _lastOnlineAt = now;

    // If we were offline, transition through reconnecting briefly to signal recovery
    if (_state.isOffline) {
      _updateState(
        ConnectivityState(
          status: ConnectivityStatus.reconnecting,
          networkType: event.connectionType,
          isValidated: true,
          lastOnlineAt: _lastOnlineAt,
        ),
      );

      // Settle into online state
      _updateState(
        ConnectivityState.online(
          networkType: event.connectionType,
          lastOnlineAt: _lastOnlineAt,
        ),
      );
    } else {
      _updateState(
        ConnectivityState.online(
          networkType: event.connectionType,
          lastOnlineAt: _lastOnlineAt,
        ),
      );
    }
  }

  /// Called by [NetworkStatusInterceptor] when an application API call returns 2xx.
  /// Confirms real-world backend reachability from existing business traffic.
  void onApiSuccess() {
    if (_isDisposed) return;
    if (!_state.isOnline) {
      _lastOnlineAt = DateTime.now();
      _updateState(
        ConnectivityState.online(
          networkType: _state.networkType != NetworkType.none
              ? _state.networkType
              : NetworkType.wifi,
          lastOnlineAt: _lastOnlineAt,
        ),
      );
    }
  }

  /// Called by [NetworkStatusInterceptor] when a real transport-level failure occurs.
  void onNetworkError(DioException error) {
    if (_isDisposed) return;
    // We observe the failure without triggering any health checks or polling loops.
  }

  void _updateState(ConnectivityState newState) {
    if (_state != newState) {
      _state = newState;
      notifyListeners();
    }
  }

  // ---------- APPLICATION LIFECYCLE ----------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // On resume, read the latest local OS network state without sending any backend requests
      _checkInitialConnectivity();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _platform.dispose();
    super.dispose();
  }

  @visibleForTesting
  void simulateLifecycleChange(AppLifecycleState state) =>
      didChangeAppLifecycleState(state);

  @visibleForTesting
  void emitNativeStateForTesting(NativeNetworkState state) =>
      _handleNativeNetworkEvent(state);
}
