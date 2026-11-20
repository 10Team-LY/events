import 'package:flutter/foundation.dart';
import 'native_connectivity_platform.dart';

export 'native_connectivity_platform.dart' show NetworkType, NativeNetworkState, NativeConnectivityPlatform;

/// Minimal, accurate status of device OS internet availability.
enum ConnectivityStatus {
  /// Initial local check in progress.
  checking,

  /// Operating system confirms network path is available and validated for internet.
  online,

  /// Operating system reports no active network or unvalidated connectivity.
  offline,

  /// Network connection was just restored and application is preparing synchronization.
  reconnecting,
}

/// Immutable state representation for the OS-level connectivity monitoring subsystem.
@immutable
class ConnectivityState {
  final ConnectivityStatus status;
  final NetworkType networkType;
  final bool isValidated;
  final DateTime? lastChangedAt;
  final DateTime? lastOnlineAt;

  const ConnectivityState({
    required this.status,
    this.networkType = NetworkType.none,
    this.isValidated = false,
    this.lastChangedAt,
    this.lastOnlineAt,
  });

  /// Initial state on application cold boot.
  const ConnectivityState.initial()
      : status = ConnectivityStatus.checking,
        networkType = NetworkType.none,
        isValidated = false,
        lastChangedAt = null,
        lastOnlineAt = null;

  /// Convenience constructor for offline state.
  const ConnectivityState.offline({
    this.networkType = NetworkType.none,
    this.isValidated = false,
    this.lastOnlineAt,
    this.lastChangedAt,
  }) : status = ConnectivityStatus.offline;

  /// Convenience constructor for online state.
  const ConnectivityState.online({
    this.networkType = NetworkType.wifi,
    this.lastOnlineAt,
    this.lastChangedAt,
  })  : status = ConnectivityStatus.online,
        isValidated = true;

  bool get isOnline => status == ConnectivityStatus.online;
  bool get isOffline => status == ConnectivityStatus.offline;
  bool get isReconnecting => status == ConnectivityStatus.reconnecting;
  bool get isChecking => status == ConnectivityStatus.checking;
  bool get hasNetworkInterface => networkType != NetworkType.none;

  ConnectivityState copyWith({
    ConnectivityStatus? status,
    NetworkType? networkType,
    bool? isValidated,
    DateTime? lastChangedAt,
    DateTime? lastOnlineAt,
  }) {
    return ConnectivityState(
      status: status ?? this.status,
      networkType: networkType ?? this.networkType,
      isValidated: isValidated ?? this.isValidated,
      lastChangedAt: lastChangedAt ?? this.lastChangedAt,
      lastOnlineAt: lastOnlineAt ?? this.lastOnlineAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConnectivityState &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          networkType == other.networkType &&
          isValidated == other.isValidated &&
          lastOnlineAt == other.lastOnlineAt;

  @override
  int get hashCode => Object.hash(
        status,
        networkType,
        isValidated,
        lastOnlineAt,
      );

  @override
  String toString() =>
      'ConnectivityState(status: $status, type: $networkType, validated: $isValidated, lastOnline: $lastOnlineAt)';
}
