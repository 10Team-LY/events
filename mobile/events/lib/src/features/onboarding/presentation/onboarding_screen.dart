import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../routing/app_router.dart';
import '../../home/presentation/widgets/wave_curve_painter.dart';
import 'widgets/intro_illustrations.dart';

/// First-launch introduction carousel (shown once to new users).
/// Called [IntroScreen] to distinguish from the post-signup setup onboarding wizard.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  double _pageOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      if (_pageController.hasClients && _pageController.page != null) {
        setState(() {
          _pageOffset = _pageController.page!;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeIntro(String route) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    if (mounted) {
      context.go(route);
    }
  }

  void _onPrimaryPressed() {
    if (_currentIndex < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _completeIntro(RouteNames.authGate);
    }
  }

  void _onSkip() {
    _completeIntro(RouteNames.authGate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final l10n = AppLocalizations.of(context)!;

    final bgColor = isDark ? AppColors.darkScaffold : AppColors.lightScaffold;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final slides = [
      _IntroSlideData(
        title: l10n.intro1Title,
        subtitle: l10n.intro1Subtitle,
        illustration: const IntroIllustration1(),
      ),
      _IntroSlideData(
        title: l10n.intro2Title,
        subtitle: l10n.intro2Subtitle,
        illustration: const IntroIllustration2(),
      ),
      _IntroSlideData(
        title: l10n.intro3Title,
        subtitle: l10n.intro3Subtitle,
        illustration: const IntroIllustration3(),
      ),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // 1. Static Ambient Wave Background (bottom edge)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 240,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: WaveCurvePainter(
                  color: AppColors.accentEvent,
                  phase: 0.05,
                  isRtl: isRtl,
                ),
              ),
            ),
          ),

          // 2. Main Safe Content
          SafeArea(
            child: Column(
              children: [
                // Top App Bar with Persistent LanguageToggle and Skip Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Semantics(
                        button: true,
                        label: 'Switch language',
                        child: const LanguageToggle(),
                      ),
                      AnimatedOpacity(
                        opacity: _currentIndex == 2 ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: _currentIndex == 2,
                          child: Semantics(
                            button: true,
                            label: l10n.skip,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                foregroundColor: textSecondary,
                              ),
                              onPressed: _onSkip,
                              child: Text(
                                l10n.skip,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Carousel Area
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    itemCount: slides.length,
                    itemBuilder: (context, index) {
                      final slide = slides[index];
                      final diff = reduceMotion ? 0.0 : (_pageOffset - index);

                      return _buildSlideContent(
                        context: context,
                        data: slide,
                        diff: diff,
                        isRtl: isRtl,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      );
                    },
                  ),
                ),

                // 4. Bottom Controls: Indicator + Primary Button + Login Text Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Page Indicator (matching Signup Wizard stepper style)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 140),
                        child: AppProgressBar(
                          totalSteps: slides.length,
                          currentStep: _currentIndex,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Primary Button ("Next" / "Get Started")
                      AppButton(
                        label: _currentIndex == 2
                            ? l10n.getStartedBtn
                            : l10n.nextBtn,
                        onPressed: _onPrimaryPressed,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlideContent({
    required BuildContext context,
    required _IntroSlideData data,
    required double diff,
    required bool isRtl,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    // Subtle parallax motion on illustration
    final parallaxOffset = Offset((isRtl ? -1 : 1) * diff * 32.0, 0);
    // Subtle fade effect on text
    final textOpacity = (1.0 - diff.abs() * 0.8).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
              minWidth: constraints.maxWidth,
            ),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 1),

                    // Focal Illustration
                    Transform.translate(
                      offset: parallaxOffset,
                      child: data.illustration,
                    ),
                    const SizedBox(height: 32),

                    // Headline
                    Opacity(
                      opacity: textOpacity,
                      child: Text(
                        data.title,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                          letterSpacing: -0.3,
                          height: 1.25,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subtitle
                    Opacity(
                      opacity: textOpacity,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Text(
                          data.subtitle,
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.normal,
                            color: textSecondary,
                            height: 1.45,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                    const Spacer(flex: 2),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _IntroSlideData {
  final String title;
  final String subtitle;
  final Widget illustration;

  const _IntroSlideData({
    required this.title,
    required this.subtitle,
    required this.illustration,
  });
}

/// Backward compatibility alias so existing imports referencing `OnboardingScreen` continue working seamlessly.
typedef OnboardingScreen = IntroScreen;
