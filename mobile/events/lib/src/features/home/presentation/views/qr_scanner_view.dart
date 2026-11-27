import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/services/check_in_sync_service.dart';

class QRScannerView extends StatefulWidget {
  final int eventId;

  const QRScannerView({super.key, required this.eventId});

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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final rawToken = barcodes.first.rawValue;
    if (rawToken == null || rawToken.isEmpty) return;

    setState(() => _isProcessing = true);
    HapticFeedback.mediumImpact();

    final syncService = context.read<CheckInSyncService>();
    final l10n = AppLocalizations.of(context)!;

    // Initial check against offline/online service
    final outcome = await syncService.recordTicketScan(
      eventId: widget.eventId,
      qrToken: rawToken.trim(),
    );

    if (!mounted) return;

    if (outcome.isValid) {
      HapticFeedback.heavyImpact();
      await _showConfirmationSheet(context, outcome);
    } else if (outcome.isDuplicate) {
      HapticFeedback.vibrate();
      await _showDuplicateSheet(context, outcome);
    } else {
      HapticFeedback.vibrate();
      AppToast.error(context, outcome.message ?? l10n.invalidTicketMsg);
    }

    // Delay before allowing next scan to prevent duplicate camera reads
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() => _isProcessing = false);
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
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(controller: _controller, onDetect: _handleBarcode),
          // Viewport target overlay
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              border: Border.all(
                color: _isProcessing
                    ? const Color(0xFF00B894)
                    : const Color(0xFF8B6BF7),
                width: 3,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color:
                      (_isProcessing
                              ? const Color(0xFF00B894)
                              : const Color(0xFF8B6BF7))
                          .withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 40,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10n.alignQrCodeInstruction,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
