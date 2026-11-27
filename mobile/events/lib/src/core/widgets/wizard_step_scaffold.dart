import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_back_button.dart';
import 'app_button.dart';
import 'app_logo.dart';
import 'app_progress_bar.dart';

/// Reusable wizard step scaffold for multi-step creation flows (onboarding, event creation wizard, etc.).
/// Provides a consistent step header, progress indicator, elevated card body, primary action,
/// optional skip button, and optional "Save draft and exit" action.
class WizardStepScaffold extends StatelessWidget {
  final int currentStep; // 0-indexed
  final int totalSteps;
  final String title;
  final String subtitle;
  final Widget content;
  final String primaryButtonLabel;
  final VoidCallback? onPrimaryPressed;
  final bool isPrimaryLoading;
  final bool isPrimaryDisabled;
  final bool isSkippable;
  final String? skipButtonLabel;
  final VoidCallback? onSkipPressed;
  final VoidCallback? onBackPressed;
  final String? saveDraftLabel;
  final VoidCallback? onSaveDraftAndExit;
  final Widget? trailingHeaderAction;

  const WizardStepScaffold({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.primaryButtonLabel,
    this.onPrimaryPressed,
    this.isPrimaryLoading = false,
    this.isPrimaryDisabled = false,
    this.isSkippable = false,
    this.skipButtonLabel,
    this.onSkipPressed,
    this.onBackPressed,
    this.saveDraftLabel,
    this.onSaveDraftAndExit,
    this.trailingHeaderAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: onBackPressed != null
            ? AppBackButton(onPressed: onBackPressed)
            : const SizedBox.shrink(),
        title: const AppLogo(size: 24),
        centerTitle: true,
        actions: [
          if (trailingHeaderAction != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8.0),
              child: trailingHeaderAction!,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            // Step counter
            Text(
              isRtl
                  ? 'الخطوة ${currentStep + 1} من $totalSteps'
                  : 'Step ${currentStep + 1} of $totalSteps',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            // Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.mobileHorizontalMargin,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: AppProgressBar(
                    totalSteps: totalSteps,
                    currentStep: currentStep,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Card Body
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.mobileHorizontalMargin,
                    vertical: 12.0,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 520),
                    padding: const EdgeInsets.all(24.0),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20.0),
                      border: Border.all(color: colors.border, width: 1.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha:
                                Theme.of(context).brightness == Brightness.dark
                                ? 0.35
                                : 0.05,
                          ),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: AppTypography.headlineMd.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: AppTypography.bodyMd.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        content,

                        // Primary Action Button
                        if (primaryButtonLabel.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          AppButton(
                            label: primaryButtonLabel,
                            isLoading: isPrimaryLoading,
                            onPressed: isPrimaryDisabled
                                ? null
                                : onPrimaryPressed,
                          ),
                        ],

                        // Skip button
                        if (isSkippable && onSkipPressed != null) ...[
                          const SizedBox(height: 10),
                          Center(
                            child: TextButton(
                              onPressed: isPrimaryLoading
                                  ? null
                                  : onSkipPressed,
                              child: Text(
                                skipButtonLabel ??
                                    (isRtl ? 'تخطي الآن' : 'Skip for now'),
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],

                        // Save draft and exit button
                        if (onSaveDraftAndExit != null) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed: isPrimaryLoading
                                  ? null
                                  : onSaveDraftAndExit,
                              child: Text(
                                saveDraftLabel ??
                                    (isRtl
                                        ? 'حفظ كمسودة وخروج'
                                        : 'Save draft and exit'),
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
