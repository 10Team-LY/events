import 'package:flutter/material.dart';

/// A [FloatingActionButtonLocation] that is strictly positioned on the physical
/// right side of the screen regardless of the current text direction (LTR or RTL).
class AlwaysRightFloatFabLocation extends FloatingActionButtonLocation {
  const AlwaysRightFloatFabLocation({
    this.offsetY = 0.0,
    this.offsetX = 16.0,
  });

  /// Additional vertical offset from the bottom (e.g. to clear a bottom navigation bar).
  final double offsetY;

  /// Horizontal margin from the right edge.
  final double offsetX;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX = scaffoldGeometry.scaffoldSize.width -
        scaffoldGeometry.floatingActionButtonSize.width -
        offsetX;
    final double fabY = scaffoldGeometry.scaffoldSize.height -
        scaffoldGeometry.floatingActionButtonSize.height -
        16.0 -
        offsetY;
    return Offset(fabX, fabY);
  }
}

