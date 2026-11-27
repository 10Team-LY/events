import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import 'wave_curve_painter.dart';

/// Reusable Hub Tile widget matching the Facebook dark mode design system.
/// Features:
/// - Distinct color identity and static wave accent.
/// - Prominent primary KPI (number + label).
/// - Dynamic secondary status badge (e.g. countdown or warning chip).
/// - Micro-scale pressed interaction (0.98) with haptic feedback.
class HubTile extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final String kpiValue;
  final String kpiLabel;
  final Widget? statusBadge;
  final double wavePhase;
  final VoidCallback? onTap;

  const HubTile({
    super.key,
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.kpiValue,
    required this.kpiLabel,
    this.statusBadge,
    this.wavePhase = 0.0,
    this.onTap,
  });

  @override
  State<HubTile> createState() => _HubTileState();
}

class _HubTileState extends State<HubTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return AnimatedScale(
      scale: _isPressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: GestureDetector(
        onTapDown: (_) {
          setState(() => _isPressed = true);
          HapticFeedback.selectionClick();
        },
        onTapUp: (_) {
          setState(() => _isPressed = false);
        },
        onTapCancel: () {
          setState(() => _isPressed = false);
        },
        onTap: widget.onTap != null
            ? () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              }
            : null,
        child: Container(
          height: 118,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.accentColor.withValues(alpha: isDark ? 0.28 : 0.18),
              width: 1,
            ),
            gradient: LinearGradient(
              colors: [
                widget.accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
                cardBg.withValues(alpha: 0.95),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              // 1. Static decorative bottom wave (anchored strictly to bottom)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 48,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: WaveCurvePainter(
                      color: widget.accentColor,
                      phase: widget.wavePhase,
                      isRtl: isRtl,
                    ),
                  ),
                ),
              ),

              // 2. Tile Content
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Header Row: Icon + Title + Arrow
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: widget.accentColor.withValues(
                              alpha: isDark ? 0.20 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            widget.icon,
                            color: widget.accentColor,
                            size: 15,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.title,
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.arrow_outward_rounded,
                          size: 14,
                          color: textSecondary.withValues(alpha: 0.6),
                        ),
                      ],
                    ),

                    // Primary KPI: Number + label
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          widget.kpiValue,
                          style: TextStyle(
                            color: widget.accentColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            widget.kpiLabel,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    // Secondary Status Badge / Countdown Chip
                    if (widget.statusBadge != null)
                      widget.statusBadge!
                    else
                      const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
