import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../core/network/auth_repository.dart';
import '../core/network/dio_client.dart';
import '../core/utils/secure_storage_service.dart';
import '../core/providers/auth_provider.dart';
import '../core/database/app_database.dart';
import '../core/sync/sync_service.dart';
import '../features/auth/presentation/auth_gate.dart';
import '../features/auth/presentation/signup_wizard_screen.dart';
import '../features/auth/presentation/signup_provider.dart';
import '../features/onboarding/data/repositories/onboarding_repository.dart';
import '../features/onboarding/presentation/app_startup_decider.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/organizer_onboarding_wizard_screen.dart';
import '../features/onboarding/presentation/providers/organizer_onboarding_provider.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/home/presentation/providers/navigation_provider.dart';
import '../features/venues/presentation/screens/venues_hub_screen.dart';
import '../features/events/presentation/screens/event_details_screen.dart';
import '../features/events/presentation/screens/event_form_screen.dart';
import '../features/events/presentation/wizard/event_wizard_screen.dart';
import '../features/invitations/presentation/screens/invitation_designer_screen.dart';
import '../features/home/data/models/event_summary_model.dart';
import '../features/staff/presentation/screens/staff_list_screen.dart';
import '../features/profile/presentation/screens/delete_account_screen.dart';
import '../features/staff/presentation/screens/staff_form_screen.dart';
import '../features/staff/presentation/screens/staff_details_screen.dart';
import '../features/staff/presentation/screens/change_password_screen.dart';
import '../features/help/presentation/screens/help_support_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/analytics/presentation/screens/analytics_screen.dart';
import '../core/notifications/notification_service.dart';
import '../features/notifications/presentation/screens/notifications_screen.dart';

import 'app_page_transition.dart';

class RouteNames {
  static const String decider = '/';
  static const String intro = '/onboarding';
  static const String onboarding = '/onboarding';
  static const String organizerOnboarding = '/organizer-onboarding';
  static const String authGate = '/auth';
  static const String signup = '/signup';
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String venues = '/venues';
  static const String events = '/events';
  static const String newEvent = '/events/new';
  static const String eventSetup = '/events/:id/setup';
  static const String eventDetails = '/events/:id';
  static const String eventInvitation = '/events/:id/invitation';
  static const String editEvent = '/events/:id/edit';
  static const String staff = '/staff';
  static const String newStaff = '/staff/new';
  static const String staffDetails = '/staff/:id';
  static const String changePassword = '/change-password';
  static const String profile = '/profile';
  static const String deleteAccount = '/profile/delete-account';
  static const String help = '/help';
  static const String analytics = '/analytics';
}

extension AppNavigationExtensions on BuildContext {
  void pushSettings() => push(RouteNames.settings);
  void pushNotifications() => push(RouteNames.notifications);
  void goEvents() {
    try {
      read<NavigationProvider>().setIndex(1);
    } catch (_) {}
    go(RouteNames.authGate);
  }

  void pushNewEvent({
    String? draftId,
    DateTime? initialDate,
    int? initialVenueId,
    TimeOfDay? initialStartTime,
    Duration? initialDuration,
    bool fromCalendar = false,
  }) {
    // Non-blocking single delta sync before opening wizard
    try {
      read<SyncService>().syncDelta();
    } catch (_) {}

    final extra = <String, dynamic>{'fromCalendar': fromCalendar};
    if (draftId != null) extra['draftId'] = draftId;
    if (initialDate != null) extra['initialDate'] = initialDate;
    if (initialVenueId != null) extra['initialVenueId'] = initialVenueId;
    if (initialStartTime != null) extra['initialStartTime'] = initialStartTime;
    if (initialDuration != null) extra['initialDuration'] = initialDuration;
    push(RouteNames.newEvent, extra: extra);
  }

  void pushEventSetup(int id) => push('/events/$id/setup');
  void pushEventDetails(int id) => push('/events/$id');
  void pushEditEvent(int id) => push('/events/$id/edit');
  void pushStaff() => push(RouteNames.staff);
  void pushNewStaff() => push(RouteNames.newStaff);
  void pushStaffDetails(int id) => push('/staff/$id');
  void pushChangePassword() => push(RouteNames.changePassword);
  void pushProfile() => push(RouteNames.profile);
  void pushHelp() => push(RouteNames.help);
  void pushAnalytics() => push(RouteNames.analytics);
}

class AppRouter {
  static void pushSettings(BuildContext context) {
    context.push(RouteNames.settings);
  }

  static void pushNewEvent(
    BuildContext context, {
    String? draftId,
    DateTime? initialDate,
    int? initialVenueId,
    TimeOfDay? initialStartTime,
    Duration? initialDuration,
    bool fromCalendar = false,
  }) {
    context.pushNewEvent(
      draftId: draftId,
      initialDate: initialDate,
      initialVenueId: initialVenueId,
      initialStartTime: initialStartTime,
      initialDuration: initialDuration,
      fromCalendar: fromCalendar,
    );
  }

  static void pushEventDetails(BuildContext context, int id) {
    context.push('/events/$id');
  }

