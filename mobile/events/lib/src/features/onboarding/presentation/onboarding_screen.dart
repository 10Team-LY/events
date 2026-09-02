import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../routing/app_router.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  Future<void> _completeOnboarding(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    if (context.mounted) {
      context.go(RouteNames.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: IntroductionScreen(
          pages: [
            PageViewModel(
              title: "Welcome to Events",
              body: "Discover the ultimate event experience with our new check-in platform.",
              image: _buildLottie('assets/lotties/confetti-pop.json'),
              decoration: _getPageDecoration(),
            ),
            PageViewModel(
              title: "Seamless Management",
              body: "Seamless event & guest management dashboard.",
              image: _buildLottie('assets/lotties/management.json'),
              decoration: _getPageDecoration(),
            ),
            PageViewModel(
              title: "Lightning Fast",
              body: "Fast offline-capable QR check-in scanning.",
              image: _buildLottie('assets/lotties/qr-scan.json'),
              decoration: _getPageDecoration(),
            ),
            PageViewModel(
              title: "Real-time Insights",
              body: "Live attendance analytics at the gate.",
              image: _buildLottie('assets/lotties/analytics.json'),
              decoration: _getPageDecoration(),
            ),
          ],
          onDone: () => _completeOnboarding(context),
          onSkip: () => _completeOnboarding(context),
          showSkipButton: true,
          skip: const Text("Skip"),
          next: const Icon(Icons.arrow_forward),
          done: const Text(
            "Get Started",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          dotsDecorator: DotsDecorator(
            size: const Size.square(10.0),
            activeSize: const Size(22.0, 10.0),
            activeColor: primaryColor,
            color: Colors.black26,
            spacing: const EdgeInsets.symmetric(horizontal: 4.0),
            activeShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLottie(String path) {
    return Center(
      child: Lottie.asset(
        path,
        width: 300,
        height: 300,
        fit: BoxFit.contain,
      ),
    );
  }

  PageDecoration _getPageDecoration() {
    return const PageDecoration(
      titleTextStyle: TextStyle(fontSize: 24.0, fontWeight: FontWeight.bold),
      bodyTextStyle: TextStyle(fontSize: 16.0),
      bodyPadding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
      pageColor: Colors.transparent,
      imagePadding: EdgeInsets.zero,
    );
  }
}
