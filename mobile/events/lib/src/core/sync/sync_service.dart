import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../network/api_constants.dart';
import '../network/connectivity/connectivity_monitor.dart';
import '../utils/secure_storage_service.dart';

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
  final SecureStorageService? _secureStorage;
  final ConnectivityMonitor? _connectivityMonitor;
  final Connectivity? _legacyConnectivity;

  SyncStateStatus _status = SyncStateStatus.idle;
  SyncStateStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isBootstrapIncomplete = false;
  bool get isBootstrapIncomplete => _isBootstrapIncomplete;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  StreamSubscription<List<ConnectivityResult>>? _legacyConnectivitySub;
  Timer? _livePollTimer;

  static const int livePollSeconds = 45;

  Future<void>? _activeSyncFlight;
  bool _pendingFollowUpSync = false;
  DateTime? _lastSyncCompletedAt;
  static const Duration _coalesceWindow = Duration(milliseconds: 300);

  /// Whether a delta sync is currently in flight.
  bool get isSyncing => _activeSyncFlight != null;

  SyncService({
    required AppDatabase database,
    required Dio dio,
    SecureStorageService? secureStorage,
    ConnectivityMonitor? connectivityMonitor,
    @Deprecated('Use connectivityMonitor instead') Connectivity? connectivity,
  })  : _db = database,
        _dio = dio,
        _secureStorage = secureStorage ?? SecureStorageService(),
        _connectivityMonitor = connectivityMonitor,
        _legacyConnectivity = connectivity {
    _initConnectivityListener();
  }

  void _initConnectivityListener() {
    final monitor = _connectivityMonitor;
    if (monitor != null) {
      _isOnline = monitor.isOnline;
      monitor.addListener(_onConnectivityMonitorChanged);
    } else {
      final legacy = _legacyConnectivity;
      if (legacy != null) {
        _legacyConnectivitySub = legacy.onConnectivityChanged.listen((results) {
          final wasOnline = _isOnline;
          _isOnline = results.any((r) => r != ConnectivityResult.none);
          notifyListeners();

          if (!wasOnline && _isOnline) {
            syncDelta();
          }
        });
      }
    }
  }

  void _onConnectivityMonitorChanged() {
    final monitor = _connectivityMonitor;
    if (monitor == null) return;
    final wasOnline = _isOnline;
    final isNowOnline = monitor.isOnline;
    _isOnline = isNowOnline;
    notifyListeners();

    if (!wasOnline && isNowOnline) {
      // Trigger background sync only on genuine offline -> online transition
      syncDelta();
    }
  }

  Future<void> checkBootstrapStatus() async {
    final complete = await _db.isBootstrapComplete();
    _isBootstrapIncomplete = !complete;
    notifyListeners();
  }

  // ---------- BOOTSTRAP SYNC ----------

  /// Load initial state or re-bootstrap snapshot from server into local Drift database.
  /// Enforces complete tenant isolation: wipes database if cached data belongs to another tenant.
  Future<void> bootstrap({bool force = false, String? tenantSlug}) async {
    final currentTenantSlug = tenantSlug ?? await _secureStorage?.readTenantSlug();
    final cachedTenantSlug = await _db.getActiveTenantSlug();

    // Cross-tenant mismatch detection: Purge database cleanly before proceeding
    final isTenantMismatch = currentTenantSlug != null &&
        cachedTenantSlug != null &&
        cachedTenantSlug.isNotEmpty &&
        cachedTenantSlug != currentTenantSlug;

    if (isTenantMismatch) {
      await _db.wipeAllData();
      if (currentTenantSlug.isNotEmpty) {
        await _db.setActiveTenantSlug(currentTenantSlug);
      }
    }

    final meta = await _db.getSyncMetadata();
    if (!force &&
        !isTenantMismatch &&
        meta != null &&
        meta.lastBootstrapAt != null &&
        meta.cursor >= BigInt.zero &&
        (currentTenantSlug == null || cachedTenantSlug == null || cachedTenantSlug == currentTenantSlug)) {
      _isBootstrapIncomplete = false;
      // Already bootstrapped for current tenant; perform delta sync instead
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

        final unseenNotifs = data['notif_unseen_count'] as int?;
        if (unseenNotifs != null) {
          await _db.setUnseenNotificationCount(unseenNotifs);
        }

        final confirmedSlug = (data['tenant_slug'] as String?) ?? currentTenantSlug;
        if (confirmedSlug != null && confirmedSlug.isNotEmpty) {
          await _db.setActiveTenantSlug(confirmedSlug);
        }

        _status = SyncStateStatus.success;
        _isBootstrapIncomplete = false;
      } else {
        _status = SyncStateStatus.error;
        _errorMessage = 'Bootstrap failed with status: ${response.statusCode}';
        _isBootstrapIncomplete = true;
      }
    } catch (e) {
      _status = SyncStateStatus.error;
      _errorMessage = e.toString();
      _isBootstrapIncomplete = true;
    } finally {
      notifyListeners();
    }
  }

  // ---------- DELTA SYNC ----------

  /// Monotonic delta sync: pull mutations that occurred since local cursor.
  ///
  /// Guarantees:
  /// - Single-Flight execution: concurrent callers coalesce into the active flight.
  /// - Mutex locking: identical sync queries with the same cursor are never sent simultaneously.
  /// - Coalescing window: rapid successive calls within 300ms are collapsed into one execution.
  /// - Structured logging: [SYNC_TRIGGERED], [SYNC_COALESCED], [SYNC_STARTED], [SYNC_COMPLETED], [SYNC_SKIPPED].
  Future<void> syncDelta({String source = 'unknown', bool force = false}) async {
    if (_status == SyncStateStatus.bootstrapping) {
      debugPrint('[SYNC_SKIPPED] reason=bootstrapping_in_progress source=$source');
      return;
    }

    // Single-Flight: Coalesce into active flight if one is running
    if (_activeSyncFlight != null) {
      debugPrint('[SYNC_COALESCED] source=$source joined active in-flight sync');
      if (force) {
        _pendingFollowUpSync = true;
      }
      await _activeSyncFlight;
      return;
    }

    // Coalescing window: Collapse rapid successive calls within 300ms
    if (!force && _lastSyncCompletedAt != null) {
      final elapsed = DateTime.now().difference(_lastSyncCompletedAt!);
      if (elapsed < _coalesceWindow) {
        debugPrint(
          '[SYNC_SKIPPED] reason=coalesced_recent_sync elapsed=${elapsed.inMilliseconds}ms source=$source',
        );
        return;
      }
    }

    debugPrint('[SYNC_TRIGGERED] source=$source');

    // Acquire single-flight mutex lock synchronously BEFORE any async operation
    final completer = Completer<void>();
    _activeSyncFlight = completer.future;

    try {
      bool shouldRun = true;
      while (shouldRun) {
        _pendingFollowUpSync = false;
        await _executeDeltaSync(source: source);

        if (_pendingFollowUpSync) {
          debugPrint('[SYNC_FOLLOW_UP] Running pending follow-up sync');
          shouldRun = true;
        } else {
          shouldRun = false;
        }
      }
      _lastSyncCompletedAt = DateTime.now();
      completer.complete();
    } catch (e, stack) {
      completer.completeError(e, stack);
      rethrow;
    } finally {
      _activeSyncFlight = null;
      _pendingFollowUpSync = false;
    }
  }

  Future<void> _executeDeltaSync({required String source}) async {
    final meta = await _db.getSyncMetadata();
    if (meta == null || meta.lastBootstrapAt == null) {
      debugPrint('[SYNC_DELEGATED] No bootstrap metadata, delegating to bootstrap');
      await bootstrap(force: true);
      return;
    }

    _status = SyncStateStatus.syncing;
    _errorMessage = null;
    notifyListeners();

    final stopwatch = Stopwatch()..start();
    int changeCount = 0;
    final initialCursor = meta.cursor.toInt();
    int latestCursor = initialCursor;

    debugPrint('[SYNC_STARTED] cursor=$initialCursor source=$source');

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

          for (final list in changes.values) {
            if (list is List) changeCount += list.length;
          }
          for (final list in deleted.values) {
            if (list is List) changeCount += list.length;
          }

          if (newCursor != null) {
            latestCursor = newCursor;
          }

          await _db.applySyncChanges(
            changes: changes,
            deleted: deleted,
            cursor: newCursor,
          );

          final unseenNotifs = data['notif_unseen_count'] as int?;
          if (unseenNotifs != null) {
            await _db.setUnseenNotificationCount(unseenNotifs);
          }
        } else if (response.statusCode == 410) {
          debugPrint('[SYNC_EXPIRED] Cursor 410 expired, re-bootstrapping');
          await bootstrap(force: true);
          return;
        } else {
          hasMore = false;
        }
      }

      _status = SyncStateStatus.success;
      stopwatch.stop();
      debugPrint(
        '[SYNC_COMPLETED] new_cursor=$latestCursor changes=$changeCount duration=${stopwatch.elapsedMilliseconds}ms source=$source',
      );
    } on DioException catch (e) {
      stopwatch.stop();
      if (e.response?.statusCode == 410) {
        debugPrint('[SYNC_EXPIRED] Cursor 410 expired on DioException, re-bootstrapping');
        await bootstrap(force: true);
        return;
      }
      _status = SyncStateStatus.error;
      _errorMessage = e.message;
      debugPrint(
        '[SYNC_ERROR] error=${e.message} duration=${stopwatch.elapsedMilliseconds}ms source=$source',
      );
    } catch (e) {
      stopwatch.stop();
      _status = SyncStateStatus.error;
      _errorMessage = e.toString();
      debugPrint(
        '[SYNC_ERROR] error=$e duration=${stopwatch.elapsedMilliseconds}ms source=$source',
      );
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
    _activeSyncFlight = null;
    _pendingFollowUpSync = false;
    _lastSyncCompletedAt = null;
    await _db.wipeAllData();
    _status = SyncStateStatus.idle;
    _errorMessage = null;
    _isBootstrapIncomplete = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivityMonitor?.removeListener(_onConnectivityMonitorChanged);
    _legacyConnectivitySub?.cancel();
    stopLiveEventPolling();
    super.dispose();
  }
}

