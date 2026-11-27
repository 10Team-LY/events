import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/widgets/app_splash_view.dart';
import '../../../routing/app_router.dart';

/// Single-pass startup coordinator that displays the unified MARASEM splash screen
/// and prepares onboarding, authentication, and data readiness before transitioning
/// smoothly to the destination screen with zero intermediate bare spinners.
class AppStartupDecider extends StatefulWidget {
  const AppStartupDecider({super.key});

  @override
  State<AppStartupDecider> createState() => _AppStartupDeciderState();
}

class _AppStartupDeciderState extends State<AppStartupDecider> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _coordinateStartup();
    });
  }

  Future<void> _coordinateStartup() async {
    // 1. Check onboarding status first
    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;

    if (!mounted) return;

    if (!hasSeenOnboarding) {
      context.go(RouteNames.onboarding);
      return;
    }

    // 2. Await auth check completion from AuthProvider
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isCheckingAuth) {
      // Poll briefly until auth check is finalized
      while (mounted && authProvider.isCheckingAuth) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }

    if (!mounted) return;

    // 3. If unauthenticated, transition directly to AuthGate (which displays LoginScreen)
    if (!authProvider.isAuthenticated) {
      context.go(RouteNames.authGate);
      return;
    }

    // 4. If password change required, navigate directly to ChangePasswordScreen
    if (authProvider.mustChangePassword) {
      context.go(RouteNames.changePassword);
      return;
    }

    // 5. If grace period expired, route to AuthGate to display ReconnectRequiredScreen
    if (authProvider.isGracePeriodExpired) {
      context.go(RouteNames.authGate);
      return;
    }

    // 6. Pre-verify tenant isolation and data readiness before transitioning
    try {
      final db = context.read<AppDatabase>();
      final syncService = context.read<SyncService>();
      final connectivityMonitor = context.read<ConnectivityMonitor>();
      final currentTenant = authProvider.tenantSlug;
      final cachedTenant = await db.getActiveTenantSlug();

      if (currentTenant != null &&
          cachedTenant != null &&
          cachedTenant.isNotEmpty &&
          cachedTenant != currentTenant) {
        await syncService.wipeAllAndReset();
      }

      final hasData = await db.hasTier1Data();
      final isBootstrapped = await db.isBootstrapComplete();

      if (!hasData && !isBootstrapped) {
        final isOnline = connectivityMonitor.isOnline;
        if (isOnline) {
          try {
            await syncService.bootstrap();
          } catch (_) {}
        }
      }
    } catch (_) {
      // Ignore non-fatal setup errors; AuthGate will handle fallback gracefully
    }

    if (!mounted) return;

    // 7. Route directly to AuthGate (which immediately mounts HomeScreen or StaffHomeScreen)
    context.go(RouteNames.authGate);
  }

  @override
  Widget build(BuildContext context) {
    return const AppSplashView();
  }
}
