import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import '../network/connectivity/connectivity_monitor.dart';
import '../utils/idempotency_utils.dart';

enum OutboxMutationStatus {
  pending,
  inFlight,
  synced,
  failed,
  conflict,
}

class OutboxService extends ChangeNotifier {
  final AppDatabase _db;
  final Dio _dio;
  final ConnectivityMonitor? _connectivityMonitor;

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  Timer? _retryTimer;

  OutboxService({
    required AppDatabase database,
    required Dio dio,
    ConnectivityMonitor? connectivityMonitor,
  })  : _db = database,
        _dio = dio,
        _connectivityMonitor = connectivityMonitor {
    _initConnectivity();
  }

  void _initConnectivity() {
    final monitor = _connectivityMonitor;
    if (monitor != null) {
      _isOnline = monitor.isOnline;
      monitor.addListener(_onConnectivityChanged);
    }
  }

  void _onConnectivityChanged() {
    final monitor = _connectivityMonitor;
    if (monitor == null) return;
    final wasOnline = _isOnline;
    final isNowOnline = monitor.isOnline;
    _isOnline = isNowOnline;
    notifyListeners();

    if (!wasOnline && isNowOnline) {
      debugPrint('[OUTBOX_SYNC] Online transition detected, flushing pending mutations');
      dispatchPending();
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _connectivityMonitor?.removeListener(_onConnectivityChanged);
    super.dispose();
  }

  /// Enqueue an explicit mutation into the persistent outbox and trigger immediate processing.
  Future<String> enqueueMutation({
    required String endpoint,
    required String httpMethod,
    Map<String, dynamic>? payload,
    int expectedVersion = 1,
    String? idempotencyKey,
  }) async {
    final key = idempotencyKey ?? generateIdempotencyKey();
    final jsonStr = payload != null ? jsonEncode(payload) : '{}';

    await _db.enqueueOutboxMutation(
      idempotencyKey: key,
      endpoint: endpoint,
      httpMethod: httpMethod,
      payloadJson: jsonStr,
      expectedVersion: expectedVersion,
    );

    debugPrint('[OUTBOX_ENQUEUED] endpoint=$endpoint method=$httpMethod key=$key');

    // Trigger dispatch asynchronously without blocking caller
    unawaited(dispatchPending());

    return key;
  }

  /// Process all pending mutations sequentially in FIFO order.
  Future<void> dispatchPending() async {
    if (_isProcessing) {
      debugPrint('[OUTBOX_SKIPPED] Already processing outbox mutations');
      return;
    }

    if (!_isOnline) {
      debugPrint('[OUTBOX_SKIPPED] Device is currently offline');
      return;
    }

    _isProcessing = true;
    notifyListeners();

    try {
      final mutations = await _db.getPendingOutboxMutations();
      if (mutations.isEmpty) {
        return;
      }

      debugPrint('[OUTBOX_DISPATCH_STARTED] Found ${mutations.length} pending mutations');

      for (final mutation in mutations) {
        if (!_isOnline) {
          debugPrint('[OUTBOX_PAUSED] Connectivity lost during dispatch');
          break;
        }

        final success = await _processSingleMutation(mutation);
        if (!success) {
          // If transient error, schedule exponential backoff and break to preserve operation ordering
          _scheduleRetry(mutation.attempts + 1);
          break;
        }
      }
    } catch (e, stack) {
      debugPrint('[OUTBOX_ERROR] Unexpected dispatch error: $e\n$stack');
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<bool> _processSingleMutation(LocalOutboxMutation mutation) async {
    await _db.updateOutboxMutationStatus(mutation.id, status: 'in_flight');

    try {
      dynamic payload;
      if (mutation.payloadJson.isNotEmpty && mutation.payloadJson != '{}') {
        try {
          payload = jsonDecode(mutation.payloadJson);
        } catch (_) {
          payload = mutation.payloadJson;
        }
      }

      final options = Options(
        method: mutation.httpMethod,
        headers: {
          'Idempotency-Key': mutation.idempotencyKey,
          'Content-Type': 'application/json',
        },
      );

      debugPrint(
        '[OUTBOX_HTTP_SEND] [NETWORK] Method: ${mutation.httpMethod}, Endpoint: ${mutation.endpoint}, IdempotencyKey: ${mutation.idempotencyKey}',
      );

      final response = await _dio.request(
        mutation.endpoint,
        data: payload,
        options: options,
      );

      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        debugPrint('[OUTBOX_ACK] id=${mutation.id} key=${mutation.idempotencyKey} status=${response.statusCode}');

        // Reconcile response into local database if changes are present
        if (response.data is Map<String, dynamic>) {
          final data = response.data as Map<String, dynamic>;
          final changes = data['changes'];
          final deleted = data['deleted'];
          final cursor = data['cursor'] is int ? data['cursor'] as int : null;

          if (changes is Map<String, dynamic> || deleted is Map<String, dynamic>) {
            await _db.applySyncChanges(
              changes: changes is Map<String, dynamic> ? changes : const {},
              deleted: deleted is Map<String, dynamic> ? deleted : const {},
              cursor: cursor,
            );
          }
        }

        // Mark mutation as synced
        await _db.updateOutboxMutationStatus(
          mutation.id,
          status: 'synced',
          errorMessage: null,
        );
        return true;
      } else {
        // Unexpected non-2xx status
        await _db.updateOutboxMutationStatus(
          mutation.id,
          status: 'failed',
          errorMessage: 'Server returned unexpected status: ${response.statusCode}',
        );
        return true; // Don't block subsequent items on persistent bad response
      }
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;

      if (statusCode == 409) {
        // Conflict
        debugPrint('[OUTBOX_CONFLICT] id=${mutation.id} key=${mutation.idempotencyKey}');
        await _db.updateOutboxMutationStatus(
          mutation.id,
          status: 'conflict',
          errorMessage: e.message ?? 'Conflict 409',
        );
        return true; // Skip to next mutation
      } else if (statusCode != null && statusCode >= 400 && statusCode < 500) {
        // Unrecoverable client error
        debugPrint('[OUTBOX_CLIENT_ERROR] id=${mutation.id} status=$statusCode error=${e.message}');
        await _db.updateOutboxMutationStatus(
          mutation.id,
          status: 'failed',
          errorMessage: e.message ?? 'Client error $statusCode',
        );
        return true; // Skip to next mutation
      } else {
        // Network timeout / connection error / 5xx server error (transient)
        final attempts = mutation.attempts + 1;
        debugPrint('[OUTBOX_TRANSIENT_ERROR] id=${mutation.id} attempts=$attempts error=${e.message}');
        await _db.updateOutboxMutationStatus(
          mutation.id,
          status: 'pending',
          attempts: attempts,
          errorMessage: e.message,
        );
        return false; // Break processing loop
      }
    } catch (e) {
      debugPrint('[OUTBOX_UNEXPECTED_ERROR] id=${mutation.id} error=$e');
      await _db.updateOutboxMutationStatus(
        mutation.id,
        status: 'failed',
        errorMessage: e.toString(),
      );
      return true;
    }
  }

  void _scheduleRetry(int attempts) {
    _retryTimer?.cancel();
    // Exponential backoff: 2s, 4s, 8s, 16s, max 60s
    final delaySeconds = (2 * (1 << (attempts - 1))).clamp(2, 60);
    debugPrint('[OUTBOX_BACKOFF] Scheduling retry in ${delaySeconds}s (attempt #$attempts)');

    _retryTimer = Timer(Duration(seconds: delaySeconds), () {
      if (_isOnline) {
        dispatchPending();
      }
    });
  }
}
