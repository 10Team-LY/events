import 'package:material_ui/material_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import '../theme/app_typography.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final Color? textColor;
  final bool showBrandIcon;

  const AppLogo({
    super.key,
    this.size = 28,
    this.textColor,
    this.showBrandIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final effectiveTextColor = textColor ?? colorScheme.onSurface;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showBrandIcon)
          ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.24),
            child: Image.asset(
              'assets/icons/app_icon.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          )
        else
          Icon(
            Icons.event_available_rounded,
            color: colorScheme.primary,
            size: size,
          ),
        const SizedBox(width: 8),
        Text(
          AppLocalizations.of(context)?.appTitle ?? 'MARASEM',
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
