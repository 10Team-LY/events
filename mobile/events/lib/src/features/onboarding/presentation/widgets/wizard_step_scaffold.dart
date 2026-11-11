import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/app_progress_bar.dart';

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
  final VoidCallback? onSkipPressed;
  final VoidCallback? onBackPressed;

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
    this.onSkipPressed,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: onBackPressed != null
            ? AppBackButton(onPressed: onBackPressed)
            : const SizedBox.shrink(),
        title: const AppLogo(size: 24),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            // Step counter
            Text(
              'Step ${currentStep + 1} of $totalSteps',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textPrimary,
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
                  constraints: const BoxConstraints(maxWidth: 480),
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
                    constraints: const BoxConstraints(maxWidth: 480),
                    padding: const EdgeInsets.all(24.0),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20.0),
                      border: Border.all(color: cardBorder, width: 1.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.35 : 0.05,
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
                            color: textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: AppTypography.bodyMd.copyWith(
                            color: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        content,
                        const SizedBox(height: 28),

                        // Action Buttons
                        AppButton(
                          label: primaryButtonLabel,
                          isLoading: isPrimaryLoading,
                          onPressed: isPrimaryDisabled
                              ? null
                              : onPrimaryPressed,
                        ),

                        if (isSkippable && onSkipPressed != null) ...[
                          const SizedBox(height: 10),
                          Center(
                            child: TextButton(
                              onPressed: isPrimaryLoading
                                  ? null
                                  : onSkipPressed,
                              child: Text(
                                'Skip for now',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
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
