import 'package:flutter/material.dart';

/// Single source of truth for shell layout insets and safe scroll margins.
///
/// Ensures content scrolls UNDER the frosted bottom navigation bar, while
/// guaranteeing that the lowest scrolled items clear the navigation bar
/// and Floating Action Button (FAB) by at least 16 logical pixels.
@immutable
class ShellInsetsData {
  /// The measured height of the custom navigation bar pill.
  final double navHeight;

  /// The bottom margin of the floating navigation bar pill (default 8.0).
  final double navBottomMargin;

  /// System bottom inset (gesture bar or 3-button navigation safe area).
  final double safeBottom;

  /// Height clearance needed for a Floating Action Button when visible (56.0).
  final double fabClearance;

  /// Whether a Floating Action Button is currently visible on this tab screen.
  final bool fabVisible;

  const ShellInsetsData({
    this.navHeight = 68.0,
    this.navBottomMargin = 8.0,
    this.safeBottom = 0.0,
    this.fabClearance = 56.0,
    this.fabVisible = false,
  });

  /// Total bottom inset required so that the lowest scrolled item sits 16dp
  /// clear above the top of the nav (and above the FAB when it is shown).
  double get bottomInset =>
      navHeight +
      navBottomMargin +
      safeBottom +
      (fabVisible ? fabClearance : 0.0) +
      16.0;

  /// Pure nav clearance without FAB (for positioning FAB itself immediately
  /// above the nav bar pill with 16dp spacing).
  double get navClearance => navHeight + navBottomMargin + safeBottom + 16.0;

  ShellInsetsData copyWith({
    double? navHeight,
    double? navBottomMargin,
    double? safeBottom,
    double? fabClearance,
    bool? fabVisible,
  }) {
    return ShellInsetsData(
      navHeight: navHeight ?? this.navHeight,
      navBottomMargin: navBottomMargin ?? this.navBottomMargin,
      safeBottom: safeBottom ?? this.safeBottom,
      fabClearance: fabClearance ?? this.fabClearance,
      fabVisible: fabVisible ?? this.fabVisible,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShellInsetsData &&
          runtimeType == other.runtimeType &&
          navHeight == other.navHeight &&
          navBottomMargin == other.navBottomMargin &&
          safeBottom == other.safeBottom &&
          fabClearance == other.fabClearance &&
          fabVisible == other.fabVisible;

  @override
  int get hashCode => Object.hash(
        navHeight,
        navBottomMargin,
        safeBottom,
        fabClearance,
        fabVisible,
      );
}

/// An [InheritedWidget] providing [ShellInsetsData] down the widget tree.
class ShellInsets extends InheritedWidget {
  final ShellInsetsData data;

  const ShellInsets({
    super.key,
    required this.data,
    required super.child,
  });

  /// Obtains the closest [ShellInsetsData] instance from the given context.
  static ShellInsetsData of(BuildContext context) {
    final result = context.dependOnInheritedWidgetOfExactType<ShellInsets>();
    return result?.data ?? const ShellInsetsData();
  }

  /// Obtains the closest [ShellInsetsData] instance, returning null if not found.
  static ShellInsetsData? maybeOf(BuildContext context) {
    final result = context.dependOnInheritedWidgetOfExactType<ShellInsets>();
    return result?.data;
  }

  @override
  bool updateShouldNotify(ShellInsets oldWidget) => data != oldWidget.data;
}

/// Sliver widget that adds a trailing spacer matching [ShellInsetsData.bottomInset].
///
/// Use at the end of every [CustomScrollView] or sliver list in tab screens.
class SliverShellBottomInset extends StatelessWidget {
  final double additionalOffset;

  const SliverShellBottomInset({
    super.key,
    this.additionalOffset = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final insets = ShellInsets.of(context);
    return SliverToBoxAdapter(
      child: SizedBox(height: insets.bottomInset + additionalOffset),
    );
  }
}

/// Box widget that adds trailing height matching [ShellInsetsData.bottomInset].
///
/// Use as the last child of a [ListView] or [SingleChildScrollView].
class ShellScrollPadding extends StatelessWidget {
  final double additionalOffset;

  const ShellScrollPadding({
    super.key,
    this.additionalOffset = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final insets = ShellInsets.of(context);
    return SizedBox(height: insets.bottomInset + additionalOffset);
  }
}

/// Convenience extension on [BuildContext] for accessing [ShellInsetsData].
extension ShellInsetsExtension on BuildContext {
  ShellInsetsData get shellInsets => ShellInsets.of(this);
}
