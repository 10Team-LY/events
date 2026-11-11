import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../network/api_constants.dart';

enum SyncStateStatus {
  idle,
  bootstrapping,
  syncing,
  success,
  error,
}

class SyncService extends ChangeNotifier {
  final AppDatabase _db;
  final Dio _dio;
  final Connectivity _connectivity;

  SyncStateStatus _status = SyncStateStatus.idle;
  SyncStateStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _livePollTimer;

  static const int livePollSeconds = 45;

  SyncService({
    required AppDatabase database,
    required Dio dio,
    Connectivity? connectivity,
  })  : _db = database,
        _dio = dio,
        _connectivity = connectivity ?? Connectivity() {
    _initConnectivityListener();
  }

  void _initConnectivityListener() {
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final wasOnline = _isOnline;
      _isOnline = results.any((r) => r != ConnectivityResult.none);
      notifyListeners();

      if (!wasOnline && _isOnline) {
        // Trigger background sync when regaining connectivity
        syncDelta();
      }
    });
  }

  // ---------- BOOTSTRAP SYNC ----------

  /// Load initial state or re-bootstrap snapshot from server into local Drift database.
  Future<void> bootstrap({bool force = false}) async {
    final meta = await _db.getSyncMetadata();
    if (!force && meta != null && meta.cursor > BigInt.zero && meta.lastBootstrapAt != null) {
      // Already bootstrapped; perform delta sync instead
      await syncDelta();
      return;
    }

    _status = SyncStateStatus.bootstrapping;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _dio.get(ApiConstants.syncBootstrap);
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        final cursor = data['cursor'] as int?;
        final serverTime = data['server_time'] as String?;
        final directoryMode = data['directory_mode'] as String?;
        final directoryTotal = data['directory_total'] as int?;
        final payloadData = (data['data'] as Map<String, dynamic>?) ?? {};

        await _db.applySyncChanges(
          changes: payloadData,
          deleted: {},
          cursor: cursor,
          serverTime: serverTime,
          directoryMode: directoryMode,
          directoryTotal: directoryTotal,
        );

        _status = SyncStateStatus.success;
      } else {
        _status = SyncStateStatus.error;
        _errorMessage = 'Bootstrap failed with status: ${response.statusCode}';
      }
    } catch (e) {
      _status = SyncStateStatus.error;
      _errorMessage = e.toString();
    } finally {
      notifyListeners();
    }
  }

  // ---------- DELTA SYNC ----------

  /// Monotonic delta sync: pull mutations that occurred since local cursor.
  Future<void> syncDelta() async {
    if (_status == SyncStateStatus.bootstrapping || _status == SyncStateStatus.syncing) {
      return;
    }

    final meta = await _db.getSyncMetadata();
    if (meta == null || meta.cursor <= BigInt.zero) {
      await bootstrap(force: true);
      return;
    }

    _status = SyncStateStatus.syncing;
    _errorMessage = null;
    notifyListeners();

    try {
      bool hasMore = true;
      while (hasMore) {
        final currentCursor = (await _db.getSyncMetadata())?.cursor.toInt() ?? 0;
        final response = await _dio.get(
          ApiConstants.syncChanges(currentCursor, limit: 500),
        );

        if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
          final data = response.data as Map<String, dynamic>;
          final newCursor = data['cursor'] as int?;
          hasMore = data['has_more'] as bool? ?? false;
          final changes = (data['changes'] as Map<String, dynamic>?) ?? {};
          final deleted = (data['deleted'] as Map<String, dynamic>?) ?? {};

          await _db.applySyncChanges(
            changes: changes,
            deleted: deleted,
            cursor: newCursor,
          );
        } else if (response.statusCode == 410) {
          // Cursor expired (tombstones purged). Re-bootstrap snapshot cleanly.
          await bootstrap(force: true);
          return;
        } else {
          hasMore = false;
        }
      }

      _status = SyncStateStatus.success;
    } on DioException catch (e) {
      if (e.response?.statusCode == 410) {
        // Cursor expired -> clean re-bootstrap
        await bootstrap(force: true);
        return;
      }
      _status = SyncStateStatus.error;
      _errorMessage = e.message;
    } catch (e) {
      _status = SyncStateStatus.error;
      _errorMessage = e.toString();
    } finally {
      notifyListeners();
    }
  }

  // ---------- LIVE POLLING & RESET ----------

  /// Start background polling when viewing a live event (45-second intervals).
  void startLiveEventPolling() {
    _livePollTimer?.cancel();
    _livePollTimer = Timer.periodic(
      const Duration(seconds: livePollSeconds),
      (_) {
        if (_isOnline) {
          syncDelta();
        }
      },
    );
  }

  /// Stop live event polling.
  void stopLiveEventPolling() {
    _livePollTimer?.cancel();
    _livePollTimer = null;
  }

  /// Complete local reset on logout or tenant switch.
  Future<void> wipeAllAndReset() async {
    stopLiveEventPolling();
    await _db.wipeAllData();
    _status = SyncStateStatus.idle;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    stopLiveEventPolling();
    super.dispose();
  }
}

