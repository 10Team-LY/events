import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/evento_background.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/theme_toggle.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../routing/app_router.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<Map<String, String>> _slides = [
    {
      'title': 'Manage Your Events',
      'description': 'Create and organize every event from one powerful workspace.',
      'lottie': 'assets/lotties/management.json',
    },
    {
      'title': 'Insightful Analytics',
      'description': 'Track RSVPs and guest information with real-time data.',
      'lottie': 'assets/lotties/analytics.json',
    },
    {
      'title': 'Fast Check-in',
      'description': 'Verify guests quickly with QR check-in, even when offline.',
      'lottie': 'assets/lotties/qr-scan.json',
    },
  ];

  Future<void> _completeOnboarding(BuildContext context, String route) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    if (context.mounted) {
      context.go(route);
    }
  }

  void _nextPage() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    } else {
      _completeOnboarding(context, RouteNames.authGate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: EventoBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const Align(
                    alignment: Alignment.center,
                    child: AppLogo(),
                  ),
                  const SizedBox(height: 32),
                  
                  // PageView Area
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        setState(() {
                          _currentIndex = index;
                        });
                      },
                      itemCount: _slides.length,
                      itemBuilder: (context, index) {
                        final l10n = AppLocalizations.of(context)!;
                        final title = index == 0
                            ? l10n.onboarding1Title
                            : index == 1
                                ? l10n.onboarding2Title
                                : l10n.onboarding3Title;
                        final description = index == 0
                            ? l10n.onboarding1Desc
                            : index == 1
                                ? l10n.onboarding2Desc
                                : l10n.onboarding3Desc;
                        return _buildSlide(
                          context,
                          title,
                          description,
                          _slides[index]['lottie']!,
                        );
                      },
                    ),
                  ),
                  
                  // Progress Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.mobileHorizontalMargin, 
                      vertical: 32,
                    ),
                    child: AppProgressBar(
                      totalSteps: _slides.length,
                      currentStep: _currentIndex,
                    ),
                  ),
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.mobileHorizontalMargin,
                    ),
                    child: AppButton(
                      label: _currentIndex == _slides.length - 1 
                        ? AppLocalizations.of(context)!.getStartedBtn 
                        : AppLocalizations.of(context)!.nextBtn,
                      onPressed: _nextPage,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
              const PositionedDirectional(
                top: 16,
                end: 16,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ThemeToggle(),
                    SizedBox(width: 8),
                    LanguageToggle(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(BuildContext context, String title, String description, String lottiePath) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mobileHorizontalMargin),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Lottie Animation Container
          Expanded(
            flex: 5,
            child: Center(
              child: GlassContainer(
                width: 280,
                height: 280,
                padding: const EdgeInsets.all(24),
                child: Lottie.asset(
                  lottiePath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.event_note_outlined,
                      size: 80,
                      color: colorScheme.primary,
                    );
                  },
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Text Content Container
          Expanded(
            flex: 3,
            child: GlassContainer(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: AppTypography.headlineLg.copyWith(color: colorScheme.onSurface),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    description,
                    style: AppTypography.bodyLg.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
