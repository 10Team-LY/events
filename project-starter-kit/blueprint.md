# <Project Name> — Project Blueprint & Source of Truth

> [!IMPORTANT]
> **Source of Truth Rule for AI Agents**: ALWAYS read this file (`blueprint.md` / `doc/project-blueprint.md`) BEFORE planning, searching, or coding. DO NOT scan or re-read the entire codebase repeatedly. ALWAYS update this file immediately after completing any coding task or architectural change.

---

## 1. Overview
<One-paragraph summary of what the application does, target users, and core value proposition.>

---

## 2. Architecture & Tech Stack

### Mobile Application (`/mobile`)
- **Framework:** Flutter (Dart)
- **Architecture:** Clean Architecture + Feature-First (`lib/src/features/*`)
- **State Management:** Provider (`provider: ^6.1.2`)
- **Routing:** GoRouter (`go_router: ^14.6.2`)
- **Theming:** `AdaptiveTheme` + `AppColors` `ThemeExtension` (`context.colors.*`, Charcoal Facebook Dark Mode & Clean Light Mode)
- **Local Storage:** Drift (Reactive SQLite, Offline-First) & Flutter Secure Storage
- **Localization:** `flutter_localizations` + `intl` (Arabic RTL + English LTR first-class)

### Web Frontend (`/web`)
- **Framework:** Next.js (App Router), React 18, TypeScript, Tailwind CSS
- **Design Tokens:** Charcoal Dark Mode (`#18191A`, `#242526`, `#3A3B3C`, `#3E4042`, `#E4E6EB`) + Brand Violet (`#8B6BF7`)

### Backend (`/backend`) *(If applicable)*
- **Framework:** Django REST Framework, SimpleJWT
- **Database:** PostgreSQL
- **Async Tasks:** Celery + RabbitMQ

---

## 3. UI/UX & Engineering Conventions
- **Design System:** See [UI_UX_DESIGN_SYSTEM.md](doc/UI_UX_DESIGN_SYSTEM.md).
- **Procedures & Skills:** See [PROCEDURES_AND_SKILLS.md](doc/PROCEDURES_AND_SKILLS.md).
- **Zero `isDark` Conditionals:** Consume all colors via `context.colors.*`.
- **Universal Widgets:** Reuse `lib/src/core/widgets/*` (`AppBackButton`, `AppButton`, `ElevatedFieldCard`, `AppEmptyState`, `AppPullToRefresh`, `AppToast`, `AppKeyboardAwareSheet`, `WizardStepScaffold`, `MoreTabScaffold`).
- **Pull-to-Refresh:** Wrap lists and empty states in `AppPullToRefresh`; never place static refresh buttons in AppBars.

---

## 4. Current State & Implemented Modules
*(Update this section after every completed task.)*

### Mobile Modules
- Core Theme (`app_colors.dart`, `app_theme.dart`, `app_typography.dart`, `app_spacing.dart`, `app_radius.dart`, `theme_mode_controller.dart`) — Ready
- Core Layout & Widgets (`shell_insets.dart`, `core/widgets/*`) — Ready

### Web Modules
- Tailwind Charcoal & Brand tokens + Base Dashboard Layout — Ready

### Backend Modules
- Pending initialization
