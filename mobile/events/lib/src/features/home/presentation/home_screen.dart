import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../core/layout/shell_insets.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_toast.dart';
import 'providers/navigation_provider.dart';
import 'views/dashboard_view.dart';
import 'views/events_view.dart';
import 'views/guests_view.dart';
import 'views/tasks_view.dart';
import 'widgets/custom_bottom_nav_bar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _HomeScreenContent();
  }
}

class _HomeScreenContent extends StatefulWidget {
  const _HomeScreenContent();

  @override
  State<_HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends State<_HomeScreenContent> {
  double _measuredNavHeight = 68.0;
  DateTime? _lastBackPressTime;

  Future<void> _handlePop() async {
    final navProvider = context.read<NavigationProvider>();
    final currentIndex = navProvider.currentIndex;

    // 1. If not on the first tab (Dashboard, index 0), return to first tab
    if (currentIndex != 0) {
      navProvider.setIndex(0);
      return;
    }

    // 2. If already on the first tab, implement double-press to exit
    final now = DateTime.now();
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      AppToast.info(
        context,
        isRtl ? 'اضغط مرة أخرى للخروج من التطبيق' : 'Press back again to exit',
      );
    } else {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isStaff = authProvider.isStaff;

    final navProvider = context.watch<NavigationProvider>();
    final currentIndex = navProvider.currentIndex;

    final syncService = context.watch<SyncService>();
    final showIncompleteBanner = syncService.isBootstrapIncomplete;
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final safeBottom = MediaQuery.paddingOf(context).bottom;

    final shellInsetsData = ShellInsetsData(
      navHeight: _measuredNavHeight,
      navBottomMargin: 8.0,
      safeBottom: safeBottom,
      fabClearance: 56.0,
    );

    final views = [
      const DashboardView(),
      const EventsView(),
      if (!isStaff) const GuestsView(),
      const TasksView(),
    ];

    final clampedIndex = currentIndex.clamp(0, views.length - 1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handlePop();
      },
      child: ShellInsets(
        data: shellInsetsData,
        child: Scaffold(
          extendBody: true,
          body: SafeArea(
            top: showIncompleteBanner,
            bottom: false,
            child: Column(
              children: [
                if (showIncompleteBanner)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.warning.withValues(alpha: 0.15),
                      border: Border(
                        bottom: BorderSide(
                          color: colors.warning.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n?.initialDownloadIncomplete ??
                                'Initial download incomplete. Some data may be missing.',
                            style: AppTypography.bodySm.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            syncService.bootstrap(force: true);
                          },
                          child: Text(
                            l10n?.retryDownload ?? 'Retry',
                            style: AppTypography.labelSm.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: IndexedStack(index: clampedIndex, children: views),
                ),
              ],
            ),
          ),
          bottomNavigationBar: CustomBottomNavBar(
            onHeightMeasured: (height) {
              if ((height - _measuredNavHeight).abs() > 0.5) {
                setState(() => _measuredNavHeight = height);
              }
            },
          ),
        ),
      ),
    );
  }
}
