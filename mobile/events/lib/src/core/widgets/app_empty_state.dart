import 'package:material_ui/material_ui.dart';
import 'app_button.dart';

/// A standardized, reusable empty state widget following Facebook dark mode aesthetics.
/// Used whenever a list or dashboard has zero items (e.g. no events, no guests, no tasks).
///
/// Features:
/// - Distinctive soft circular glow around the icon
/// - Bold title and readable description
/// - Primary action button (e.g. "Create First Event") to immediately onboard the user
/// - Optional secondary action button
class AppEmptyState extends StatelessWidget {
  /// The icon representing the empty entity (e.g. [Icons.event_available_rounded]).
  final IconData icon;

  /// Primary headline (e.g. "No Events Yet").
  final String title;

  /// Explanatory guidance text for the user.
  final String description;

  /// Label for the primary CTA button (e.g. "Create First Event").
  final String? actionLabel;

  /// Icon for the primary CTA button.
  final IconData? actionIcon;

  /// Callback when the primary CTA button is pressed.
  final VoidCallback? onAction;

  /// Optional secondary button label.
  final String? secondaryActionLabel;

  /// Optional callback for secondary action.
  final VoidCallback? onSecondaryAction;

  /// Custom padding for the empty state.
  final EdgeInsetsGeometry padding;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.padding = const EdgeInsets.all(32.0),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    const brandPurple = Color(0xFF8B6BF7);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isVeryConstrained =
            constraints.maxHeight < 250 && constraints.maxHeight > 0;
        final effectivePadding = isVeryConstrained
            ? const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0)
            : padding;
        final iconBoxSize = isVeryConstrained ? 48.0 : 88.0;
        final iconGlyphSize = isVeryConstrained ? 24.0 : 42.0;
        final topSpacing = isVeryConstrained ? 8.0 : 20.0;
        final descSpacing = isVeryConstrained ? 4.0 : 8.0;
        final btnSpacing = isVeryConstrained ? 10.0 : 24.0;

        return Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Padding(
              padding: effectivePadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Soft gradient icon badge
                  Container(
                    width: iconBoxSize,
                    height: iconBoxSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: brandPurple.withValues(
                        alpha: isDark ? 0.15 : 0.10,
                      ),
                      border: Border.all(
                        color: brandPurple.withValues(
                          alpha: isDark ? 0.35 : 0.25,
                        ),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        icon,
                        size: iconGlyphSize,
                        color: brandPurple,
                      ),
                    ),
                  ),
                  SizedBox(height: topSpacing),

                  // Title
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: isVeryConstrained ? 15 : 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: descSpacing),

                  // Description
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: isVeryConstrained ? 12 : 13,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SizedBox(height: btnSpacing),

                  // Primary action button
                  if (actionLabel != null && onAction != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: AppButton(
                        label: actionLabel!,
                        icon: actionIcon ?? Icons.add_rounded,
                        height: isVeryConstrained ? 40 : 48,
                        onPressed: onAction,
                      ),
                    ),

                  // Secondary action button
                  if (secondaryActionLabel != null &&
                      onSecondaryAction != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onSecondaryAction,
                      child: Text(
                        secondaryActionLabel!,
                        style: TextStyle(
                          color: brandPurple,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
