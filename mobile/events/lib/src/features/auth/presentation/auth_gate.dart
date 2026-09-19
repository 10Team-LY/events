import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../home/presentation/home_screen.dart';
import 'login_screen.dart';
import 'login_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/network/auth_repository.dart';
import '../../../core/utils/secure_storage_service.dart';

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
      return const HomeScreen();
    }

    // Default to LoginScreen. The LoginScreen has a button to navigate to SignupWizardScreen.
    return ChangeNotifierProvider(
      create: (_) => LoginProvider(
        authRepository: AuthRepository(),
        secureStorage: SecureStorageService(),
      ),
      child: const LoginScreen(),
    );
  }
}
