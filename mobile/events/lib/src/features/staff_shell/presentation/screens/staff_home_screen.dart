import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_navigation_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/shell_insets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../home/presentation/views/qr_scanner_view.dart';
import '../../../home/presentation/views/tasks_view.dart';
import '../../../home/presentation/widgets/more_menu_bottom_sheet.dart';
import '../providers/staff_capabilities_provider.dart';
import '../views/staff_events_view.dart';
import '../views/staff_guests_view.dart';
import '../views/today_view.dart';

class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  int _currentIndex = 0;
  DateTime? _lastBackPressTime;
  final double _measuredNavHeight = 68.0;

  Future<void> _handlePop() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return;
    }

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
    final capProvider = context.watch<StaffCapabilitiesProvider>();
    final db = context.watch<AppDatabase>();
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final shellInsetsData = ShellInsetsData(
      navHeight: _measuredNavHeight,
      navBottomMargin: 8.0,
      safeBottom: safeBottom,
      fabClearance: 56.0,
    );

    return StreamBuilder<List<LocalEvent>>(
      stream: db.watchEvents(),
      builder: (context, snapshot) {
        final events = snapshot.data ?? [];
        final activeEventId = capProvider.getEffectiveActiveEventId(events);

        // Build tabs dynamically based on capabilities and role
        final List<Widget> views = [];
        final List<_StaffNavItem> navItems = [];

        // 0. Today Tab (Always)
        views.add(
          TodayView(
            onNavigateTab: (index) {
              if (index < views.length) {
                setState(() => _currentIndex = index);
              }
            },
          ),
        );
        navItems.add(
          _StaffNavItem(
            id: 'today',
            label: isRtl ? 'اليوم' : 'Today',
            icon: Icons.today_outlined,
            activeIcon: Icons.today_rounded,
          ),
        );

        // 1. Events Tab (Dedicated Staff Events List for both regular staff & supervisors)
        views.add(
          StaffEventsView(
            onNavigateTab: (index) {
              if (index < views.length) {
                setState(() => _currentIndex = index);
              }
            },
          ),
        );
        navItems.add(
          _StaffNavItem(
            id: 'events',
            label: isRtl ? 'الفعاليات' : 'Events',
            icon: Icons.event_note_outlined,
            activeIcon: Icons.event_note_rounded,
          ),
        );

        // 2. Scan Tab (Center Emphasized, if can scan)
        if (capProvider.can('scan_tickets')) {
          views.add(QRScannerView(eventId: activeEventId));
          navItems.add(
            _StaffNavItem(
              id: 'scan',
              label: isRtl ? 'المسح' : 'Scan',
              icon: Icons.qr_code_scanner_outlined,
              activeIcon: Icons.qr_code_scanner_rounded,
              isEmphasized: true,
            ),
          );
        } else {
          views.add(const TasksView());
          navItems.add(
            _StaffNavItem(
              id: 'tasks',
              label: isRtl ? 'المهام' : 'Tasks',
              icon: Icons.task_alt_outlined,
              activeIcon: Icons.task_alt_rounded,
            ),
          );
        }

        // 3. Guests Tab (if can view guests)
        if (capProvider.can('view_guests')) {
          views.add(StaffGuestsView(eventId: activeEventId));
          navItems.add(
            _StaffNavItem(
              id: 'guests',
              label: isRtl ? 'الضيوف' : 'Guests',
              icon: Icons.people_outline_rounded,
              activeIcon: Icons.people_rounded,
            ),
          );
        } else {
          views.add(const TasksView());
          navItems.add(
            _StaffNavItem(
              id: 'tasks',
              label: isRtl ? 'المهام' : 'Tasks',
              icon: Icons.task_alt_outlined,
              activeIcon: Icons.task_alt_rounded,
            ),
          );
        }

        // 4. More Tab (triggers More menu bottom sheet)
        navItems.add(
          _StaffNavItem(
            id: 'more',
            label: isRtl ? 'المزيد' : 'More',
            icon: Icons.grid_view_rounded,
            activeIcon: Icons.grid_view_rounded,
            isMore: true,
          ),
        );

        final safeIndex = _currentIndex.clamp(0, views.length - 1);

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _handlePop();
          },
          child: ShellInsets(
            data: shellInsetsData,
            child: Scaffold(
              backgroundColor: colors.background,
              extendBody: true,
              body: IndexedStack(
                index: safeIndex,
                children: views,
              ),
              bottomNavigationBar: _buildBottomNav(
                context,
                navItems,
                safeIndex,
                safeBottom,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    List<_StaffNavItem> items,
    int activeIndex,
    double safeBottom,
  ) {
    final colors = context.colors;
    final isHighContrast = MediaQuery.highContrastOf(context);

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Scrim gradient
          IgnorePointer(
            child: Container(
              height: 20.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.background.withValues(alpha: 0.0),
                    colors.background.withValues(alpha: 0.70),
                  ],
                ),
              ),
            ),
          ),

          // 2. Floating Frosted Glass Nav Pill
          Padding(
            padding: const EdgeInsets.only(
              left: AppNavigationConstants.horizontalMargin,
              right: AppNavigationConstants.horizontalMargin,
              bottom: AppNavigationConstants.bottomMargin,
            ),
            child: Container(
              height: AppNavigationConstants.barHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  AppNavigationConstants.barRadius,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.scrim.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppNavigationConstants.barRadius,
                ),
                child: isHighContrast
                    ? Container(
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(
                            AppNavigationConstants.barRadius,
                          ),
                          border: Border.all(
                            color: colors.borderStrong,
                            width: 1.5,
                          ),
                        ),
                        child: _buildNavRow(context, items, activeIndex),
                      )
                    : BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.navGlass,
                            borderRadius: BorderRadius.circular(
                              AppNavigationConstants.barRadius,
                            ),
                            border: Border.all(
                              color: colors.navGlassBorder,
                              width: 1.0,
                            ),
                          ),
                          child: _buildNavRow(context, items, activeIndex),
                        ),
                      ),
              ),
            ),
          ),

          if (safeBottom > 0)
            Container(
              height: safeBottom,
              color: colors.navGlass,
            ),
        ],
      ),
    );
  }

  Widget _buildNavRow(
    BuildContext context,
    List<_StaffNavItem> items,
    int activeIndex,
  ) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(items.length, (index) {
        final item = items[index];
        final isSelected = !item.isMore && activeIndex == index;
        final color = isSelected ? colors.accent : colors.textSecondary;

        return Expanded(
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              if (item.isMore) {
                MoreMenuBottomSheet.show(context);
              } else {
                setState(() => _currentIndex = index);
              }
            },
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            child: Semantics(
              selected: isSelected,
              label: item.label,
              button: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (item.isEmphasized)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.accent
                            : colors.accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSelected ? item.activeIcon : item.icon,
                        color: isSelected ? Colors.white : colors.accent,
                        size: 20,
                      ),
                    )
                  else
                    Icon(
                      isSelected ? item.activeIcon : item.icon,
                      color: color,
                      size: AppNavigationConstants.iconSize,
                    ),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: AppNavigationConstants.labelSize,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _StaffNavItem {
  final String id;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isMore;
  final bool isEmphasized;

  const _StaffNavItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.isMore = false,
    this.isEmphasized = false,
  });
}
