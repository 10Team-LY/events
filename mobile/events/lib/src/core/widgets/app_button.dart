import 'package:flutter/material.dart';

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
    this.height = 54.0, // Matches the height in the screenshot
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDisabled = onPressed == null || isLoading;

    // Radius: 14px matches the button in the screenshot (matching the fields)
    final double effectiveRadius = borderRadius ?? 14.0;
    final radius = BorderRadius.circular(effectiveRadius);

    // Dynamic Colors
    final Color backgroundColor = _getBackgroundColor(colorScheme);
    final Color foregroundColor = _getForegroundColor(colorScheme);
    final BorderSide borderSide = _getBorderSide(colorScheme);

    // Colored ambient glow shadow matching the design
    final List<BoxShadow> buttonShadow =
        (!isDisabled && variant == AppButtonVariant.primary)
        ? [
            BoxShadow(
              color: const Color(
                0xFF7C3AED,
              ).withValues(alpha: 0.38), // Brand purple glow
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: 0,
            ),
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.18),
              blurRadius: 6,
              offset: const Offset(0, 2),
              spreadRadius: 0,
            ),
          ]
        : (!isDisabled && variant == AppButtonVariant.destructive)
        ? [
            BoxShadow(
              color: colorScheme.error.withValues(alpha: 0.30),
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
                    fontWeight: FontWeight.w600, // Clean semi-bold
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
          disabledBackgroundColor: _getDisabledBackgroundColor(colorScheme),
          disabledForegroundColor: colorScheme.outlineVariant,
          elevation: 0, // Handled cleanly by BoxDecoration shadow
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius, side: borderSide),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          minimumSize: Size(isFullWidth ? double.infinity : 0, height),
        ),
        child: buttonContent,
      ),
    );
  }

  Color _getBackgroundColor(ColorScheme colorScheme) {
    switch (variant) {
      case AppButtonVariant.primary:
        return const Color(0xFF7C3AED); // Evento vibrant violet
      case AppButtonVariant.secondary:
        return Colors.transparent;
      case AppButtonVariant.destructive:
        return colorScheme.error;
    }
  }

  Color _getForegroundColor(ColorScheme colorScheme) {
    switch (variant) {
      case AppButtonVariant.primary:
        return Colors.white;
      case AppButtonVariant.secondary:
        return const Color(0xFF7C3AED);
      case AppButtonVariant.destructive:
        return colorScheme.onError;
    }
  }

  BorderSide _getBorderSide(ColorScheme colorScheme) {
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.destructive:
        return BorderSide.none;
      case AppButtonVariant.secondary:
        return const BorderSide(color: Color(0xFF7C3AED), width: 1.5);
    }
  }

  Color _getDisabledBackgroundColor(ColorScheme colorScheme) {
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.destructive:
        return const Color(0xFFE2E8F0); // Subtle soft gray disabled surface
      case AppButtonVariant.secondary:
        return Colors.transparent;
    }
  }
}
