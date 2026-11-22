import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../models/sync_models.dart';
import '../repositories/dashboard_repository.dart';

enum ScanValidationResult {
  valid,
  alreadyCheckedIn,
  notFoundOffline,
}

class CheckInScanOutcome {
  final ScanValidationResult result;
  final int? guestId;
  final String? guestName;
  final String? tableNumber;
  final int allowedCompanions;
  final String? message;
  final String? idempotencyKey;
  final String? originalStaffName;
  final String? originalGateName;
  final DateTime? originalScannedAt;

  const CheckInScanOutcome({
    required this.result,
    this.guestId,
    this.guestName,
    this.tableNumber,
    this.allowedCompanions = 0,
    this.message,
    this.idempotencyKey,
    this.originalStaffName,
    this.originalGateName,
    this.originalScannedAt,
  });

  bool get isValid => result == ScanValidationResult.valid;
  bool get isDuplicate => result == ScanValidationResult.alreadyCheckedIn;
}

class CheckInSyncService extends ChangeNotifier {
  final AppDatabase _db;
  final DashboardRepository _repository;
  final ConnectivityMonitor? _connectivityMonitor;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  CheckInSyncService({
    required AppDatabase database,
    required DashboardRepository repository,
    ConnectivityMonitor? connectivityMonitor,
  })  : _db = database,
        _repository = repository,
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
    final wasOffline = !_isOnline;
    _isOnline = monitor.isOnline;
    notifyListeners();

    if (wasOffline && _isOnline) {
      // Automatically trigger sync when coming back online
      syncPendingScans();
    }
  }

  /// Watch real-time pending scans count for UI badge
  Stream<int> watchPendingScansCount() => _db.watchPendingScansCount();

  /// Validate and record ticket scan locally (offline-first)
  Future<CheckInScanOutcome> recordTicketScan({
    required int eventId,
    required String qrToken,
    int companionsCount = 0,
    String deviceInfo = 'Gate Scanner',
  }) async {
    // 1. Check local cache
    final guest = await _db.getGuestByQrToken(qrToken);

    if (guest != null) {
      if (guest.isCheckedIn) {
        final existingLog = await _db.getCheckInLogForGuest(guest.id);
        return CheckInScanOutcome(
          result: ScanValidationResult.alreadyCheckedIn,
          guestId: guest.id,
          guestName: guest.name,
          tableNumber: guest.tableNumber,
          allowedCompanions: guest.allowedCompanions,
          originalStaffName: existingLog?.staffName,
          originalGateName: existingLog?.gateName,
          originalScannedAt: existingLog?.scannedAt ?? existingLog?.timestamp,
          message: 'Ticket already scanned for ${guest.name}.',
        );
      }

      // Valid ticket found locally
      final idempotencyKey = '${DateTime.now().microsecondsSinceEpoch}-${guest.id}';
      final now = DateTime.now();

      // Store pending scan
      await _db.insertPendingScan(
        PendingScansCompanion(
          idempotencyKey: Value(idempotencyKey),
          eventId: Value(eventId),
          qrToken: Value(qrToken),
          companionsCount: Value(companionsCount),
          scannedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      // Record check-in log locally
      await _db.upsertCheckInLog(
        CheckInLogsTableCompanion(
          id: Value(now.millisecondsSinceEpoch ~/ 1000),
          guestId: Value(guest.id),
          guestName: Value(guest.name),
          staffName: Value(deviceInfo),
          companionsCount: Value(companionsCount),
          idempotencyKey: Value(idempotencyKey),
          scannedAt: Value(now),
          gateName: Value(deviceInfo),
          timestamp: Value(now),
        ),
      );

      // Mark locally checked in
      await _db.markGuestCheckedIn(qrToken);

      // Attempt immediate background sync if online
      if (_isOnline) {
        unawaited(syncPendingScans());
      }

      return CheckInScanOutcome(
        result: ScanValidationResult.valid,
        guestId: guest.id,
        guestName: guest.name,
        tableNumber: guest.tableNumber,
        allowedCompanions: guest.allowedCompanions,
        message: 'Checked in successfully.',
        idempotencyKey: idempotencyKey,
      );
    }

    // 2. If guest is not found in local cache but we are online, attempt online check-in
    if (_isOnline) {
      try {
        final res = await _repository.checkInOnline(qrToken, companionsCount);
        final guestData = res['guest'] as Map<String, dynamic>?;
        return CheckInScanOutcome(
          result: ScanValidationResult.valid,
          guestName: guestData?['name']?.toString() ?? 'Guest',
          tableNumber: guestData?['table_number']?.toString(),
          message: 'Online check-in accepted.',
        );
      } catch (e) {
        return CheckInScanOutcome(
          result: ScanValidationResult.notFoundOffline,
          message: 'Invalid or unknown ticket ($e).',
        );
      }
    }

    // 3. Offline and not in cache
    return const CheckInScanOutcome(
      result: ScanValidationResult.notFoundOffline,
      message: 'Ticket not found in local offline roster.',
    );
  }

  /// Undo ticket check-in (marks locally un-checked-in and transmits online if connected)
  Future<bool> undoCheckIn({
    required int guestId,
    String? qrToken,
  }) async {
    await _db.markGuestNotCheckedIn(guestId);
    await _db.deleteCheckInLogForGuest(guestId);

    if (_isOnline) {
      try {
        await _repository.undoCheckIn(guestId: guestId, qrToken: qrToken);
      } catch (e) {
        debugPrint('Failed to undo check-in online: $e');
      }
    }
    return true;
  }

  /// Transmit all pending scans to the backend in batches
  Future<void> syncPendingScans() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();

    try {
      final pendingList = await _db.getPendingScans();
      if (pendingList.isEmpty) {
        _isSyncing = false;
        notifyListeners();
        return;
      }

      final payloads = pendingList.map((scan) {
        return SyncItemPayload(
          qrToken: scan.qrToken,
          companionsCount: scan.companionsCount,
          scannedAt: scan.scannedAt,
          idempotencyKey: scan.idempotencyKey,
        );
      }).toList();

      final results = await _repository.syncOfflineScans(payloads);

      for (final res in results) {
        if (res.isAccepted) {
          await _db.updateScanStatus(res.idempotencyKey, 'synced');
        } else if (res.isDuplicate) {
          await _db.updateScanStatus(res.idempotencyKey, 'duplicate', error: res.reason ?? 'Duplicate scan conflict');
        } else {
          await _db.updateScanStatus(res.idempotencyKey, 'failed', error: res.reason ?? 'Rejected by server');
        }
      }
    } catch (_) {
      // Keep pending for next retry attempt
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _connectivityMonitor?.removeListener(_onConnectivityChanged);
    super.dispose();
  }
}
