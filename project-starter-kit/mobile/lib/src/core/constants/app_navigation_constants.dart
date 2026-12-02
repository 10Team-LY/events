import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

class AppNavigationConstants {
  AppNavigationConstants._();

  // Brand colors
  static const Color activeColor = Color(0xFF6C4CE8);
  static const Color inactiveColor = Color(0xFF777985);
  static const Color backgroundColor = Color(0xFFFFFFFF);

  // Animation
  static const Duration pageTransitionDuration = Duration(milliseconds: 150);
  static const Duration iconTransitionDuration = Duration(milliseconds: 200);

  static const Offset pageSlideOffset = Offset(0, 0.035);
  static const Curve pageTransitionCurve = Curves.easeOutCubic;

  // Navbar appearance
  static const double barHeight = 68;
  static const double horizontalMargin = 16;
  static const double bottomMargin = 8;
  static const double barRadius = 24;
  static const double iconSize = 23;
  static const double labelSize = 10;
  static const double fabSpacing = 16.0;

  /// Total vertical height consumed by the custom floating bottom bar,
  /// including its bottom margin.
  static double get totalNavBarHeight => barHeight + bottomMargin;

  /// Centralized bottom offset for floating action buttons and sticky bottom bars.
  /// When [hasBottomNav] is true: accounts for bottom safe area + total navbar height + fab spacing.
  /// When [hasBottomNav] is false: accounts for bottom safe area + standard padding (16px).
  static double getFloatingBottomOffset(
    BuildContext context, {
    bool hasBottomNav = true,
    double additionalOffset = 0.0,
  }) {
    final media = MediaQuery.of(context);
    final bottomSafeArea = math.max(
      media.viewPadding.bottom,
      media.padding.bottom,
    );
    if (!hasBottomNav) {
      return bottomSafeArea + 16.0 + additionalOffset;
    }
    // When inside HomeScreen, bottomSafeArea (from MediaQuery.padding.bottom)
    // already measures the exact top edge of the custom bottom navbar (systemInset + 76.0).
    // If bottomSafeArea >= barHeight, avoid double-counting navbar height.
    if (bottomSafeArea >= barHeight) {
      return bottomSafeArea + fabSpacing + additionalOffset;
    }
    return bottomSafeArea + totalNavBarHeight + fabSpacing + additionalOffset;
  }

  // Primary navigation destinations (shown for all users)
  static const NavigationItem home = NavigationItem(
    id: 'home',
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    requiredPermission: 'dashboard.read',
  );

  static const NavigationItem events = NavigationItem(
    id: 'events',
    label: 'Events',
    icon: Icons.event_note_outlined,
    activeIcon: Icons.event_note_rounded,
    requiredPermission: 'events.read',
  );

  static const NavigationItem guests = NavigationItem(
    id: 'guests',
    label: 'Guests',
    icon: Icons.people_outline_rounded,
    activeIcon: Icons.people_rounded,
    requiredPermission: 'guests.read',
  );

  static const NavigationItem tasks = NavigationItem(
    id: 'tasks',
    label: 'Tasks',
    icon: Icons.task_alt_outlined,
    activeIcon: Icons.task_alt_rounded,
    requiredPermission: 'tasks.read',
  );

  static const NavigationItem scan = NavigationItem(
    id: 'scan',
    label: 'Scan',
    icon: Icons.qr_code_scanner_outlined,
    activeIcon: Icons.qr_code_scanner_rounded,
    requiredPermission: 'events.scan',
  );

  static const NavigationItem more = NavigationItem(
    id: 'more',
    label: 'More',
    icon: Icons.grid_view_rounded,
    activeIcon: Icons.grid_view_rounded,
  );

  static const List<NavigationItem> primaryItems = [
    home,
    events,
    guests,
    tasks,
    more,
  ];

  // Secondary destinations displayed inside More
  static const NavigationItem venues = NavigationItem(
    id: 'venues',
    label: 'Venues & Halls',
    icon: Icons.location_city_outlined,
    activeIcon: Icons.location_city_rounded,
    requiredPermission: 'venues.read',
  );

  static const NavigationItem profile = NavigationItem(
    id: 'profile',
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    requiredPermission: 'profile.read',
  );

  static const NavigationItem help = NavigationItem(
    id: 'help',
    label: 'Help & Support',
    icon: Icons.help_outline_rounded,
    activeIcon: Icons.help_rounded,
    requiredPermission: 'help.read',
  );

  static const NavigationItem staff = NavigationItem(
    id: 'staff',
    label: 'Staff Management',
    icon: Icons.badge_outlined,
    activeIcon: Icons.badge_rounded,
    requiredPermission: 'staff.read',
  );

  static const NavigationItem analytics = NavigationItem(
    id: 'analytics',
    label: 'Analytics',
    icon: Icons.bar_chart_outlined,
    activeIcon: Icons.bar_chart_rounded,
    requiredPermission: 'analytics.read',
  );

  static const NavigationItem settings = NavigationItem(
    id: 'settings',
    label: 'Settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
    requiredPermission: 'settings.read',
  );

  static const NavigationItem notifications = NavigationItem(
    id: 'notifications',
    label: 'Notifications',
    icon: Icons.notifications_outlined,
    activeIcon: Icons.notifications_rounded,
  );

  static const List<NavigationItem> secondaryItems = [
    venues,
    staff,
    profile,
    notifications,
    help,
    analytics,
    settings,
  ];

  /// Helper to filter secondary items inside the More menu by permissions or role.
  static List<NavigationItem> getPermittedSecondaryItems({
    required Set<String> permissions,
    bool isOwner = false,
    bool isStaff = false,
  }) {
    if (isStaff) {
      final list = <NavigationItem>[
        tasks,
        profile,
        notifications,
        settings,
        help,
      ];
      if (permissions.contains('venues.read') ||
          permissions.contains('venues.manage')) {
        list.insert(1, venues);
      }
      return list;
    }
    if (isOwner) return secondaryItems;
    return secondaryItems.where((item) {
      if (item.requiredPermission == null) return true;
      return permissions.contains(item.requiredPermission);
    }).toList();
  }

  static String getLocalizedLabel(BuildContext context, String id) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'notifications':
        return l10n.notificationsTitle;
      case 'home':
        return l10n.navHome;
      case 'events':
        return l10n.navEvents;
      case 'guests':
        return l10n.navGuests;
      case 'tasks':
        return l10n.navTasks;
      case 'more':
        return l10n.navMore;
      case 'profile':
        return l10n.navProfile;
      case 'help':
        return l10n.navHelp;
      case 'staff':
        return l10n.navStaff;
      case 'analytics':
        return l10n.navAnalytics;
      case 'settings':
        return l10n.navSettings;
      case 'venues':
        return Directionality.of(context) == TextDirection.rtl
            ? 'القاعات والمواقع'
            : 'Venues & Halls';
      case 'scan':
        return Directionality.of(context) == TextDirection.rtl
            ? 'مسح التذاكر'
            : 'Scan';
      default:
        return id;
    }
  }
}

class NavigationItem {
  final String id;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String? requiredPermission;

  const NavigationItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.requiredPermission,
  });

  String getLocalizedLabel(BuildContext context) =>
      AppNavigationConstants.getLocalizedLabel(context, id);
}
