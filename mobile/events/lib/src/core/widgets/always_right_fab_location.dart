import 'package:flutter/material.dart';

/// A [FloatingActionButtonLocation] that is strictly positioned on the physical
/// right side of the screen regardless of the current text direction (LTR or RTL),
/// dynamically adjusting for bottom safe-area insets on real physical mobile devices.
class AlwaysRightFloatFabLocation extends FloatingActionButtonLocation {
  const AlwaysRightFloatFabLocation({
    this.offsetY = 0.0,
    this.offsetX = 16.0,
    this.respectBottomNav = true,
  });

  /// Additional vertical offset from the baseline (defaults to 0.0).
  final double offsetY;

  /// Horizontal margin from the right edge (defaults to 16.0).
  final double offsetX;

  /// Whether this FAB floats above the platform floating bottom navigation bar.
  /// When true, dynamically accounts for physical device bottom safe-area insets
  /// (gesture pills / 3-button bars) + floating nav bar height (64 + 8) + 16px margin.
  final bool respectBottomNav;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX = scaffoldGeometry.scaffoldSize.width -
        scaffoldGeometry.floatingActionButtonSize.width -
        offsetX;

    final double bottomSafeArea = scaffoldGeometry.minViewPadding.bottom;

    // Floating nav bar height (64) + bottomMargin (8) + 16px top margin = 88.0
    final double baseBottomOffset = respectBottomNav
        ? (bottomSafeArea + 88.0 + offsetY)
        : (bottomSafeArea + 16.0 + offsetY);

    final double fabY = scaffoldGeometry.scaffoldSize.height -
        scaffoldGeometry.floatingActionButtonSize.height -
        baseBottomOffset;

    return Offset(fabX, fabY);
  }
}
