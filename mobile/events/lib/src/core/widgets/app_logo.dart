import 'package:flutter/material.dart';
import '../theme/app_typography.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final Color? textColor;

  const AppLogo({super.key, this.size = 28, this.textColor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final effectiveTextColor = textColor ?? colorScheme.onSurface;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          Icons.event_available_rounded,
          color: colorScheme.primary,
          size: size,
        ),
        const SizedBox(width: 8),
        Text(
          'GuestFlow',
          style: AppTypography.headlineLg.copyWith(
            fontSize: size,
            color: effectiveTextColor,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
