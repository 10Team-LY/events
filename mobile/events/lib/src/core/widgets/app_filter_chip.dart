import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// A global, YouTube-style filter chip with high-contrast inverted active states.
///
/// **Design System (YouTube Inspired):**
/// - **Light Mode:**
///   - Unselected: Soft neutral grey (`#F2F2F2`), dark text (`#0F0F0F`), borderless.
///   - Selected: High-contrast solid black (`#0F0F0F`), white text (`#FFFFFF`), bold (`FontWeight.w600`).
/// - **Dark Mode:**
///   - Unselected: Translucent dark grey (`#272727`), light text (`#F1F1F1`), borderless.
///   - Selected: High-contrast solid white (`#F1F1F1`), dark text (`#0F0F0F`), bold (`FontWeight.w600`).
class AppFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget? avatar;
  final IconData? icon;
  final Widget? trailing;
  final int? count;
  final bool isAction;
  final BorderRadius? borderRadius;
  final double height;
  final Color? activeBackgroundColor;
  final Color? activeTextColor;

  const AppFilterChip({
    super.key,
    required this.label,
    this.isSelected = false,
    this.onTap,
    this.avatar,
    this.icon,
    this.trailing,
    this.count,
    this.isAction = false,
    this.borderRadius,
    this.height = 34.0,
    this.activeBackgroundColor,
    this.activeTextColor,
  });

  /// Factory for an action pill (e.g. "+ Add Group", "Explore", etc.)
  const factory AppFilterChip.action({
    Key? key,
    required String label,
    IconData? icon,
    Widget? avatar,
    Widget? trailing,
    VoidCallback? onTap,
    BorderRadius? borderRadius,
    double height,
  }) = _AppActionFilterChip;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(8.0);

    // YouTube Monochrome Colors
    final Color defaultBgColor;
    final Color defaultTextColor;

    if (isSelected) {
      defaultBgColor =
          activeBackgroundColor ??
          (isDark ? const Color(0xFFF1F1F1) : const Color(0xFF0F0F0F));
      defaultTextColor =
          activeTextColor ??
          (isDark ? const Color(0xFF0F0F0F) : const Color(0xFFFFFFFF));
    } else {
      defaultBgColor = isDark
          ? const Color(0xFF272727)
          : const Color(0xFFF2F2F2);
      defaultTextColor = isDark
          ? AppColors.darkTextPrimary
          : const Color(0xFF0F0F0F);
    }

    final displayText = count != null ? '$label ($count)' : label;

    return Semantics(
      button: true,
      selected: isSelected,
      label: displayText,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            constraints: BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: defaultBgColor,
              borderRadius: radius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (avatar != null) ...[
                  avatar!,
                  const SizedBox(width: 6),
                ] else if (icon != null) ...[
                  Icon(icon, size: 16, color: defaultTextColor),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    displayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: defaultTextColor,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 6), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppActionFilterChip extends AppFilterChip {
  const _AppActionFilterChip({
    super.key,
    required super.label,
    super.icon,
    super.avatar,
    super.trailing,
    super.onTap,
    super.borderRadius,
    super.height = 34.0,
  }) : super(isSelected: false, isAction: true);
}

/// A horizontally scrolling bar for hosting [AppFilterChip]s with consistent padding and spacing.
class AppFilterBar extends StatelessWidget {
  final List<Widget> children;
  final double height;
  final EdgeInsetsGeometry padding;
  final double spacing;

  const AppFilterBar({
    super.key,
    required this.children,
    this.height = 48.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    this.spacing = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        padding: padding,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemCount: children.length,
        separatorBuilder: (_, _) => SizedBox(width: spacing),
        itemBuilder: (context, index) => Center(child: children[index]),
      ),
    );
  }
}
