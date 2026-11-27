import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../constants/app_navigation_constants.dart';
import '../layout/shell_insets.dart';

/// A [FloatingActionButtonLocation] that is strictly positioned on the physical
/// right side of the screen regardless of the current text direction (LTR or RTL),
/// dynamically adjusting for bottom safe-area insets on real physical mobile devices.
class AlwaysRightFloatFabLocation extends FloatingActionButtonLocation {
  const AlwaysRightFloatFabLocation({
    this.bottomPadding,
    this.shellClearance,
    this.offsetY = 0.0,
    this.offsetX = 16.0,
    this.respectBottomNav = true,
  });

  /// Factory constructor that extracts the accurate bottom viewPadding from [BuildContext].
  /// This ensures nested Scaffolds (whose [ScaffoldPrelayoutGeometry.minViewPadding] may be 0)
  /// accurately elevate above the floating bottom navigation bar on all devices.
  factory AlwaysRightFloatFabLocation.of(
    BuildContext context, {
    double offsetY = 0.0,
    double offsetX = 16.0,
    bool respectBottomNav = true,
  }) {
    final shell = ShellInsets.maybeOf(context);
    final media = MediaQuery.maybeOf(context);
    final bottomInset = media != null
        ? math.max(media.viewPadding.bottom, media.padding.bottom)
        : null;
    return AlwaysRightFloatFabLocation(
      bottomPadding: bottomInset,
      shellClearance: (respectBottomNav && shell != null)
          ? shell.navClearance
          : null,
      offsetY: offsetY,
      offsetX: offsetX,
      respectBottomNav: respectBottomNav,
    );
  }

  /// Optional physical device bottom safe-area padding.
  /// When omitted, falls back to [scaffoldGeometry.minViewPadding.bottom].
  final double? bottomPadding;

  /// Optional shell nav clearance derived directly from [ShellInsets].
  final double? shellClearance;

  /// Additional vertical offset from the baseline (defaults to 0.0).
  final double offsetY;

  /// Horizontal margin from the right edge (defaults to 16.0).
  final double offsetX;

  /// Whether this FAB floats above the platform floating bottom navigation bar.
  /// When true, dynamically accounts for physical device bottom safe-area insets
  /// (gesture pills / 3-button bars) + total floating nav bar height + spacing.
  final bool respectBottomNav;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX =
        scaffoldGeometry.scaffoldSize.width -
        scaffoldGeometry.floatingActionButtonSize.width -
        offsetX;

    final double resolvedBottomSafeArea =
        bottomPadding ?? scaffoldGeometry.minViewPadding.bottom;

    final double baseBottomOffset;
    if (shellClearance != null) {
      baseBottomOffset = shellClearance! + offsetY;
    } else if (!respectBottomNav) {
      baseBottomOffset =
          resolvedBottomSafeArea + AppNavigationConstants.fabSpacing + offsetY;
    } else {
      // If resolvedBottomSafeArea >= barHeight (68.0), it already includes the custom bottom navbar
      // height from Flutter's parent ScaffoldLayout (totalNavBarHeight + systemInset).
      // We only add fabSpacing (16px) to position the FAB immediately above the navbar pill.
      if (resolvedBottomSafeArea >= AppNavigationConstants.barHeight) {
        baseBottomOffset =
            resolvedBottomSafeArea +
            AppNavigationConstants.fabSpacing +
            offsetY;
      } else {
        baseBottomOffset =
            resolvedBottomSafeArea +
            AppNavigationConstants.totalNavBarHeight +
            AppNavigationConstants.fabSpacing +
            offsetY;
      }
    }

    final double fabY =
        scaffoldGeometry.scaffoldSize.height -
        scaffoldGeometry.floatingActionButtonSize.height -
        baseBottomOffset;

    return Offset(fabX, fabY);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AlwaysRightFloatFabLocation &&
          runtimeType == other.runtimeType &&
          bottomPadding == other.bottomPadding &&
          shellClearance == other.shellClearance &&
          offsetY == other.offsetY &&
          offsetX == other.offsetX &&
          respectBottomNav == other.respectBottomNav;

  @override
  int get hashCode => Object.hash(
    bottomPadding,
    shellClearance,
    offsetY,
    offsetX,
    respectBottomNav,
  );
}
