import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../network/connectivity/connectivity_monitor.dart';
import '../network/connectivity/connectivity_state.dart';

/// Root-level, solid connectivity banner that integrates seamlessly with the mobile status bar.
///
/// Features:
/// - Paints the mobile status bar with a solid background color matching the OS connectivity state.
/// - Takes dedicated layout height above the screen content and AppBars, strictly preventing any text overlap.
/// - 100% solid, fully opaque background (zero transparency or bleeding through).
/// - Automatically dismisses the "recovered" banner after 3 seconds.
/// - Full RTL/LTR Arabic and English localization with crisp white typography.
/// - Screen-reader announcements via SemanticsService.
class GlobalConnectivityBanner extends StatefulWidget {
  final Widget? child;

  const GlobalConnectivityBanner({super.key, this.child});

  @override
  State<GlobalConnectivityBanner> createState() =>
      _GlobalConnectivityBannerState();
}

class _GlobalConnectivityBannerState extends State<GlobalConnectivityBanner> {
  ConnectivityStatus? _previousStatus;
  bool _showRecovered = false;
  Timer? _dismissTimer;

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  void _handleStatusTransition(
    ConnectivityState state,
    AppLocalizations? l10n,
    TextDirection textDirection,
  ) {
    final currentStatus = state.status;

    if (_previousStatus == null) {
      _previousStatus = currentStatus;
      return;
    }

    final wasDisconnected =
        _previousStatus == ConnectivityStatus.offline ||
        _previousStatus == ConnectivityStatus.reconnecting;
    final isNowOnline = currentStatus == ConnectivityStatus.online;

    if (wasDisconnected && isNowOnline) {
      _dismissTimer?.cancel();
      _showRecovered = true;

      final message = l10n?.connectivityOnline ?? "You're back online.";
      // ignore: deprecated_member_use
      SemanticsService.announce(message, textDirection);

      _dismissTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _showRecovered = false;
          });
        }
      });
    } else if (!isNowOnline) {
      _dismissTimer?.cancel();
      _showRecovered = false;

      if (_previousStatus != currentStatus) {
        final message =
            l10n?.connectivityOffline ??
            "You're offline. Your changes are saved locally.";
        // ignore: deprecated_member_use
        SemanticsService.announce(message, textDirection);
      }
    }

    _previousStatus = currentStatus;
  }

  Color _getSolidBackgroundColor(
    ConnectivityState state,
    bool showRecovered,
    bool isDark,
  ) {
    if (showRecovered) {
      return isDark
          ? const Color(0xFF047857)
          : const Color(0xFF059669); // Emerald
    }
    if (state.isOffline) {
      return isDark
          ? const Color(0xFFB45309)
          : const Color(0xFFD97706); // Amber
    }
    if (state.isReconnecting) {
      return isDark
          ? const Color(0xFF1D4ED8)
          : const Color(0xFF2563EB); // Royal Blue
    }
    return Colors.transparent;
  }

  Widget _buildBannerContent({
    required BuildContext context,
    required double topPadding,
    required Color solidBg,
    required IconData icon,
    required String text,
    required bool showSpinner,
  }) {
    return Container(
      width: double.infinity,
      color: solidBg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Mobile Status Bar Background Fill
          SizedBox(height: topPadding),

          // 2. Banner Message Strip (38.0px height)
          SizedBox(
            height: 38.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (showSpinner) ...[
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else ...[
                    Icon(icon, size: 16, color: Colors.white),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monitor = context.watch<ConnectivityMonitor?>();

    if (monitor == null) {
      return widget.child ?? const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final textDirection = Directionality.of(context);
    final state = monitor.state;

    _handleStatusTransition(state, l10n, textDirection);

    final isOffline = monitor.isOffline;
    final isReconnecting = monitor.isReconnecting;
    final isVisible = isOffline || isReconnecting || _showRecovered;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final solidBg = _getSolidBackgroundColor(state, _showRecovered, isDark);

    IconData icon;
    String text;
    bool showSpinner = false;

    if (isOffline) {
      icon = Icons.wifi_off_rounded;
      text =
          l10n?.connectivityOffline ??
          "You're offline. Your changes are saved locally.";
    } else if (isReconnecting) {
      icon = Icons.sync_rounded;
      text = l10n?.connectivityReconnecting ?? 'Reconnecting to network...';
      showSpinner = true;
    } else if (_showRecovered) {
      icon = Icons.check_circle_rounded;
      text = l10n?.connectivityOnline ?? "You're back online.";
    } else {
      icon = Icons.info_outline_rounded;
      text = '';
    }

    final topPadding = MediaQuery.of(context).padding.top;

    final overlayStyle = isVisible
        ? SystemUiOverlayStyle(
            statusBarColor: solidBg,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          )
        : SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          );

    final bannerContent = _buildBannerContent(
      context: context,
      topPadding: topPadding,
      solidBg: solidBg,
      icon: icon,
      text: text,
      showSpinner: showSpinner,
    );

    // If used as a layout wrapper (e.g. in app.dart builder)
    if (widget.child != null) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                height: isVisible ? topPadding + 38.0 : 0.0,
                width: double.infinity,
                color: isVisible ? solidBg : Colors.transparent,
                child: isVisible ? bannerContent : const SizedBox.shrink(),
              ),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: isVisible,
                  child: widget.child!,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Standalone widget (for isolated tests)
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: isVisible ? bannerContent : const SizedBox.shrink(),
        ),
      ),
    );
  }
}
