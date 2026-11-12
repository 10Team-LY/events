import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum AppButtonVariant { primary, secondary, destructive }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final bool isFullWidth;
  final IconData? icon;
  final double? borderRadius;
  final double height;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
    this.isFullWidth = true,
    this.icon,
    this.borderRadius,
    this.height = 54.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bool isDisabled = onPressed == null || isLoading;

    final double effectiveRadius = borderRadius ?? 14.0;
    final radius = BorderRadius.circular(effectiveRadius);

    // Dynamic Colors derived from design tokens
    final Color backgroundColor = _getBackgroundColor(colors);
    final Color foregroundColor = _getForegroundColor(colors);
    final BorderSide borderSide = _getBorderSide(colors);

    // Ambient glow shadow matching design tokens
    final List<BoxShadow> buttonShadow =
        (!isDisabled && variant == AppButtonVariant.primary)
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: 0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: colors.accent.withValues(alpha: 0.18),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                  spreadRadius: 0,
                ),
              ]
            : (!isDisabled && variant == AppButtonVariant.destructive)
                ? [
                    BoxShadow(
                      color: colors.danger.withValues(alpha: 0.30),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [];

    final Widget buttonContent = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: foregroundColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: foregroundColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ).copyWith(color: foregroundColor),
                ),
              ),
            ],
          );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: isFullWidth ? double.infinity : null,
      height: height,
      decoration: BoxDecoration(borderRadius: radius, boxShadow: buttonShadow),
      child: ElevatedButton(
        onPressed: isDisabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          disabledBackgroundColor: _getDisabledBackgroundColor(colors),
          disabledForegroundColor: colors.textDisabled,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius, side: borderSide),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          minimumSize: Size(isFullWidth ? double.infinity : 0, height),
        ),
        child: buttonContent,
      ),
    );
  }

  Color _getBackgroundColor(AppColors colors) {
    switch (variant) {
      case AppButtonVariant.primary:
        return colors.accent;
      case AppButtonVariant.secondary:
        return Colors.transparent;
      case AppButtonVariant.destructive:
        return colors.danger;
    }
  }

  Color _getForegroundColor(AppColors colors) {
    switch (variant) {
      case AppButtonVariant.primary:
        return colors.textOnAccent;
      case AppButtonVariant.secondary:
        return colors.accent;
      case AppButtonVariant.destructive:
        return colors.textOnAccent;
    }
  }

  BorderSide _getBorderSide(AppColors colors) {
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.destructive:
        return BorderSide.none;
      case AppButtonVariant.secondary:
        return BorderSide(color: colors.accent, width: 1.5);
    }
  }

  Color _getDisabledBackgroundColor(AppColors colors) {
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.destructive:
        return colors.surfaceRaised;
      case AppButtonVariant.secondary:
        return Colors.transparent;
    }
  }
}
