import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Universal circular back navigation button used across all app screens.
///
/// RTL vs LTR UX Standard:
/// - In **RTL (Arabic)**: Top-right placement (natural eye starting point).
///   The back arrow points to the **RIGHT** (`>` via [Icons.arrow_forward_ios_rounded]).
/// - In **LTR (English)**: Top-left placement.
///   The back arrow points to the **LEFT** (`<` via [Icons.arrow_back_ios_new_rounded]).
///
/// Styling:
/// - 38px circular surface with subtle theme-adaptive background
/// - Centered 16px chevron
/// - Smooth ink ripple feedback and localized tooltip
/// - Safe [Navigator.canPop] guard
class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color? color;
  final Color? backgroundColor;
  final EdgeInsetsGeometry margin;
  final bool flipInRtl;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.backgroundColor,
    this.margin = const EdgeInsets.all(8.0),
    this.flipInRtl = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final defaultBg = colors.surfaceRaised;
    final defaultColor = colors.textPrimary;

    final tooltip = MaterialLocalizations.of(context).backButtonTooltip;

    // RTL vs LTR UX Standard:
    // [Icons.arrow_back_ios_new_rounded] has `matchTextDirection: true`.
    // In LTR (English), Flutter renders it without transform -> points LEFT (<).
    // In RTL (Arabic), Flutter automatically applies horizontal mirror Transform(-1, 1) -> points RIGHT (>).
    // If [flipInRtl] is false, we wrap in LTR directionality to prevent the auto-flip.
    final Widget iconWidget = Icon(
      Icons.arrow_back_ios_new_rounded,
      size: 16,
      color: color ?? defaultColor,
    );

    return Padding(
      padding: margin,
      child: Material(
        color: backgroundColor ?? defaultBg,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed ??
              () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
          child: Tooltip(
            message: tooltip,
            child: Center(
              child: (!flipInRtl && isRtl)
                  ? Directionality(
                      textDirection: TextDirection.ltr,
                      child: iconWidget,
                    )
                  : iconWidget,
            ),
          ),
        ),
      ),
    );
  }
}
