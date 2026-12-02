# Full Project Structure Blueprint

Copy this folder layout when bootstrapping a new multi-platform project (Flutter Mobile + Next.js Web + Django REST Backend) using the same UI/UX and engineering procedures.

```text
<NewProjectRoot>/
├── AGENTS.md                                  # Root AI workspace rules (always read blueprint first, update after coding)
├── blueprint.md                               # Root source-of-truth blueprint (mirrored with doc/project-blueprint.md)
├── .agents/                                   # Agent rules, skills, and workflows
│   ├── AGENTS.md
│   ├── rules/                                 # 10 rule specs (architecture, ui-ux, flutter, solid, security, etc.)
│   ├── skills/                                # 15 domain & engineering skills (SKILL.md each)
│   └── workflows/                             # 7 step-by-step execution checklists
├── .cursor/                                   # Cursor IDE rules (.mdc), skills, and workflows
├── .agent/                                    # Numbered mobile team rules & skills (00..11)
│
├── doc/                                       # Project Documentation
│   ├── project-blueprint.md                   # Detailed architecture & current module state
│   ├── PRD.md                                 # Product Requirements Document
│   ├── API_DOCUMENTS.md                       # REST API endpoint contracts & envelopes
│   ├── UI_UX_DESIGN_SYSTEM.md                 # Complete UI/UX tokens & widget standards
│   └── PROCEDURES_AND_SKILLS.md               # Development procedures & skill index
│
├── mobile/                                    # Flutter Application (Offline-First + Feature-First Clean Arch)
│   └── <app_name>/
│       ├── pubspec.yaml
│       ├── l10n.yaml
│       ├── assets/
│       │   ├── icons/
│       │   ├── images/
│       │   ├── lotties/
│       │   └── data/
│       ├── lib/
│       │   ├── main.dart                      # Portrait lock + ThemeModeController initial theme
│       │   ├── app.dart                       # MultiProvider + AdaptiveTheme + MaterialApp.router + AppDirectionality
│       │   ├── l10n/                          # app_en.arb, app_ar.arb, generated app_localizations*.dart
│       │   └── src/
│       │       ├── routing/
│       │       │   ├── app_router.dart          # Centralized GoRouter + auth/role redirects
│       │       │   └── app_page_transition.dart # 150ms fade transition
│       │       ├── core/
│       │       │   ├── theme/                 # app_colors.dart, app_theme.dart, app_spacing.dart, app_radius.dart, app_typography.dart, theme_mode_controller.dart
│       │       │   ├── layout/                # shell_insets.dart
│       │       │   ├── constants/             # app_navigation_constants.dart
│       │       │   ├── widgets/               # Reusable UI primitives (AppButton, ElevatedFieldCard, AppBackButton, etc.)
│       │       │   ├── database/              # Drift SQLite database & DAOs
│       │       │   ├── network/               # DioClient, AuthInterceptor, ErrorInterceptor, ConnectivityMonitor, ConnectivityGate
│       │       │   ├── sync/                  # SyncService (bootstrap/delta) & OutboxService
│       │       │   ├── providers/             # AuthProvider, LocaleProvider
│       │       │   ├── models/                # Shared core models (e.g., CountryCode)
│       │       │   └── utils/                 # PhoneNormalizer, ExternalLauncher, SecureStorageService, L10n extensions
│       │       └── features/
│       │           ├── auth/                  # Login, Signup Wizard, AuthGate
│       │           ├── onboarding/            # AppStartupDecider, Intro, First-run Wizard
│       │           ├── home/                  # HomeScreen shell (IndexedStack + CustomBottomNavBar + Dashboard)
│       │           ├── settings/              # ThemeMode (Light/Dark/System), Language (EN/AR), Account
│       │           └── <domain_feature>/      # Clean Architecture feature slice:
│       │               ├── data/              # datasources/, models/, repositories/
│       │               ├── domain/            # entities/, repositories/, usecases/
│       │               └── presentation/      # controllers/, providers/, screens/, widgets/
│       └── test/
│           ├── core/
│           │   ├── architecture/              # Guardrail tests (back_button_guardrail_test, url_launcher_guardrail_test)
│           │   └── widgets/                   # Core widget tests
│           └── features/                      # Feature unit & widget tests
│
├── web/                                       # Next.js 14+ (App Router, TypeScript, Tailwind Charcoal Dark/Light)
│   └── <portal_name>/
│       ├── package.json
│       ├── tailwind.config.ts                 # Charcoal & Brand design tokens
│       ├── next.config.mjs
│       ├── app/
│       │   ├── globals.css                    # Light/Dark CSS custom properties + scrollbar
│       │   ├── layout.tsx                     # Root HTML layout
│       │   ├── (auth)/login/page.tsx
│       │   └── (dashboard)/
│       │       ├── layout.tsx                 # AppSidebar + AppHeader + animated main container
│       │       └── page.tsx
│       ├── components/
│       │   └── layout/                        # AppSidebar.tsx, AppHeader.tsx, MetricCard.tsx
│       └── lib/                               # Auth context, API client, cn() utils
│
└── backend/                                   # Django 5 + DRF + PostgreSQL + Celery + RabbitMQ (Optional/Recommended)
    ├── Dockerfile
    ├── docker-compose.yaml
    ├── requirements.txt
    └── app/
        ├── manage.py
        ├── core/                              # Settings, Celery, URLs, Health checks
        ├── accounts/                          # Custom User, JWT, Roles & Permissions
        ├── sync/                              # Bootstrap, Delta Sync, ChangeLog, Mutation Envelopes
        └── <domain_apps>/                     # Models, Services (business logic), Serializers, ViewSets, Tests
```
