import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// A brand-standard, keyboard-aware Floating Action Button.
///
/// Features:
/// - Automatically scales down (`scale: 0.0`) when the virtual keyboard is visible.
/// - Respects [isVisible] to cleanly eliminate duplicate actions on empty states.
/// - Supports both extended (icon + label) and collapsed (icon only) states with smooth animation.
/// - Consistent Facebook-style rounded styling (16px border radius, elevation: 4).
class AppFloatingActionButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget? icon;
  final String? label;
  final bool isExtended;
  final bool isVisible;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Object? heroTag;
  final String? tooltip;
  final double elevation;

  const AppFloatingActionButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.label,
    this.isExtended = false,
    this.isVisible = true,
    this.backgroundColor,
    this.foregroundColor,
    this.heroTag,
    this.tooltip,
    this.elevation = 4.0,
  });

  /// Convenient constructor for an extended Floating Action Button with both icon and text.
  const AppFloatingActionButton.extended({
    super.key,
    required this.onPressed,
    required this.icon,
    required String this.label,
    this.isExtended = true,
    this.isVisible = true,
    this.backgroundColor,
    this.foregroundColor,
    this.heroTag,
    this.tooltip,
    this.elevation = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final shouldShow = isVisible && !isKeyboardOpen;

    final bg = backgroundColor ?? colors.accent;
    final fg = foregroundColor ?? colors.textOnAccent;

    return AnimatedScale(
      scale: shouldShow ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        height: 52,
        child: isExtended && label != null
            ? FloatingActionButton.extended(
                heroTag: heroTag,
                onPressed: shouldShow ? onPressed : null,
                tooltip: tooltip,
                backgroundColor: bg,
                foregroundColor: fg,
                elevation: elevation,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                icon: icon ?? const SizedBox.shrink(),
                label: Text(
                  label!,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              )
            : FloatingActionButton(
                heroTag: heroTag,
                onPressed: shouldShow ? onPressed : null,
                tooltip: tooltip,
                backgroundColor: bg,
                foregroundColor: fg,
                elevation: elevation,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: icon,
              ),
      ),
    );
  }
}
