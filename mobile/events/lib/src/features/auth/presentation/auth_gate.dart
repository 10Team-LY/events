import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../home/presentation/home_screen.dart';
import 'login_screen.dart';
import 'login_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/network/auth_repository.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/secure_storage_service.dart';
import '../../onboarding/data/repositories/onboarding_repository.dart';
import '../../onboarding/presentation/organizer_onboarding_wizard_screen.dart';
import '../../onboarding/presentation/providers/organizer_onboarding_provider.dart';
import '../../staff/presentation/screens/change_password_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.isCheckingAuth) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (authProvider.isAuthenticated) {
      if (authProvider.mustChangePassword) {
        return const ChangePasswordScreen();
      }

      // Gate staff never see onboarding: straight to Home / Scanner
      if (authProvider.isStaff) {
        return const HomeScreen();
      }

      // Organizers / Owners: check onboarding status
      return const _OrganizerOnboardingGate();
    }

    // Unauthenticated: Login Screen
    return ChangeNotifierProvider(
      create: (_) => LoginProvider(
        authRepository: AuthRepository(),
        secureStorage: SecureStorageService(),
      ),
      child: const LoginScreen(),
    );
  }
}

class _OrganizerOnboardingGate extends StatefulWidget {
  const _OrganizerOnboardingGate();

  @override
  State<_OrganizerOnboardingGate> createState() => _OrganizerOnboardingGateState();
}

class _OrganizerOnboardingGateState extends State<_OrganizerOnboardingGate> {
  bool _isLoading = true;
  bool _needsOnboarding = false;
  late final OnboardingRepository _onboardingRepo;

  @override
  void initState() {
    super.initState();
    final authProvider = context.read<AuthProvider>();
    final dioClient = DioClient.getInstance(SecureStorageService(), () => authProvider.logout());
    _onboardingRepo = OnboardingRepository(dioClient);
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    try {
      final status = await _onboardingRepo.fetchOnboardingStatus();
      if (mounted) {
        setState(() {
          _needsOnboarding = status.needsOnboarding;
          _isLoading = false;
        });
      }
    } catch (_) {
      // In case of offline or failure, fall back to HomeScreen
      if (mounted) {
        setState(() {
          _needsOnboarding = false;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF8B6BF7)),
        ),
      );
    }

    if (_needsOnboarding) {
      return ChangeNotifierProvider(
        create: (_) => OrganizerOnboardingProvider(_onboardingRepo),
        child: const OrganizerOnboardingWizardScreen(),
      );
    }

    return const HomeScreen();
  }
}
