import 'package:flutter/material.dart';

class AppStackedBar extends StatelessWidget {
  final int confirmed;
  final int declined;
  final int pending;
  final double height;
  final double borderRadius;
  final bool showLegend;
  final Color confirmedColor;
  final Color declinedColor;
  final Color pendingColor;

  const AppStackedBar({
    super.key,
    required this.confirmed,
    required this.declined,
    required this.pending,
    this.height = 6.0,
    this.borderRadius = 3.0,
    this.showLegend = true,
    this.confirmedColor = const Color(0xFF10B981), // Emerald green
    this.declinedColor = const Color(0xFFEF4444),  // Red
    this.pendingColor = const Color(0xFF94A3B8),   // Slate
  });

  @override
  Widget build(BuildContext context) {
    final total = confirmed + declined + pending;
    if (total == 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textSecondary = isDark ? const Color(0xFFB0B3B8) : const Color(0xFF65676B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                if (confirmed > 0)
                  Expanded(
                    flex: confirmed,
                    child: Container(color: confirmedColor),
                  ),
                if (declined > 0)
                  Expanded(
                    flex: declined,
                    child: Container(color: declinedColor),
                  ),
                if (pending > 0)
                  Expanded(
                    flex: pending,
                    child: Container(color: pendingColor),
                  ),
              ],
            ),
          ),
        ),
        if (showLegend) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              _buildLegendDot(confirmedColor, confirmed, textSecondary),
              const SizedBox(width: 12),
              _buildLegendDot(declinedColor, declined, textSecondary),
              const SizedBox(width: 12),
              _buildLegendDot(pendingColor, pending, textSecondary),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildLegendDot(Color color, int count, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

