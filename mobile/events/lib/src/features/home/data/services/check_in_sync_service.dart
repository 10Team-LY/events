import 'package:dio/dio.dart';
import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/utils/idempotency_utils.dart';
import '../models/sync_models.dart';
import '../repositories/dashboard_repository.dart';

enum ScanValidationResult {
  valid,
  alreadyCheckedIn,
  declinedNeedsConfirm,
  notFoundOffline,
}

enum PassLookupStatus {
  valid,
  wrongEvent,
  notFound,
  revoked,
  replaced,
}

class PassLookupResult {
  final PassLookupStatus status;
  final String? eventTitle;
  final LocalEventPass? pass;
  final int pendingCount;
  final bool isOutsideWindow;

  const PassLookupResult({
    required this.status,
    this.eventTitle,
    this.pass,
    this.pendingCount = 0,
    this.isOutsideWindow = false,
  });

  int get liveEnteredCount => (pass?.enteredCount ?? 0) + pendingCount;
  int? get quota => pass?.quota;
  bool get isOverOrAtQuota => quota != null && liveEnteredCount >= quota!;
  bool get isValid => status == PassLookupStatus.valid;
}

class PassEntryOutcome {
  final bool success;
  final int? passId;
  final int enteredCount;
  final int? quota;
  final List<String> flags;
  final String? idempotencyKey;
  final String? message;

  const PassEntryOutcome({
    required this.success,
    this.passId,
    this.enteredCount = 0,
    this.quota,
    this.flags = const [],
    this.idempotencyKey,
    this.message,
  });

  bool get isRevoked => flags.contains('revoked');
  bool get isReplaced => flags.contains('rotated');
  bool get isOverQuota => flags.contains('over_quota') || (quota != null && enteredCount >= quota!);
  bool get isOutsideWindow => flags.contains('outside_window');
}

class CheckInScanOutcome {
  final ScanValidationResult result;
  final int? guestId;
  final String? guestName;
  final String? tableNumber;
  final int allowedCompanions;
  final String rsvpStatus;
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
    this.rsvpStatus = 'pending',
    this.message,
    this.idempotencyKey,
    this.originalStaffName,
    this.originalGateName,
    this.originalScannedAt,
  });

  bool get isValid => result == ScanValidationResult.valid;
  bool get isDuplicate => result == ScanValidationResult.alreadyCheckedIn;
  bool get isDeclinedNeedsConfirm =>
      result == ScanValidationResult.declinedNeedsConfirm;
}

class CheckInSyncService extends ChangeNotifier {
  final AppDatabase _db;
  final DashboardRepository _repository;
  final ConnectivityMonitor? _connectivityMonitor;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;
  bool _disposed = false;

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

  static const String passQrPrefix = 'GFP1:';

  static bool isPassQrPayload(String raw) =>
      raw.trim().toUpperCase().startsWith(passQrPrefix);

  static String extractPassToken(String raw) {
    final trimmed = raw.trim();
    if (trimmed.toUpperCase().startsWith(passQrPrefix)) {
      return trimmed.substring(passQrPrefix.length).trim();
    }
    return trimmed;
  }

  /// Watch real-time pending scans count for UI badge
  Stream<int> watchPendingScansCount() => _db.watchPendingScansCount();

  Stream<LocalEvent?> watchEvent(int eventId) => _db.watchEvent(eventId);

  Future<LocalEvent?> getEvent(int eventId) => _db.getEvent(eventId);

  Stream<List<EventPassWithLiveCount>> watchPassesForEvent(int eventId) =>
      _db.watchPassesWithLiveCountsForEvent(eventId);

  Future<List<EventPassWithLiveCount>> getPassesForEvent(int eventId) =>
      _db.getPassesWithLiveCountsForEvent(eventId);

