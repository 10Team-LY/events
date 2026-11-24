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
/// Sizing Standard:
/// - **40dp visual circular surface** with subtle theme-adaptive background
/// - **Minimum 48dp tap target** for accessibility and touch compliance
/// - Centered 16dp chevron
/// - Smooth ink ripple feedback and localized tooltip
/// - Safe [Navigator.canPop] guard
class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color? color;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? margin;
  final bool flipInRtl;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.backgroundColor,
    this.margin,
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
    // In LTR (English): points LEFT (<) via [Icons.arrow_back_ios_new_rounded].
    // In RTL (Arabic): points RIGHT (>) via [Icons.arrow_forward_ios_rounded].
    final IconData backIcon = (isRtl && flipInRtl)
        ? Icons.arrow_forward_ios_rounded
        : Icons.arrow_back_ios_new_rounded;

    final Widget iconWidget = Icon(
      backIcon,
      size: 16,
      color: color ?? defaultColor,
    );

    return Semantics(
      button: true,
      label: tooltip,
      child: Padding(
        padding: margin ?? EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 48,
            minHeight: 48,
          ),
          child: Center(
            child: SizedBox(
              width: 40,
              height: 40,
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
                      child: iconWidget,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
