import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/services/check_in_sync_service.dart';

class QRScannerView extends StatefulWidget {
  final int eventId;
  final Widget Function(BuildContext context, Future<void> Function(String) onRawBarcode)?
      scannerBuilder;

  const QRScannerView({
    super.key,
    required this.eventId,
    this.scannerBuilder,
  });

  static Future<void> push(BuildContext context, int eventId) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => QRScannerView(eventId: eventId)),
    );
  }

  @override
  State<QRScannerView> createState() => _QRScannerViewState();
}

class _QRScannerViewState extends State<QRScannerView> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isProcessing = false;
  String? _lastScannedCode;
  DateTime? _lastScannedAt;
  late Stream<LocalEvent?> _eventStream;
  late Stream<List<EventPassWithLiveCount>> _passesStream;

  @override
  void initState() {
    super.initState();
    final syncService = context.read<CheckInSyncService>();
    _eventStream = syncService.watchEvent(widget.eventId);
    _passesStream = syncService.watchPassesForEvent(widget.eventId);
  }

  @override
  void didUpdateWidget(covariant QRScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eventId != widget.eventId) {
      final syncService = context.read<CheckInSyncService>();
      _eventStream = syncService.watchEvent(widget.eventId);
      _passesStream = syncService.watchPassesForEvent(widget.eventId);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final rawToken = barcodes.first.rawValue;
    if (rawToken == null || rawToken.isEmpty) return;
    await _handleRawCode(rawToken);
  }

  Future<void> _handleRawCode(String rawValue) async {
    if (_isProcessing) return;
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    if (_lastScannedCode == trimmed &&
        _lastScannedAt != null &&
        now.difference(_lastScannedAt!) < const Duration(milliseconds: 1500)) {
      return;
    }
    _lastScannedCode = trimmed;
    _lastScannedAt = now;

    setState(() => _isProcessing = true);
    HapticFeedback.mediumImpact();

    final syncService = context.read<CheckInSyncService>();
    final l10n = AppLocalizations.of(context)!;

    if (CheckInSyncService.isPassQrPayload(trimmed)) {
      await _handlePassScan(trimmed, syncService, l10n);
      if (mounted) {
        setState(() => _isProcessing = false);
      }
      return;
    }

    // Legacy per-guest QR flow
    final outcome = await syncService.recordTicketScan(
      eventId: widget.eventId,
      qrToken: trimmed,
    );

    if (!mounted) return;

    if (outcome.isValid) {
      HapticFeedback.heavyImpact();
      await _showConfirmationSheet(context, outcome);
    } else if (outcome.isDeclinedNeedsConfirm) {
      HapticFeedback.mediumImpact();
      await _showDeclinedConfirmationSheet(
        context,
        outcome,
        qrToken: trimmed,
        syncService: syncService,
      );
    } else if (outcome.isDuplicate) {
      HapticFeedback.vibrate();
      await _showDuplicateSheet(context, outcome);
    } else {
      HapticFeedback.vibrate();
      AppToast.error(context, outcome.message ?? l10n.invalidTicketMsg);
    }

    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _handlePassScan(
    String rawQr,
    CheckInSyncService syncService,
    AppLocalizations l10n,
  ) async {
    final lookup = await syncService.lookupPassForScan(
      eventId: widget.eventId,
      rawQr: rawQr,
    );

    if (!mounted) return;

    switch (lookup.status) {
      case PassLookupStatus.wrongEvent:
        HapticFeedback.vibrate();
        AppToast.error(context, l10n.passWrongEventError);
        return;
      case PassLookupStatus.revoked:
        HapticFeedback.vibrate();
        await _showPassAlertSheet(
          context,
          title: l10n.passRevokedTitle,
          body: l10n.passRevokedBody,
          passLabel: lookup.pass?.label,
        );
        return;
      case PassLookupStatus.replaced:
        HapticFeedback.vibrate();
        await _showPassAlertSheet(
          context,
          title: l10n.passReplacedTitle,
          body: l10n.passReplacedBody,
          passLabel: lookup.pass?.label,
        );
        return;
      case PassLookupStatus.notFound:
        if (syncService.isOnline) {
          final outcome = await syncService.recordPassEntry(
            eventId: widget.eventId,
            passToken: rawQr,
            partySize: 1,
            source: 'scan',
          );
          if (!mounted) return;
          if (outcome.success) {
            HapticFeedback.heavyImpact();
            AppToast.success(context, l10n.passEntrySuccessMsg(1));
          } else if (outcome.isRevoked) {
            await _showPassAlertSheet(
              context,
              title: l10n.passRevokedTitle,
              body: l10n.passRevokedBody,
            );
          } else if (outcome.isReplaced) {
            await _showPassAlertSheet(
              context,
              title: l10n.passReplacedTitle,
              body: l10n.passReplacedBody,
            );
          } else {
            AppToast.error(context, outcome.message ?? l10n.passNotFoundError);
          }
        } else {
          HapticFeedback.vibrate();
          AppToast.error(context, l10n.passNotFoundError);
        }
        return;
      case PassLookupStatus.valid:
        await _openPassEntrySheet(
          lookup: lookup,
          passToken: CheckInSyncService.extractPassToken(rawQr),
          source: 'scan',
        );
        return;
    }
  }

  Future<void> _handleWalkInsPressed() async {
    final syncService = context.read<CheckInSyncService>();
    final l10n = AppLocalizations.of(context)!;
    final allPasses = await syncService.getPassesForEvent(widget.eventId);
    final activePasses =
        allPasses.where((p) => p.pass.revokedAt == null).toList();

    if (!mounted) return;

    if (activePasses.isEmpty) {
      AppToast.warning(context, l10n.noActivePassesAvailable);
      return;
    }

    EventPassWithLiveCount? selected;
    if (activePasses.length == 1) {
      selected = activePasses.first;
    } else {
      selected = await showModalBottomSheet<EventPassWithLiveCount>(
        context: context,
        backgroundColor: context.colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => PassPickerSheet(passes: activePasses),
      );
    }

    if (selected == null || !mounted) return;
    final event = await syncService.getEvent(widget.eventId);
    if (!mounted) return;

    final now = DateTime.now();
    final pass = selected.pass;
    final outside = (pass.validFrom != null && now.isBefore(pass.validFrom!)) ||
        (pass.validUntil != null && now.isAfter(pass.validUntil!));

    await _openPassEntrySheet(
      lookup: PassLookupResult(
        status: PassLookupStatus.valid,
        eventTitle: event?.title,
        pass: pass,
        pendingCount: selected.pendingCount,
        isOutsideWindow: outside,
      ),
      passToken: pass.token,
      source: 'manual',
    );
  }

  Future<void> _openPassEntrySheet({
    required PassLookupResult lookup,
    required String passToken,
    required String source,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final syncService = context.read<CheckInSyncService>();
    final int? partySize = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => PassEntrySheet(lookup: lookup),
    );

    if (partySize == null || !mounted) return;

    final outcome = await syncService.recordPassEntry(
      eventId: widget.eventId,
      passToken: passToken,
      partySize: partySize,
      source: source,
      confirmOverride: lookup.isOverOrAtQuota,
    );

    if (!mounted) return;

    if (outcome.success) {
      HapticFeedback.heavyImpact();
      AppToast.success(context, l10n.passEntrySuccessMsg(partySize));
    } else if (outcome.isRevoked) {
      HapticFeedback.vibrate();
      await _showPassAlertSheet(
        context,
        title: l10n.passRevokedTitle,
        body: l10n.passRevokedBody,
        passLabel: lookup.pass?.label,
      );
    } else if (outcome.isReplaced) {
      HapticFeedback.vibrate();
      await _showPassAlertSheet(
        context,
        title: l10n.passReplacedTitle,
        body: l10n.passReplacedBody,
        passLabel: lookup.pass?.label,
      );
    } else {
      HapticFeedback.vibrate();
      AppToast.error(context, outcome.message ?? l10n.passNotFoundError);
    }
  }

  Future<void> _showPassAlertSheet(
    BuildContext context, {
    required String title,
    required String body,
    String? passLabel,
  }) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.dangerContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.block_rounded,
                      color: colors.danger,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: colors.danger,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (passLabel != null && passLabel.isNotEmpty)
                          Text(
                            passLabel,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: TextStyle(color: colors.textPrimary, fontSize: 14),
              ),
              const SizedBox(height: 20),
              AppButton(
                label: l10n.cancelBtn,
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showDeclinedConfirmationSheet(
    BuildContext context,
    CheckInScanOutcome outcome, {
    required String qrToken,
    required CheckInSyncService syncService,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.warning.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: colors.warning,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.declinedGuestAlertTitle,
                        style: TextStyle(
                          color: colors.warning,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (outcome.tableNumber != null &&
                          outcome.tableNumber!.isNotEmpty)
                        Text(
                          l10n.tableLabel(outcome.tableNumber!),
                          style: TextStyle(
                            color: colors.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.declinedGuestAlertBody(
                outcome.guestName ?? l10n.guestCheckedInTitle,
              ),
              style: TextStyle(color: colors.textPrimary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: l10n.cancelBtn,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: l10n.confirmDeclinedEntryBtn,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final overrideOutcome = await syncService.recordTicketScan(
        eventId: widget.eventId,
        qrToken: qrToken,
        confirmDeclinedOverride: true,
      );
      if (mounted && overrideOutcome.isValid) {
        HapticFeedback.heavyImpact();
        await _showConfirmationSheet(this.context, overrideOutcome);
      }
    }
  }

  Future<void> _showConfirmationSheet(
    BuildContext context,
    CheckInScanOutcome outcome,
  ) {
    int companions = outcome.allowedCompanions;

    return showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF242526),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final l10n = AppLocalizations.of(context)!;
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF00B894,
                          ).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF00B894),
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              outcome.guestName ?? l10n.guestCheckedInTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (outcome.tableNumber != null)
                              Text(
                                l10n.tableLabel(outcome.tableNumber!),
                                style: const TextStyle(
                                  color: Color(0xFF8B6BF7),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (outcome.allowedCompanions > 0) ...[
                    Text(
                      l10n.allowedCompanionsLabel,
                      style: const TextStyle(
                        color: Color(0xFFB0B3B8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF3A3B3C),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.remove),
                          onPressed: companions > 0
                              ? () => setSheetState(() => companions--)
                              : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '$companions / ${outcome.allowedCompanions}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF3A3B3C),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add),
                          onPressed: companions < outcome.allowedCompanions
                              ? () => setSheetState(() => companions++)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: l10n.confirmCheckInBtn,
                          icon: Icons.qr_code_scanner_rounded,
                          onPressed: () {
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                      if (outcome.guestId != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'تراجع عن تسجيل الحضور',
                          icon: const Icon(
                            Icons.undo_rounded,
                            color: Colors.orangeAccent,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF3A3B3C),
                            padding: const EdgeInsets.all(12),
                          ),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final syncService = context
                                .read<CheckInSyncService>();
                            await syncService.undoCheckIn(
                              guestId: outcome.guestId!,
                            );
                            if (context.mounted) {
                              AppToast.info(
                                context,
                                'تم التراجع عن تسجيل الحضور',
                              );
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDuplicateSheet(
    BuildContext context,
    CheckInScanOutcome outcome,
  ) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF242526),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.cancel_rounded,
                      color: Colors.redAccent,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRtl
                              ? 'التذكرة مستخدمة مسبقاً!'
                              : 'Ticket Already Scanned!',
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (outcome.guestName != null)
                          Text(
                            outcome.guestName!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (outcome.originalGateName != null ||
                  outcome.originalStaffName != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF18191A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (outcome.originalGateName != null &&
                          outcome.originalGateName!.isNotEmpty)
                        Text(
                          isRtl
                              ? 'البوابة: ${outcome.originalGateName}'
                              : 'Gate: ${outcome.originalGateName}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      if (outcome.originalStaffName != null &&
                          outcome.originalStaffName!.isNotEmpty)
                        Text(
                          isRtl
                              ? 'الموظف: ${outcome.originalStaffName}'
                              : 'Staff: ${outcome.originalStaffName}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              AppButton(
                label: isRtl ? 'إغلاق' : 'Dismiss',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? const AppBackButton(
                color: Colors.white,
                backgroundColor: Color(0x33000000),
              )
            : null,
        title: Text(
          l10n.scanTicketsHeader,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          if (widget.scannerBuilder == null) ...[
            IconButton(
              icon: ValueListenableBuilder<MobileScannerState>(
                valueListenable: _controller,
                builder: (context, state, child) {
                  return Icon(
                    state.torchState == TorchState.on
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    color: Colors.white,
                  );
                },
              ),
              onPressed: () => _controller.toggleTorch(),
            ),
            IconButton(
              icon: const Icon(
                Icons.flip_camera_ios_rounded,
                color: Colors.white,
              ),
              onPressed: () => _controller.switchCamera(),
            ),
          ],
        ],
      ),
      body: StreamBuilder<LocalEvent?>(
        stream: _eventStream,
        builder: (context, eventSnap) {
          final isEventPassMode = eventSnap.data?.accessMode == 'event_pass';
          return Stack(
            alignment: Alignment.center,
            children: [
              widget.scannerBuilder != null
                  ? widget.scannerBuilder!(context, _handleRawCode)
                  : MobileScanner(
                      controller: _controller,
                      onDetect: _handleBarcode,
                    ),
              // Viewport target overlay
              Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _isProcessing ? colors.success : colors.accent,
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: (_isProcessing ? colors.success : colors.accent)
                          .withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 40,
                left: 24,
                right: 24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isEventPassMode) ...[
                      StreamBuilder<List<EventPassWithLiveCount>>(
                        stream: _passesStream,
                        builder: (context, passSnap) {
                          final passes = passSnap.data ?? const [];
                          if (passes.isEmpty) return const SizedBox.shrink();
                          final entered = passes.fold<int>(
                            0,
                            (sum, item) => sum + item.liveEnteredCount,
                          );
                          final quotaValues = passes
                              .map((p) => p.pass.quota)
                              .whereType<int>()
                              .toList();
                          final totalQuota = quotaValues.length == passes.length
                              ? quotaValues.fold<int>(0, (a, b) => a + b)
                              : null;
                          final over =
                              totalQuota != null && entered >= totalQuota;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: over
                                  ? colors.danger.withValues(alpha: 0.9)
                                  : colors.surface.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              totalQuota != null
                                  ? l10n.passEnteredProgress(entered, totalQuota)
                                  : l10n.passEnteredCount(entered),
                              style: TextStyle(
                                color: over ? Colors.white : colors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          );
                        },
                      ),
                      AppButton(
                        label: l10n.walkInsBtn,
                        icon: Icons.group_add_rounded,
                        onPressed: _handleWalkInsPressed,
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        l10n.alignQrCodeInstruction,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class PassEntrySheet extends StatefulWidget {
  final PassLookupResult lookup;

  const PassEntrySheet({super.key, required this.lookup});

  @override
  State<PassEntrySheet> createState() => _PassEntrySheetState();
}

class _PassEntrySheetState extends State<PassEntrySheet> {
  int _partySize = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final pass = widget.lookup.pass;
    final liveEntered = widget.lookup.liveEnteredCount;
    final quota = widget.lookup.quota;
    final projectedTotal = liveEntered + _partySize;
    final isOverQuota = widget.lookup.isOverOrAtQuota ||
        (quota != null && projectedTotal >= quota);
    final passTitle = (pass?.label.isNotEmpty == true)
        ? pass!.label
        : l10n.passDefaultLabel;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isOverQuota
                        ? colors.dangerContainer
                        : colors.accentContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isOverQuota
                        ? Icons.warning_amber_rounded
                        : Icons.qr_code_2_rounded,
                    color: isOverQuota ? colors.danger : colors.accent,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.lookup.eventTitle?.isNotEmpty == true
                            ? widget.lookup.eventTitle!
                            : l10n.passEntrySheetTitle,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        passTitle,
                        style: TextStyle(
                          color: colors.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                quota != null
                    ? l10n.passEnteredProgress(liveEntered, quota)
                    : l10n.passEnteredCount(liveEntered),
                style: TextStyle(
                  color: isOverQuota ? colors.danger : colors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (isOverQuota && quota != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.dangerContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.danger),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.passQuotaAlertTitle,
                      style: TextStyle(
                        color: colors.danger,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.passQuotaAlertBody(liveEntered, quota),
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (widget.lookup.isOutsideWindow) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.warning),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, color: colors.warning, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.passOutsideWindowWarning,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              l10n.partySizeLabel,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceRaised,
                    foregroundColor: colors.textPrimary,
                  ),
                  icon: const Icon(Icons.remove_rounded),
                  onPressed: _partySize > 1
                      ? () => setState(() => _partySize--)
                      : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    '$_partySize',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceRaised,
                    foregroundColor: colors.textPrimary,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  onPressed: _partySize < 50
                      ? () => setState(() => _partySize++)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [1, 2, 3, 4, 5].map((value) {
                final selected = _partySize == value;
                return ChoiceChip(
                  label: Text('$value'),
                  selected: selected,
                  selectedColor: colors.accent,
                  backgroundColor: colors.surfaceRaised,
                  labelStyle: TextStyle(
                    color: selected ? colors.textOnAccent : colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _partySize = value),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: isOverQuota
                  ? l10n.confirmOverQuotaBtn
                  : l10n.confirmEntryBtn,
              icon: isOverQuota
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle_outline_rounded,
              variant: isOverQuota
                  ? AppButtonVariant.destructive
                  : AppButtonVariant.primary,
              onPressed: () => Navigator.pop(context, _partySize),
            ),
          ],
        ),
      ),
    );
  }
}

class PassPickerSheet extends StatelessWidget {
  final List<EventPassWithLiveCount> passes;

  const PassPickerSheet({super.key, required this.passes});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.selectPassTitle,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...passes.map((item) {
              final p = item.pass;
              final title =
                  p.label.isNotEmpty ? p.label : l10n.passDefaultLabel;
              final subtitle = p.quota != null
                  ? l10n.passEnteredProgress(item.liveEnteredCount, p.quota!)
                  : l10n.passEnteredCount(item.liveEnteredCount);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: item.isOverOrAtQuota
                      ? colors.dangerContainer
                      : colors.accentContainer,
                  child: Icon(
                    Icons.qr_code_rounded,
                    color:
                        item.isOverOrAtQuota ? colors.danger : colors.accent,
                  ),
                ),
                title: Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  subtitle,
                  style: TextStyle(
                    color: item.isOverOrAtQuota
                        ? colors.danger
                        : colors.textSecondary,
                  ),
                ),
                onTap: () => Navigator.pop(context, item),
              );
            }),
          ],
        ),
      ),
    );
  }
}
