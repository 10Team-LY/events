import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// A standardized Pull-to-Refresh wrapper designed for Facebook-style
/// dynamic feeds and list screens across the GuestFlow mobile app.
///
/// Features:
/// - Brand purple progress indicator ([Color(0xFF8B6BF7)])
/// - Adaptive surface background ([Color(0xFF242526)] dark / white light)
/// - Haptic feedback on pull trigger
/// - Optional [wrapWithScrollable] ensuring drag-to-refresh functions on empty states
class AppPullToRefresh extends StatelessWidget {
  /// The asynchronous callback invoked when the user pulls down to refresh.
  final Future<void> Function() onRefresh;

  /// The child widget. If not already scrollable and [wrapWithScrollable] is true,
  /// it will be wrapped in a [SingleChildScrollView] with [AlwaysScrollableScrollPhysics].
  final Widget child;

  /// Custom color for the spinner. Defaults to brand purple (#8B6BF7).
  final Color? color;

  /// Custom background color for the circular badge. Defaults to theme surface.
  final Color? backgroundColor;

  /// If true, ensures the content is wrapped in a scroll view with
  /// [AlwaysScrollableScrollPhysics] so pull-to-refresh operates even when
  /// content does not overflow or is an empty state. Defaults to false.
  final bool wrapWithScrollable;

  /// The vertical distance the indicator moves from top edge. Defaults to 40.0.
  final double displacement;

  const AppPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
    this.backgroundColor,
    this.wrapWithScrollable = false,
    this.displacement = 40.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultIndicatorBg = isDark ? const Color(0xFF242526) : Colors.white;
    const defaultBrandPurple = Color(0xFF8B6BF7);

    Widget content = child;

    if (wrapWithScrollable) {
      content = LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
                minWidth: constraints.maxWidth,
              ),
              child: child,
            ),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        HapticFeedback.lightImpact();
        await onRefresh();
      },
      color: color ?? defaultBrandPurple,
      backgroundColor: backgroundColor ?? defaultIndicatorBg,
      displacement: displacement,
      strokeWidth: 2.5,
      child: content,
    );
  }
}
