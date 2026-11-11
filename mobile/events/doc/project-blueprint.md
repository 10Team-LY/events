# Project Blueprint — GuestFlow Mobile & Platform

## System Architecture & Standards

### Core Architectural Rules
1. **SOLID Principles:**
   - **S (SRP):** Single-Responsibility Principle for all classes, widgets, and services.
   - **O (OCP):** Open for extension, closed for modification via interfaces and strategy patterns.
   - **L (LSP):** Liskov Substitution Principle across repositories, storage drivers, and data sources.
   - **I (ISP):** Interface Segregation Principle using client-focused, granular interfaces.
   - **D (DIP):** Dependency Inversion Principle using abstract contracts and dependency injection.
2. **Architecture:** Clean Architecture + Feature-First (Domain, Data, Presentation layers).
3. **State Management:** BLoC / Cubit.
4. **Networking:** Dio + interceptors + abstract repository pattern.
5. **Offline-first:** Local database caching with bidirectional synchronization.

### Customizations & Skills
- `flutter-architecture`
- `flutter-ui-ux`
- `flutter-state-management`
- `flutter-networking`
- `flutter-authentication`
- `offline-first`
- `synchronization`
- `qr-checkin`
- `flutter-localization`
- `flutter-testing`
- `flutter-performance`
- `solid-principles` (Newly Added)

### Rules
- `.agents/rules/solid-principles.md` (Newly Added)
- `.agents/skills/solid-principles/SKILL.md` (Newly Added)
- `doc/SOLID_PRINCIPLES.md` (Newly Added)

### Completed Tasks
- [x] Defined SOLID design principles rule in `.agents/rules/solid-principles.md`.
- [x] Created `solid-principles` skill with guidelines in `.agents/skills/solid-principles/SKILL.md`.
- [x] Added `doc/SOLID_PRINCIPLES.md` comprehensive documentation.
- [x] Updated blueprint with SOLID principle enforcement across the GuestFlow platform.
- [x] Implemented universal bottom navigation bar (`Home`, `Events`, `Guests`, `Tasks`, `More`) with brand tokens and dimensions.
- [x] Created `RoleGate` widget for granular role- and permission-based visibility of components on pages.
- [x] Built state-preserving shell using `IndexedStack` and `NavigationProvider` for zero-latency tab switching.
- [x] Implemented reusable subtle 150ms fade transitions (`AppPageTransition.fade`) for GoRouter routes.
- [x] Added `MoreMenuBottomSheet` for secondary destinations (`Profile`, `Help`, `Staff Management`, `Analytics`, `Settings`).
- [x] Added server permissions and role persistence in `SecureStorageService` and `AuthProvider`.
- [x] Created `MoreTabScaffold`: Standard reusable scaffold for all secondary "More" tabs with hardware-accelerated 250ms entrance animation, adaptive dark/light theme, and back navigation.
- [x] Implemented `SettingsScreen` with interactive Arabic/English language selector cards (RTL/LTR badges, visual indicators) and 3-way theme mode selector (Light/Dark/System + adaptive switch).
- [x] Registered GoRouter route `/settings` with navigation helpers (`AppRouter.pushSettings(context)` and `context.pushSettings()`), integrating with `MoreMenuBottomSheet`.
- [x] Fixed `app_theme.dart` type mismatch by updating `cardTheme` from `CardTheme` to `CardThemeData` in light and dark themes.
- [x] Added optional `TextEditingController? controller` parameter to `AppTextField` core widget.
- [x] Fixed `MobileScannerController` torch listener in `QRScannerView` to observe `MobileScannerState` directly for `mobile_scanner: ^6.0.4`.
- [x] Made `isCompleted` optional in `DashboardProvider.toggleTask` with default toggle behavior, and updated `TasksView` to pass `!task.isCompleted`.
- [x] Fixed `BorderSide` in `CreateEventDialog` and replaced undefined `loadInitial` with `loadDashboard` in `DashboardProvider`.
- [x] Fixed non-const `DateTime` initialization in `dashboard_test.dart`.

### File Structure (Navigation & Home Feature)
- `lib/src/core/constants/app_navigation_constants.dart`: Design tokens, dimensions, primary & secondary navigation items.
- `lib/src/core/widgets/app_text_field.dart`: Reusable form text field supporting `controller`, `initialValue`, focus nodes, and theme styling.
- `lib/src/core/widgets/role_gate.dart`: Declarative role (`isOwner`, `requiredRole`) and permission (`requiredPermission`) UI gate.
- `lib/src/core/widgets/more_tab_scaffold.dart`: Reusable standard scaffold for secondary tabs with smooth entrance animation and theme adaptivity.
- `lib/src/routing/app_page_transition.dart`: 150ms fade page transition utility for GoRouter.
- `lib/src/routing/app_router.dart`: Router configuration with `/settings` route and `pushSettings` helper.
- `lib/src/features/home/presentation/home_screen.dart`: Main shell with `IndexedStack` and `CustomBottomNavBar`.
- `lib/src/features/home/presentation/providers/navigation_provider.dart`: Active tab state manager.
- `lib/src/features/home/presentation/widgets/custom_bottom_nav_bar.dart`: Floating bottom navigation bar.
- `lib/src/features/home/presentation/widgets/more_menu_bottom_sheet.dart`: Secondary destinations modal sheet.
- `lib/src/features/home/presentation/views/dashboard_view.dart`: Dashboard home tab with metrics and role-gated sections.
- `lib/src/features/home/presentation/views/qr_scanner_view.dart`: Mobile scanner view with reactive torch toggle and camera flip.
- `lib/src/features/home/presentation/views/events_view.dart`: Events list view with owner action gating.
- `lib/src/features/home/presentation/views/guests_view.dart`: Guests list view with status indicators and export gate.
- `lib/src/features/home/presentation/views/tasks_view.dart`: Tasks tracking view.
- `lib/src/features/settings/presentation/settings_screen.dart`: Settings page with language selection and theme mode switcher.
