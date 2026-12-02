import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

enum ToastVariant { success, error, warning, info }

/// Premium, theme-tokenized toast notification service.
///
/// Mounts directly to the application [OverlayEntry] without AlertDialog wrappers,
/// permanently eliminating phantom border artifacts and layout glitches on physical devices.
class AppToast {
  AppToast._();

  static OverlayEntry? _currentEntry;
  static Timer? _dismissTimer;

  static void success(BuildContext context, String message) {
    show(
      context: context,
      message: message,
      variant: ToastVariant.success,
      duration: const Duration(seconds: 3),
    );
  }

  static void error(BuildContext context, String message) {
    show(
      context: context,
      message: message,
      variant: ToastVariant.error,
      duration: const Duration(seconds: 4),
    );
  }

  static void warning(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context: context,
      message: message,
      variant: ToastVariant.warning,
      duration: actionLabel != null
          ? const Duration(seconds: 6)
          : const Duration(seconds: 4),
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void info(BuildContext context, String message) {
    show(
      context: context,
      message: message,
      variant: ToastVariant.info,
      duration: const Duration(seconds: 3),
    );
  }

  /// Displays a localized warning toast when user attempts an online-only operation without internet.
  static void noInternet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final msg =
        l10n?.noInternetError ??
        (isAr
            ? 'لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.'
            : 'No internet connection. Please check your connection and try again.');
    warning(context, msg);
  }

  /// Displays a localized error toast when a business API request fails due to server unreachability or connection errors.
  static void serverUnreachable(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final msg =
        l10n?.serverUnreachableError ??
        (isAr
            ? 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'
            : 'Unable to reach the server. Please try again later.');
    error(context, msg);
  }

  /// Displays a localized error toast when an API request times out.
  static void requestTimeout(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final msg =
        l10n?.requestTimeoutError ??
        (isAr
            ? 'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'
            : 'Unable to reach the server. Please try again later.');
    error(context, msg);
  }

  /// Displays a localized success toast when an offline-capable action is saved locally in outbox.
  static void offlineSaved(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final msg =
        l10n?.changesSavedOffline ??
        (isAr
            ? 'تم حفظ التغييرات محلياً وستتم مزامنتها عند توفر الإنترنت.'
            : 'Changes saved locally and will sync when internet is available.');
    success(context, msg);
  }

  /// Displays the toast overlay with a smooth top-slide animation.
  static void show({
    required BuildContext context,
    required String message,
    required ToastVariant variant,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    // Dismiss any existing toast immediately
    dismiss();

    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ??
        Navigator.of(context, rootNavigator: true).overlay;

    if (overlay == null) return;

    final l10n = AppLocalizations.of(context);
    final String title;
    switch (variant) {
      case ToastVariant.success:
        title = l10n?.toastSuccess ?? 'Success';
        break;
      case ToastVariant.error:
        title = l10n?.toastError ?? 'Error';
        break;
      case ToastVariant.warning:
        title = l10n?.toastWarning ?? 'Warning';
        break;
      case ToastVariant.info:
        title = l10n?.toastInfo ?? 'Info';
        break;
    }

    final entry = OverlayEntry(
      builder: (ctx) => _ToastOverlayWidget(
        title: title,
        message: message,
        variant: variant,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismiss: dismiss,
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);

    _dismissTimer = Timer(duration, () {
      dismiss();
    });
  }

  /// Dismisses the currently displayed toast.
  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _currentEntry?.remove();
    _currentEntry = null;
  }
}

class _ToastOverlayWidget extends StatefulWidget {
  final String title;
  final String message;
  final ToastVariant variant;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;

  const _ToastOverlayWidget({
    required this.title,
    required this.message,
    required this.variant,
    this.actionLabel,
    this.onAction,
    required this.onDismiss,
  });

  @override
  State<_ToastOverlayWidget> createState() => _ToastOverlayWidgetState();
}

class _ToastOverlayWidgetState extends State<_ToastOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      reverseDuration: const Duration(milliseconds: 200),
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _handleDismiss() async {
    if (_ctrl.isAnimating) return;
    await _ctrl.reverse();
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final Color accentColor;
    final Color containerColor;
    final IconData iconData;

    switch (widget.variant) {
      case ToastVariant.success:
        accentColor = colors.success;
        containerColor = colors.successContainer;
        iconData = Icons.check_circle_rounded;
        break;
      case ToastVariant.error:
        accentColor = colors.danger;
        containerColor = colors.dangerContainer;
        iconData = Icons.error_outline_rounded;
        break;
      case ToastVariant.warning:
        accentColor = colors.warning;
        containerColor = colors.warningContainer;
        iconData = Icons.warning_amber_rounded;
        break;
      case ToastVariant.info:
        accentColor = colors.info;
        containerColor = colors.infoContainer;
        iconData = Icons.info_outline_rounded;
        break;
    }

    final topInset = MediaQuery.of(context).padding.top;

    return Positioned(
      top: topInset + 12,
      left: 16,
      right: 16,
      child: Material(
        type: MaterialType.transparency,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: GestureDetector(
              onTap: _handleDismiss,
              onVerticalDragUpdate: (details) {
                if (details.primaryDelta != null &&
                    details.primaryDelta! < -4) {
                  _handleDismiss();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: colors.scrim.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icon Badge
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: containerColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(iconData, color: accentColor, size: 20),
                    ),
                    const SizedBox(width: 12),

                    // Title & Message Content
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.message,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textSecondary,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.actionLabel != null &&
                        widget.onAction != null) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () {
                          final cb = widget.onAction!;
                          widget.onDismiss();
                          cb();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: accentColor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(
                          widget.actionLabel!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),

                    // Close Button
                    InkWell(
                      onTap: _handleDismiss,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
