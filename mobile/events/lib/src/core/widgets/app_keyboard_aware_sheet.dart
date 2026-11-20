import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A universal, responsive, keyboard-aware bottom sheet container.
///
/// Ensures bottom sheets across the application automatically:
/// 1. React smoothly to the virtual software keyboard via [AnimatedPadding] consuming [MediaQuery.viewInsetsOf(context).bottom].
/// 2. Provide a three-tier layout:
///    - **Fixed Header:** Drag handle, title, optional subtitle, and close button.
///    - **Scrollable Viewport:** Form inputs and scrollable content (constrained and scrollable).
///    - **Fixed Action Footer:** Action buttons that remain pinned above the virtual keyboard and respect bottom safe areas.
/// 3. Prevent [RenderFlex] overflows and keyboard obscuring action buttons.
class AppKeyboardAwareSheet extends StatelessWidget {
  /// Optional title displayed in the header.
  final String? title;

  /// Optional subtitle or helper text.
  final String? subtitle;

  /// Optional custom header widget. If provided, replaces the default title row.
  final Widget? header;

  /// Main body content (e.g. form fields, list views).
  final Widget content;

  /// Optional fixed footer widget (e.g. action buttons).
  /// Pinned above the virtual keyboard when open, and respects [SafeArea] when closed.
  final Widget? footer;

  /// Maximum viewport height ratio (defaults to 0.90 of screen height).
  final double maxHeightRatio;

  /// Top border radius (defaults to 24.0).
  final double topRadius;

  /// Custom background color. If null, defaults to [AppColors.surface].
  final Color? backgroundColor;

  /// Whether to display the top drag handle pill (defaults to true).
  final bool showDragHandle;

  /// Whether to display the close button in the header (defaults to true).
  final bool showCloseButton;

  /// Callback when the close button is tapped. Defaults to `Navigator.of(context).pop()`.
  final VoidCallback? onClose;

  const AppKeyboardAwareSheet({
    super.key,
    this.title,
    this.subtitle,
    this.header,
    required this.content,
    this.footer,
    this.maxHeightRatio = 0.90,
    this.topRadius = 24.0,
    this.backgroundColor,
    this.showDragHandle = true,
    this.showCloseButton = true,
    this.onClose,
  });

  /// Displays a modal bottom sheet with keyboard-awareness settings pre-configured.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget Function(BuildContext) builder,
    bool isDismissible = true,
    bool enableDrag = true,
    RouteSettings? routeSettings,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      routeSettings: routeSettings,
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    final sheetBg = backgroundColor ?? colors.surface;
    final borderCol = colors.border;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: screenHeight * maxHeightRatio,
        ),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(topRadius)),
          boxShadow: [
            BoxShadow(
              color: colors.scrim.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Drag Handle
            if (showDragHandle)
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  decoration: BoxDecoration(
                    color: borderCol,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

            // 2. Fixed Header
            if (header != null)
              header!
            else if (title != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title!,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (showCloseButton)
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: onClose ?? () => Navigator.of(context).pop(),
                        color: textSecondary,
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: borderCol),
            ],

            // 3. Scrollable Viewport / Content
            Flexible(
              child: content,
            ),

            // 4. Fixed Action Footer (Anchored above keyboard & respecting SafeArea)
            if (footer != null) ...[
              Container(
                decoration: BoxDecoration(
                  color: sheetBg,
                  border: Border(
                    top: BorderSide(color: borderCol, width: 1.0),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  bottom: keyboardInset == 0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: footer!,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
