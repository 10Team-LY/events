import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum NetworkType { wifi, mobile, ethernet, none, other }

@immutable
class NativeNetworkState {
  final bool isConnected;
  final bool isValidated;
  final NetworkType connectionType;

  const NativeNetworkState({
    required this.isConnected,
    required this.isValidated,
    required this.connectionType,
  });

  const NativeNetworkState.offline()
      : isConnected = false,
        isValidated = false,
        connectionType = NetworkType.none;

  factory NativeNetworkState.fromMap(Map<dynamic, dynamic> map) {
    final isConnected = map['isConnected'] as bool? ?? false;
    final isValidated = map['isValidated'] as bool? ?? false;
    final typeStr = map['connectionType'] as String? ?? 'none';

    final connectionType = switch (typeStr) {
      'wifi' => NetworkType.wifi,
      'mobile' => NetworkType.mobile,
      'ethernet' => NetworkType.ethernet,
      'other' => NetworkType.other,
      _ => NetworkType.none,
    };

    return NativeNetworkState(
      isConnected: isConnected,
      isValidated: isValidated,
      connectionType: connectionType,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NativeNetworkState &&
          runtimeType == other.runtimeType &&
          isConnected == other.isConnected &&
          isValidated == other.isValidated &&
          connectionType == other.connectionType;

  @override
  int get hashCode => Object.hash(isConnected, isValidated, connectionType);

  @override
  String toString() =>
      'NativeNetworkState(connected: $isConnected, validated: $isValidated, type: $connectionType)';
}

/// Native platform bridge communicating with Android ConnectivityManager and iOS NWPathMonitor.
/// Gracefully falls back to connectivity_plus during unit/widget test execution.
class NativeConnectivityPlatform {
  static const MethodChannel _methodChannel =
      MethodChannel('com.tenteam.events/connectivity_method');
  static const EventChannel _eventChannel =
      EventChannel('com.tenteam.events/connectivity');

  final Connectivity _fallbackConnectivity;
  StreamController<NativeNetworkState>? _streamController;
  StreamSubscription? _nativeEventSub;
  StreamSubscription? _fallbackSub;
  bool _usingFallback = false;

  @visibleForTesting
  bool get isUsingFallback => _usingFallback;

  NativeConnectivityPlatform({Connectivity? fallbackConnectivity})
      : _fallbackConnectivity = fallbackConnectivity ?? Connectivity();

  Stream<NativeNetworkState> get onConnectivityChanged {
    if (_streamController != null) {
      return _streamController!.stream;
    }

    _streamController = StreamController<NativeNetworkState>.broadcast(
      onListen: _startListening,
      onCancel: _stopListening,
    );

    return _streamController!.stream;
  }

  Future<NativeNetworkState> getInitialConnectivity() async {
    try {
      final res = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>('getInitialConnectivity');
      if (res != null) {
        return NativeNetworkState.fromMap(res);
      }
    } on MissingPluginException {
      _usingFallback = true;
    } on PlatformException {
      _usingFallback = true;
    } catch (_) {
      _usingFallback = true;
    }

    // Fallback path (e.g. tests or desktop)
    return _getFallbackState();
  }

  void _startListening() {
    try {
      _nativeEventSub = _eventChannel.receiveBroadcastStream().listen(
        (data) {
          if (data is Map<dynamic, dynamic>) {
            _streamController?.add(NativeNetworkState.fromMap(data));
          }
        },
        onError: (err) {
          _switchToFallback();
        },
      );
    } catch (_) {
      _switchToFallback();
    }
  }

  void _switchToFallback() {
    _nativeEventSub?.cancel();
    _nativeEventSub = null;
    _usingFallback = true;

    _fallbackSub?.cancel();
    _fallbackSub = _fallbackConnectivity.onConnectivityChanged.listen((results) {
      final hasInterface = results.any((r) => r != ConnectivityResult.none);
      final type = switch (results.firstOrNull) {
        ConnectivityResult.wifi => NetworkType.wifi,
        ConnectivityResult.mobile => NetworkType.mobile,
        ConnectivityResult.ethernet => NetworkType.ethernet,
        _ => hasInterface ? NetworkType.other : NetworkType.none,
      };

      _streamController?.add(NativeNetworkState(
        isConnected: hasInterface,
        isValidated: hasInterface,
        connectionType: type,
      ));
    });
  }

  Future<NativeNetworkState> _getFallbackState() async {
    try {
      final results = await _fallbackConnectivity.checkConnectivity();
      final hasInterface = results.any((r) => r != ConnectivityResult.none);
      final type = switch (results.firstOrNull) {
        ConnectivityResult.wifi => NetworkType.wifi,
        ConnectivityResult.mobile => NetworkType.mobile,
        ConnectivityResult.ethernet => NetworkType.ethernet,
        _ => hasInterface ? NetworkType.other : NetworkType.none,
      };

      return NativeNetworkState(
        isConnected: hasInterface,
        isValidated: hasInterface,
        connectionType: type,
      );
    } catch (_) {
      return const NativeNetworkState.offline();
    }
  }

  void _stopListening() {
    _nativeEventSub?.cancel();
    _nativeEventSub = null;
    _fallbackSub?.cancel();
    _fallbackSub = null;
  }

  void dispose() {
    _stopListening();
    _streamController?.close();
    _streamController = null;
  }
}
