import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../home/presentation/home_screen.dart';
import 'login_screen.dart';
import 'login_provider.dart';
import 'screens/reconnect_required_screen.dart';
import 'screens/setup_required_screen.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/network/auth_repository.dart';
import '../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/utils/secure_storage_service.dart';
import '../../onboarding/data/repositories/onboarding_repository.dart';
import '../../onboarding/presentation/organizer_onboarding_wizard_screen.dart';
import '../../onboarding/presentation/providers/organizer_onboarding_provider.dart';
import '../../staff/presentation/screens/change_password_screen.dart';
import '../../staff_shell/presentation/screens/staff_home_screen.dart';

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

    if (authProvider.isGracePeriodExpired) {
      return const ReconnectRequiredScreen();
    }

    if (authProvider.isAuthenticated) {
      if (authProvider.mustChangePassword) {
        return const ChangePasswordScreen();
      }

      // Gate staff never see onboarding: straight to Staff Shell
      if (authProvider.isStaff) {
        return const _DataReadyGate(child: StaffHomeScreen());
      }

      // Organizers / Owners: check onboarding status
      return const _DataReadyGate(child: _OrganizerOnboardingGate());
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

class _DataReadyGate extends StatefulWidget {
  final Widget child;

  const _DataReadyGate({required this.child});

  @override
  State<_DataReadyGate> createState() => _DataReadyGateState();
}

class _DataReadyGateState extends State<_DataReadyGate> {
  bool _isChecking = true;
  bool _isDataReady = false;

  @override
  void initState() {
    super.initState();
    _checkData();
  }

  Future<void> _checkData() async {
    final db = context.read<AppDatabase>();
    final syncService = context.read<SyncService>();
    final authProvider = context.read<AuthProvider>();

    // Tenant Isolation Check: verify whether cached data matches the authenticated tenant
    final currentTenant = authProvider.tenantSlug;
    final cachedTenant = await db.getActiveTenantSlug();
    if (currentTenant != null && cachedTenant != null && cachedTenant.isNotEmpty && cachedTenant != currentTenant) {
      await syncService.wipeAllAndReset();
    }

    final hasData = await db.hasTier1Data();
    final isBootstrapped = await db.isBootstrapComplete();

    if (!mounted) return;

    if (hasData || isBootstrapped) {
      setState(() {
        _isDataReady = true;
        _isChecking = false;
      });
      // In background, sync any server delta changes asynchronously without blocking screen display
      final isOnline = context.read<ConnectivityMonitor>().isOnline;
      if (isOnline) {
        syncService.syncDelta().ignore();
      }
      return;
    }

    // Database is empty and never bootstrapped.
    // If online, attempt bootstrap automatically.
    final isOnline = context.read<ConnectivityMonitor>().isOnline;
    if (isOnline) {
      try {
        await syncService.bootstrap();
        final isBootstrappedAfter = await db.isBootstrapComplete();
        final hasDataAfter = await db.hasTier1Data();
        final success = syncService.status == SyncStateStatus.success || isBootstrappedAfter || hasDataAfter;
        if (mounted) {
          setState(() {
            _isDataReady = success;
            _isChecking = false;
          });
          return;
        }
      } catch (_) {
        // Fall through to show SetupRequiredScreen
      }
    }

    if (mounted) {
      setState(() {
        _isDataReady = false;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_isDataReady) {
      return SetupRequiredScreen(
        onRetrySuccess: () => _checkData(),
      );
    }

    return widget.child;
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
    final db = context.read<AppDatabase>();
    final dioClient = DioClient.getInstance(SecureStorageService(), () => authProvider.logout());
    _onboardingRepo = OnboardingRepository(dioClient, db);
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    final db = context.read<AppDatabase>();
    final authProvider = context.read<AuthProvider>();

    // Tenant Isolation Check: verify whether cached data matches the authenticated tenant
    final currentTenant = authProvider.tenantSlug;
    final cachedTenant = await db.getActiveTenantSlug();
    if (!mounted) return;
    if (currentTenant != null && cachedTenant != null && cachedTenant.isNotEmpty && cachedTenant != currentTenant) {
      await context.read<SyncService>().wipeAllAndReset();
    }

    // If local database already has events/venues, organizer has completed initial onboarding!
    final hasEvents = await db.hasTier1Data();
    if (hasEvents) {
      if (mounted) {
        setState(() {
          _needsOnboarding = false;
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final status = await _onboardingRepo.fetchOnboardingStatus().timeout(
        const Duration(seconds: 5),
      );
      if (mounted) {
        setState(() {
          _needsOnboarding = status.needsOnboarding;
          _isLoading = false;
        });
      }
    } catch (_) {
      // In case of offline, timeout, or failure, fall back to HomeScreen immediately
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
          child: CircularProgressIndicator(),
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
