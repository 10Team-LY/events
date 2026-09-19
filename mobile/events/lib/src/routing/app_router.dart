import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../core/network/auth_repository.dart';
import '../core/utils/secure_storage_service.dart';
import '../core/providers/auth_provider.dart';
import '../features/auth/presentation/auth_gate.dart';
import '../features/auth/presentation/signup_wizard_screen.dart';
import '../features/auth/presentation/signup_provider.dart';
import '../features/onboarding/presentation/app_startup_decider.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';

class RouteNames {
  static const String decider = '/';
  static const String onboarding = '/onboarding';
  static const String authGate = '/auth';
  static const String signup = '/signup';
}

class AppRouter {
  static CustomTransitionPage<void> _buildPageWithTransition({
    required Widget child,
    required LocalKey key,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05), // Starts slightly lower (~20dp relative)
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: RouteNames.decider,
      refreshListenable: _RouterRefreshListenable(authProvider),
      routes: [
        GoRoute(
          path: RouteNames.decider,
          name: 'decider',
          builder: (context, state) => const AppStartupDecider(),
        ),
        GoRoute(
          path: RouteNames.onboarding,
          name: 'onboarding',
          pageBuilder: (context, state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const OnboardingScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.authGate,
          name: 'authGate',
          pageBuilder: (context, state) => _buildPageWithTransition(
            key: state.pageKey,
            child: const AuthGate(),
          ),
        ),
        GoRoute(
          path: RouteNames.signup,
          name: 'signup',
          pageBuilder: (context, state) => _buildPageWithTransition(
            key: state.pageKey,
            child: ChangeNotifierProvider(
              create: (_) => SignupProvider(
                authRepository: AuthRepository(),
                secureStorage: SecureStorageService(),
              ),
              child: const SignupWizardScreen(),
            ),
          ),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text(
            AppLocalizations.of(context)?.serverError ??
                'Route not found: ${state.matchedLocation}',
          ),
        ),
      ),
    );
  }
}

class _RouterRefreshListenable extends ChangeNotifier {
  _RouterRefreshListenable(AuthProvider authProvider) {
    authProvider.addListener(notifyListeners);
  }
}