  static GoRouter createRouter(AuthProvider authProvider) {
    final router = GoRouter(
      initialLocation: RouteNames.decider,
      refreshListenable: _RouterRefreshListenable(authProvider),
      redirect: (context, state) {
        if (authProvider.isCheckingAuth) return null;
        const publicRoutes = {
          RouteNames.decider,
          RouteNames.onboarding,
          RouteNames.authGate,
          RouteNames.signup,
        };
        if (!authProvider.isAuthenticated &&
            !publicRoutes.contains(state.matchedLocation)) {
          return RouteNames.authGate;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: RouteNames.decider,
          name: 'decider',
          builder: (context, state) => const AppStartupDecider(),
        ),
        GoRoute(
          path: RouteNames.onboarding,
          name: 'onboarding',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const IntroScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.organizerOnboarding,
          name: 'organizerOnboarding',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: ChangeNotifierProvider(
              create: (ctx) => OrganizerOnboardingProvider(
                OnboardingRepository(
                  DioClient.getInstance(
                    SecureStorageService(),
                    () => authProvider.logout(),
                  ),
                  ctx.read<AppDatabase>(),
                ),
              ),
              child: const OrganizerOnboardingWizardScreen(),
            ),
          ),
        ),
        GoRoute(
          path: RouteNames.authGate,
          name: 'authGate',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const AuthGate(),
          ),
        ),
        GoRoute(
          path: RouteNames.signup,
          name: 'signup',
          pageBuilder: (context, state) => AppPageTransition.fade(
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
        GoRoute(
          path: RouteNames.settings,
          name: 'settings',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const SettingsScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.notifications,
          name: 'notifications',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const NotificationsScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.venues,
          name: 'venues',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const VenuesHubScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.events,
          name: 'events',
          pageBuilder: (context, state) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              try {
                context.read<NavigationProvider>().setIndex(1);
              } catch (_) {}
            });
            return AppPageTransition.fade(
              key: state.pageKey,
              child: const AuthGate(),
            );
          },
        ),
        GoRoute(
          path: RouteNames.newEvent,
          name: 'newEvent',
          pageBuilder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return AppPageTransition.fade(
              key: state.pageKey,
              child: EventWizardScreen(
                draftId:
                    extra?['draftId'] as String? ??
                    state.uri.queryParameters['draftId'],
                initialDate: extra?['initialDate'] as DateTime?,
                initialVenueId: extra?['initialVenueId'] as int?,
                initialStartTime: extra?['initialStartTime'] as TimeOfDay?,
                initialDuration: extra?['initialDuration'] as Duration?,
                fromCalendar: extra?['fromCalendar'] as bool? ?? false,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.eventSetup,
          name: 'eventSetup',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
            return AppPageTransition.fade(
              key: state.pageKey,
              child: EventWizardScreen(eventId: id),
            );
          },
        ),
        GoRoute(
          path: RouteNames.eventInvitation,
          name: 'eventInvitation',
          pageBuilder: (context, state) {
            final extra = state.extra;
            InvitationDesignerArgs args;
            if (extra is InvitationDesignerArgs) {
              args = extra;
            } else {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              args = InvitationDesignerArgs(eventId: id);
            }
            return AppPageTransition.fade(
              key: state.pageKey,
              child: InvitationDesignerScreen(args: args),
            );
          },
        ),
        GoRoute(
          path: RouteNames.eventDetails,
          name: 'eventDetails',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
            final tabParam = state.uri.queryParameters['tab'];
            final extraTab = state.extra is Map
                ? (state.extra as Map)['initialTabIndex'] as int?
                : null;
            final initialTabIndex = extraTab ??
                (tabParam == 'pass' || tabParam == 'staff'
                    ? 1
                    : (tabParam == 'guests'
                        ? 2
                        : (tabParam == 'seating'
                            ? 3
                            : (tabParam == 'invitations' ? 4 : 0))));
            return AppPageTransition.fade(
              key: state.pageKey,
              child: EventDetailsScreen(
                eventId: id,
                initialTabIndex: initialTabIndex,
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.editEvent,
          name: 'editEvent',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
            return AppPageTransition.fade(
              key: state.pageKey,
              child: EventFormScreen(
                initialEvent: EventSummaryModel(
                  id: id,
                  title: '',
                  date: DateTime.now(),
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: RouteNames.staff,
          name: 'staff',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const StaffListScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.newStaff,
          name: 'newStaff',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const StaffFormScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.staffDetails,
          name: 'staffDetails',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
            return AppPageTransition.fade(
              key: state.pageKey,
              child: StaffDetailsScreen(staffId: id),
            );
          },
        ),
        GoRoute(
          path: RouteNames.changePassword,
          name: 'changePassword',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const ChangePasswordScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.profile,
          name: 'profile',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const ProfileScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.deleteAccount,
          name: 'deleteAccount',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const DeleteAccountScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.help,
          name: 'help',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const HelpSupportScreen(),
          ),
        ),
        GoRoute(
          path: RouteNames.analytics,
          name: 'analytics',
          pageBuilder: (context, state) => AppPageTransition.fade(
            key: state.pageKey,
            child: const AnalyticsScreen(),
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
    NotificationService.instance.attachRouter(router);
    return router;
  }
}

class _RouterRefreshListenable extends ChangeNotifier {
  _RouterRefreshListenable(AuthProvider authProvider) {
    authProvider.addListener(notifyListeners);
  }
}