  /// Look up an Event Pass locally from Drift by token or previousToken.
  Future<PassLookupResult> lookupPassForScan({
    required int eventId,
    required String rawQr,
  }) async {
    final token = extractPassToken(rawQr);
    final pass = await _db.getPassByTokenOrPrevious(token);
    if (pass == null) {
      return const PassLookupResult(status: PassLookupStatus.notFound);
    }

    final event = await _db.getEvent(pass.eventId);
    final pendingCount = await _db.getPendingCountForPass(pass);

    if (pass.eventId != eventId) {
      return PassLookupResult(
        status: PassLookupStatus.wrongEvent,
        eventTitle: event?.title,
        pass: pass,
        pendingCount: pendingCount,
      );
    }

    if (pass.revokedAt != null) {
      return PassLookupResult(
        status: PassLookupStatus.revoked,
        eventTitle: event?.title,
        pass: pass,
        pendingCount: pendingCount,
      );
    }

    if (pass.token != token && pass.previousToken == token) {
      return PassLookupResult(
        status: PassLookupStatus.replaced,
        eventTitle: event?.title,
        pass: pass,
        pendingCount: pendingCount,
      );
    }

    final now = DateTime.now();
    final outside = (pass.validFrom != null && now.isBefore(pass.validFrom!)) ||
        (pass.validUntil != null && now.isAfter(pass.validUntil!));

    return PassLookupResult(
      status: PassLookupStatus.valid,
      eventTitle: event?.title,
      pass: pass,
      pendingCount: pendingCount,
      isOutsideWindow: outside,
    );
  }

