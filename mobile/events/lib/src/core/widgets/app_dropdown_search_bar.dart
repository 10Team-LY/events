import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable animated dropdown search bar that smoothly slides down from the top.
///
/// Features:
/// - Smooth 300ms [Curves.easeOutCubic] slide-down entrance and exit.
/// - Adaptive Facebook dark mode / light mode card surface with subtle elevation shadow.
/// - Search input with clear button and collapse action button.
/// - Optional [bottomChild] for filter chips or secondary controls.
class AppDropdownSearchBar extends StatelessWidget {
  const AppDropdownSearchBar({
    super.key,
    required this.isOpen,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    required this.onCollapse,
    this.accentColor,
    this.bottomChild,
  });

  /// Whether the search bar dropdown is currently visible and expanded.
  final bool isOpen;

  /// Text controller managing the search query.
  final TextEditingController controller;

  /// Focus node for auto-focusing keyboard on expansion.
  final FocusNode focusNode;

  /// Localized placeholder text for the search field.
  final String hintText;

  /// Callback fired when search query changes.
  final ValueChanged<String> onChanged;

  /// Callback fired when clear button is tapped.
  final VoidCallback onClear;

  /// Callback fired when collapse button is tapped.
  final VoidCallback onCollapse;

  /// Brand accent color for search icon (defaults to purple/indigo).
  final Color? accentColor;

  /// Optional widget displayed beneath the search field (e.g. status filter chips).
  final Widget? bottomChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final activeAccent = accentColor ?? const Color(0xFF8B6BF7);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      top: isOpen ? 0 : -360,
      left: 0,
      right: 0,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderCol),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Search Input Row
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: activeAccent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onChanged: onChanged,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: hintText,
                        hintStyle: TextStyle(fontSize: 12.5, color: textSecondary),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  if (controller.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      color: textSecondary,
                      onPressed: onClear,
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                    color: textSecondary,
                    onPressed: onCollapse,
                  ),
                ],
              ),
            ),
            if (bottomChild != null) ...[
              const Divider(height: 1),
              bottomChild!,
            ],
          ],
        ),
      ),
    );
  }
}

