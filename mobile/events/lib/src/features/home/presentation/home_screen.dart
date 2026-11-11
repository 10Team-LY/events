import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/providers/auth_provider.dart';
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
    return ChangeNotifierProvider(
      create: (_) => NavigationProvider(),
      child: const _HomeScreenContent(),
    );
  }
}

class _HomeScreenContent extends StatelessWidget {
  const _HomeScreenContent();

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isStaff = authProvider.isStaff;

    final navProvider = context.watch<NavigationProvider>();
    final currentIndex = navProvider.currentIndex;

    final views = [
      const DashboardView(),
      const EventsView(),
      if (!isStaff) const GuestsView(),
      const TasksView(),
    ];

    final clampedIndex = currentIndex.clamp(0, views.length - 1);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: clampedIndex,
        children: views,
      ),
      bottomNavigationBar: const CustomBottomNavBar(),
    );
  }
}