  /// Record Event Pass headcount entry offline-first, with online fallback for uncached passes.
  Future<PassEntryOutcome> recordPassEntry({
    required int eventId,
    required String passToken,
    int partySize = 1,
    String source = 'scan',
    String gateName = '',
    String deviceInfo = 'Gate Scanner',
    bool confirmOverride = false,
  }) async {
    final token = extractPassToken(passToken);
    final now = DateTime.now();
    final idempotencyKey = generateIdempotencyKey();
    final pass = await _db.getPassByTokenOrPrevious(token);

    if (pass != null) {
      if (pass.revokedAt != null) {
        return PassEntryOutcome(
          success: false,
          passId: pass.id,
          enteredCount: pass.enteredCount,
          quota: pass.quota,
          flags: const ['revoked'],
        );
      }
      if (pass.token != token && pass.previousToken == token) {
        return PassEntryOutcome(
          success: false,
          passId: pass.id,
          enteredCount: pass.enteredCount,
          quota: pass.quota,
          flags: const ['rotated'],
        );
      }

      final pendingBefore = await _db.getPendingCountForPass(pass);
      final projectedEntered = pass.enteredCount + pendingBefore + partySize;
      final flags = <String>[];
      if ((pass.validFrom != null && now.isBefore(pass.validFrom!)) ||
          (pass.validUntil != null && now.isAfter(pass.validUntil!))) {
        flags.add('outside_window');
      }
      if (pass.quota != null && projectedEntered >= pass.quota!) {
        flags.add('over_quota');
      }

      await _db.insertPendingPassEntry(
        PendingPassEntriesCompanion(
          idempotencyKey: Value(idempotencyKey),
          eventId: Value(pass.eventId),
          passToken: Value(token),
          partySize: Value(partySize),
          source: Value(source),
          scannedAt: Value(now),
          gateName: Value(gateName),
          syncStatus: const Value('pending'),
        ),
      );

      final optimisticId = -(now.microsecondsSinceEpoch & 0x7fffffff);
      await _db.upsertCheckInLog(
        CheckInLogsTableCompanion(
          id: Value(optimisticId == 0 ? -1 : optimisticId),
          guestId: const Value(null),
          passId: Value(pass.id),
          partySize: Value(partySize),
          source: Value(source),
          staffName: Value(deviceInfo),
          companionsCount: Value(partySize > 1 ? partySize - 1 : 0),
          idempotencyKey: Value(idempotencyKey),
          scannedAt: Value(now),
          gateName: Value(gateName.isNotEmpty ? gateName : deviceInfo),
          timestamp: Value(now),
        ),
      );

      if (_isOnline) {
        unawaited(syncPendingScans());
      }

      return PassEntryOutcome(
        success: true,
        passId: pass.id,
        enteredCount: projectedEntered,
        quota: pass.quota,
        flags: flags,
        idempotencyKey: idempotencyKey,
      );
    }

    if (_isOnline) {
      try {
        final res = await _repository.recordPassEntryOnline(
          passToken: token,
          partySize: partySize,
          source: source,
          gateName: gateName,
          deviceInfo: deviceInfo,
          confirmOverride: confirmOverride,
          idempotencyKey: idempotencyKey,
        );
        final rawFlags = (res['flags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];
        return PassEntryOutcome(
          success: true,
          passId: res['pass_id'] as int?,
          enteredCount: res['entered_count'] as int? ?? partySize,
          quota: res['quota'] as int?,
          flags: rawFlags,
          idempotencyKey: idempotencyKey,
          message: res['message']?.toString(),
        );
      } on DioException catch (e) {
        final data = e.response?.data;
        if (data is Map<String, dynamic>) {
          final rawFlags = (data['flags'] as List<dynamic>?)
                  ?.map((x) => x.toString())
                  .toList() ??
              const <String>[];
          return PassEntryOutcome(
            success: false,
            flags: rawFlags,
            message: data['error']?.toString(),
          );
        }
        return PassEntryOutcome(
          success: false,
          message: e.message,
        );
      }
    }

    return const PassEntryOutcome(
      success: false,
      flags: ['not_found'],
    );
  }

  /// Validate and record ticket scan locally (offline-first)
  Future<CheckInScanOutcome> recordTicketScan({
    required int eventId,
    required String qrToken,
    int companionsCount = 0,
    String deviceInfo = 'Gate Scanner',
    bool confirmDeclinedOverride = false,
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
          rsvpStatus: guest.rsvpStatus,
          originalStaffName: existingLog?.staffName,
          originalGateName: existingLog?.gateName,
          originalScannedAt: existingLog?.scannedAt ?? existingLog?.timestamp,
          message: 'Ticket already scanned for ${guest.name}.',
        );
      }

      if (!confirmDeclinedOverride &&
          guest.rsvpStatus.toLowerCase() == 'declined') {
        return CheckInScanOutcome(
          result: ScanValidationResult.declinedNeedsConfirm,
          guestId: guest.id,
          guestName: guest.name,
          tableNumber: guest.tableNumber,
          allowedCompanions: guest.allowedCompanions,
          rsvpStatus: guest.rsvpStatus,
          message: '${guest.name} previously declined.',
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

  /// Transmit all pending guest scans and pass entries to the backend in a single batch
  Future<void> syncPendingScans() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();

    try {
      final pendingGuests = await _db.getPendingScans();
      final pendingPasses = await _db.getPendingPassEntries();
      if (pendingGuests.isEmpty && pendingPasses.isEmpty) {
        _isSyncing = false;
        notifyListeners();
        return;
      }

      final guestKeys = pendingGuests.map((e) => e.idempotencyKey).toSet();
      final passKeys = pendingPasses.map((e) => e.idempotencyKey).toSet();

      final payloads = <SyncItemPayload>[
        ...pendingGuests.map((scan) {
          return SyncItemPayload(
            qrToken: scan.qrToken,
            companionsCount: scan.companionsCount,
            scannedAt: scan.scannedAt,
            idempotencyKey: scan.idempotencyKey,
          );
        }),
        ...pendingPasses.map((entry) {
          return SyncItemPayload(
            type: 'pass_entry',
            passToken: entry.passToken,
            partySize: entry.partySize,
            source: entry.source,
            gateName: entry.gateName,
            scannedAt: entry.scannedAt,
            idempotencyKey: entry.idempotencyKey,
          );
        }),
      ];

      final results = await _repository.syncOfflineScans(payloads);

      for (final res in results) {
        if (passKeys.contains(res.idempotencyKey)) {
          if (res.isAccepted || res.isDuplicate) {
            await _db.updatePassEntryStatus(
              res.idempotencyKey,
              res.isAccepted ? 'synced' : 'duplicate',
              error: res.reason,
            );
            await _db.deleteOptimisticCheckInLogByKey(res.idempotencyKey);
          } else {
            await _db.updatePassEntryStatus(
              res.idempotencyKey,
              'failed',
              error: res.reason ?? 'Rejected by server',
            );
          }
          continue;
        }

        if (guestKeys.contains(res.idempotencyKey)) {
          if (res.isAccepted) {
            await _db.updateScanStatus(res.idempotencyKey, 'synced');
          } else if (res.isDuplicate) {
            await _db.updateScanStatus(
              res.idempotencyKey,
              'duplicate',
              error: res.reason ?? 'Duplicate scan conflict',
            );
          } else {
            await _db.updateScanStatus(
              res.idempotencyKey,
              'failed',
              error: res.reason ?? 'Rejected by server',
            );
          }
        }
      }
    } catch (_) {
      // Keep pending for next retry attempt
    } finally {
      _isSyncing = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivityMonitor?.removeListener(_onConnectivityChanged);
    super.dispose();
  }
}
