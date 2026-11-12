# GuestFlow - Project Blueprint & Source of Truth

> [!IMPORTANT]
> **Source of Truth Rule for AI Agents**: ALWAYS read this file (`doc/project-blueprint.md` / `blueprint.md`) BEFORE planning, searching, or coding. DO NOT scan or re-read the entire codebase repeatedly. ALWAYS update this file immediately after completing any coding task or architectural change.

---

## 1. Overview
GuestFlow is a cloud-based SaaS platform for event management and digital invitations. It digitizes the event lifecycle with digital RSVPs, QR-based check-ins, web portals, and a mobile app for gate staff (Offline-First).

---

## 2. Architecture & Tech Stack

### Backend (`/backend` or `/app`)
- **Framework:** Python 3.12, Django 5.2 LTS, Django REST Framework (DRF), SimpleJWT
- **Database:** PostgreSQL 16
- **Task Queue & Broker:** Celery 5.6 + RabbitMQ 3.13
- **Web Server:** Gunicorn
- **Containerization:** Docker & Docker Compose

### Web Frontend (`/web`)
- **Framework:** Next.js + Tailwind CSS
- **Features:** Event management, organizer dashboard, digital RSVPs

### Mobile Application (`/mobile`)
- **Framework:** Flutter (Dart)
- **Architecture:** Clean Architecture + Feature-First (`lib/features/*`)
- **State Management:** Provider (`provider: ^6.1.2`)
- **Routing:** GoRouter
- **Storage:** Drift (Reactive SQLite, Offline-First) & Flutter Secure Storage
- **Role:** Gate Check-in Staff & Organizer workflows

---

## 3. Project Structure

```
GuestFlow/
├── backend/                  # Django REST API Backend
│   ├── app/
│   │   ├── core/             # Project config, settings, WSGI, ASGI, Celery
│   │   ├── accounts/         # Custom User (Admin, Organizer, Staff), Auth & JWT
│   │   ├── events/           # Events, Tables, Guests, QR Tokens, CheckInLogs
│   │   └── manage.py
│   ├── docker-compose.yaml
│   ├── Dockerfile
│   └── requirements.txt
├── web/                      # Next.js Web Frontend
├── mobile/                   # Flutter Mobile App
├── doc/                      # Project Documentation
│   ├── PRD.md                # Product Requirements Document
│   ├── PRODUCT_OVERVIEW.md   # High-level product summary
│   ├── project-blueprint.md  # Detailed architecture & state (Mirrored with /blueprint.md)
│   └── API_DOCUMENTS.md      # API specifications & contracts
├── .agents/                  # Agent Roles, Rules, Skills & Workflows
│   ├── rules/
│   ├── skills/
│   └── workflows/
├── AGENTS.md                 # Agent guidelines
└── blueprint.md              # Root blueprint reference
```

---

## 4. Current State & Implemented Modules

### Backend Modules
- **Docker Infrastructure:** Configured & verified (`web`, `celery_worker`, `db`, `rabbitmq`). `entrypoint.sh` outside bind mount. Gunicorn configured with `--reload` for live-reloading in development.
- **Superuser Initialization:** `python manage.py init_admin` provisions admin user on boot.
- **Accounts App:** Custom User model (`admin`, `organizer`, `owner`, `staff`), JWT auth (`UnifiedLoginSerializer`, `TenantJWTAuthentication`), user CRUD viewsets.
- **Role & Granular Permissions System:**
  - `accounts/permissions_service.py`: Standard 13-permission catalog (`PermissionCode`), `RolePermissionsService` for role normalization (`owner`, `staff`, `admin`) and permission resolution.
  - `POST /api/public/accounts/login/`: Updated to return granular `permissions` list, normalized `role` (`owner`/`staff`), and `tenant_slug`.
  - `GET /api/accounts/me/` & `GET /api/public/accounts/me/`: New profile & permissions endpoint returning dynamic role, permissions, and tenant context.
  - `accounts/authentication.py`: Enhanced `TenantJWTAuthentication` to allow tenant-scoped Bearer token authentication on public user profile endpoints.
- **Events & Guests Backend Implementation (Phase 1 Completed):**
  - Registered `guests` in `TENANT_APPS` in `core/settings.py` (strict one-way dependency `guests -> events`).
  - Preserved `Guest` model in `events/models.py` with backward compatibility properties (`is_confirmed`, `confirmed_at`).
  - Extended `Event` with `assigned_staff` (ManyToManyField to User with role='staff') and `status` (`upcoming`, `live`, `finished`, `cancelled`).
  - Created `Task` model (FK `Event`, `assigned_to`, `due_date`, `is_completed`, `completed_at`, `priority`: `low`/`medium`/`high`).
  - Created `StaffShift` model (FK `Event`, `staff`, `gate_name`, `start_time`, `end_time`, `instructions`).
  - Extended `CheckInLog` with unique indexed `idempotency_key` (UUID), `scanned_at`, and `device_info` for offline synchronization.
  - Extended `Guest` model with UUID `qr_token`, `rsvp_status` (`pending`/`confirmed`/`declined`), `rsvp_sent_at`, `rsvp_responded_at`, `confirmed_companions`, `whatsapp_status` (`not_sent`/`queued`/`sent`/`delivered`/`failed`), `whatsapp_error`, `whatsapp_sent_at`, `source` (`manual`/`import`), `unique_event_phone` constraint, and composite indexes on `(event, rsvp_status)` and `(event, whatsapp_status)`.
  - Created safe 3-step migration sequence (`0003_add_event_task_shift_and_guest_fields.py`, `0004_backfill_uuid_and_statuses.py`, `0005_enforce_constraints_and_indexes.py`) ensuring non-destructive UUID conversion and zero data loss.
- **Venue (Hall) Feature (Completed):**
  - Created `Venue` model in `events/models.py` (`name`, `description`, `address`, `city`, `latitude`, `longitude`, `maps_url`, `capacity`, `contact_phone`, `is_active`, `created_at`, `updated_at`) with `UniqueConstraint(fields=['name', 'city'])` per tenant.
  - Linked `Event` to `Venue` via nullable `venue` ForeignKey (SET_NULL). Kept `venue_name` with auto-copy from `venue.name` on save.
  - Created safe migration `0006_create_venue_and_link_to_event.py`.
  - Implemented `VenueSerializer` (with latitude/longitude [-90,90]/[-180,180] and phone format validation), `VenueNestedSerializer` (including gates), and updated `EventSerializer` to accept `venue` ID on write and return nested `venue` on read.
  - Implemented `VenueViewSet` at `/api/events/venues/` with role permissions (`IsOrganizerOrStaffVenuePermission`), filtering by `is_active`, `city`, search by `name`/`address`, pagination, and delete protection preventing deletion of venues linked to events.
  - Comprehensive unit test suite added in `events/tests.py` (Organizer CRUD, staff scoping/read-only, unique constraints, coordinates/phone validation, event auto-copy, and delete protection).
  - Fixed Django system check `(admin.E116)` in `events/admin.py` by replacing property `is_confirmed` with database field `rsvp_status` in `GuestAdmin.list_filter`; added `TaskAdmin` and `StaffShiftAdmin`; updated `EventSerializer.get_confirmed_count` and `GuestConfirmView` `update_fields` for `rsvp_status`.
  - Preserved `generate_qr_token()` helper in `events/models.py` for backward compatibility with Django migration `0002_alter_guest_qr_token.py`.
- **Staff Management & Security Architecture (Completed):**
  - **User Model Additions (`accounts/models.py`):** Added `full_name`, `must_change_password`, `temp_password_expires_at`, `disabled_at`, `invited_at`, `token_version` (session revocation), auto-sync of name in `save()`, derived `status` property (`invited`/`active`/`disabled`), and `UniqueConstraint(fields=['phone_number'], condition=Q(phone_number__gt=''), name='unique_tenant_user_phone')`.
  - **Database Migration:** Safe migration `0004_add_staff_management_fields.py`.
  - **JWT Session Revocation (`accounts/authentication.py`):** Enhanced `TenantJWTAuthentication` to check `user.is_active` and compare `validated_token['token_version']` against `user.token_version`. Instant `401 Unauthorized` (`user_inactive` / `token_revoked`) triggers client-side local cache wipe and logout.
  - **Staff Service & Password Security (`accounts/staff_service.py`):** Cryptographically secure, human-readable 10-char temporary password generator (`[2-9a-km-zA-HJ-NP-Z]`). Atomic `assign_staff_to_events` and `assign_staff_to_event` ensuring consistency between staff and event relationships.
  - **Serializers (`accounts/serializers.py`):** `StaffListSerializer` (with assigned events count and derived status), `StaffDetailSerializer` (nested assigned events), `StaffCreateSerializer` (with tenant and global `UserDirectory` phone uniqueness checks), `StaffUpdateSerializer`, and `ChangePasswordSerializer`.
  - **Staff API ViewSet (`accounts/staff_views.py`):** `StaffViewSet` at `/api/accounts/staff/` (Owner/Organizer only): list (Arabic search, status filters, event scoping), create (returns `temporary_password` once, never logged or stored in plain text), retrieve, partial_update, deactivate, activate, reset-password, assign-events, and delete protection (returns `409 Conflict` with `code="staff_has_history"` if check-in logs or history exist).
  - **Forced First-Login Change Password:** Endpoint `POST /api/accounts/change-password/` validates old temporary password, updates password, clears `must_change_password`, bumps `token_version`, and issues fresh tokens.
  - **Sync Isolation:** Staff rows and updates are synced exclusively to organizer/owner devices; gate staff devices are strictly restricted to assigned events and tickets.
  - **Comprehensive Unit Tests (`accounts/tests_staff.py`):** Complete test suite covering password generation, hashing, one-time disclosure, 401 token revocation, 409 delete protection, phone normalization, and tenant isolation.
- **API Documentation:** Maintained in `doc/API_DOCUMENTS.md`.

### Mobile Application
- Architecture guidelines established in `.agents/rules/` and `AGENTS.md`.
- Clean Architecture + Feature-First (`lib/src/features/*`) + Provider state management.
- Bottom Navigation Bar (`Home`, `Events`, `Guests`, `Tasks`, `More`) with zero-latency tab preservation (`IndexedStack`).
- **Facebook Dark Mode Design System:** Introduced rich charcoal Facebook-style dark mode palette (`#18191A` canvas, `#242526` surface cards, `#3A3B3C` elevated inputs, `#3E4042` dividers, `#E4E6EB` primary text, `#B0B3B8` secondary text, `#8B6BF7` accessible brand purple).
- **Login Screen UI/UX Overhaul:** Removed blurry glassmorphism and background blobs; unified visual style with Home page using solid theme-adaptive elevated cards (`#242526` dark / `#FFFFFF` light, 20px radius), crisp `AppTextField` and `AppPasswordField`, clear high-contrast states; theme toggle removed, retaining only `LanguageToggle`.
- **Signup Wizard Screen UI/UX Overhaul:** Refactored all 3 wizard steps into matching elevated solid cards (`#242526` dark / `#FFFFFF` light) matching Login and Home screens; removed both theme and language toggles per UX requirements; cleaned up AppBar with back/close and centered logo; enhanced `AppSegmentedControl` with bidirectional RTL sliding animation.
- **Home Page Dark Mode Fix:** Fully adapted `DashboardView`, `EventsView`, `GuestsView`, `TasksView`, `CustomBottomNavBar`, and `MoreMenuBottomSheet` to dynamically observe and switch between Facebook dark mode and modern light mode seamlessly.
- Reusable `MoreTabScaffold`: Standard reusable scaffold for secondary destinations with 250ms entrance animation, adaptive dark/light theme, and directional back navigation.
- `SettingsScreen` UI/UX Overhaul: Streamlined, beautiful and minimal settings screen aligned with Facebook dark/light tokens (`#242526`, `#3E4042`, `#E4E6EB`, `#B0B3B8`, `#6C4CE8`). Zero new widget files created (reduced from 666 down to 461 lines). Features clean workspace/profile hero card with dynamic role badge and live "SQLite Local-First Ready" indicator, side-by-side bilingual language selector with haptics (`HapticFeedback.selectionClick()`), unified 3-way theme selector (`Light`, `Dark`, `System`), compact grouped Drift storage/system info card, and confirmation logout modal.
- GoRouter navigation: `/settings` route with `AppRouter.pushSettings(context)` and `context.pushSettings()` helpers.
- **Home Dashboard & Offline Gate Check-in Implementation (Completed):**
  - **Dependencies Setup:** Added `drift: ^2.24.0`, `drift_flutter: ^0.2.0`, `mobile_scanner: ^6.0.4`, `connectivity_plus: ^6.1.1`, and dev dependencies `drift_dev: ^2.24.0`, `build_runner: ^2.4.13` to `mobile/events/pubspec.yaml`.
  - **API Constants:** Added `eventsDashboard`, `events`, `venues`, `tasks`, `staffMyShift`, `checkIn`, `checkInSync`, `guestLookup` to `lib/src/core/network/api_constants.dart`.
  - **Data Models:** Created `VenueModel`, `EventSummaryModel`, `TaskModel`, `StaffShiftModel`, `AttentionItemModel`, `DashboardModel` (`DashboardCounts`, `DashboardPercentages`), and `SyncModels` (`SyncItemPayload`, `SyncResultItem`, `GuestLookupItem`) under `lib/src/features/home/data/models/`.
  - **Drift Local Database:** Implemented reactive SQLite schema in `lib/src/core/database/app_database.dart` (`CachedEvents`, `CachedGuests`, `PendingScans`) with indexed QR tokens and UUID idempotency keys.
  - **Offline Sync & Scanning Service:** Implemented `CheckInSyncService` (`lib/src/features/home/data/services/check_in_sync_service.dart`) with local validation (sub-50ms), duplicate detection, and connectivity-triggered batch background sync with exponential backoff.
  - **Repositories & Providers:** Implemented `DashboardRepository` and `DashboardProvider` (`lib/src/features/home/presentation/providers/dashboard_provider.dart`) supporting event switching, 30s auto-refresh when live, optimistic task toggling, and offline sync counts.
  - **Interactive Dialogs:** Implemented `EventVenueDialog`, `EventSummaryDialog`, `NeedsAttentionDialog`, `TasksAndShiftDialog`, `EventSelectorDialog`, and `ManualLookupDialog` under `lib/src/features/home/presentation/dialogs/`.
  - **QR Scanner View & Confirmation Sheet:** Implemented `QRScannerView` (`lib/src/features/home/presentation/views/qr_scanner_view.dart`) using `mobile_scanner`, centered scan frame, torch toggle, camera switcher, companion counter modal, and instant Drift check-in.
  - **Home Dashboard UI (`dashboard_view.dart`):** Refactored with workspace header, tenant badge, live sync status indicator, dynamic hero banner, 2-column Facebook dark mode `ElevatedFieldCard` grid (Event & Venue, Attendance Progress, Needs Attention, Today's Shift / Tasks), RoleGate-filtered quick action chips, and a sync-badged floating action button.
  - **App Injection:** Registered `AppDatabase`, `DashboardRepository`, `CheckInSyncService`, and `DashboardProvider` in `lib/app.dart`.
  - **Unit Tests:** Created test suite in `test/features/home/dashboard_test.dart` verifying models, calculations, and sync payloads.
- **Venue-First Workflow & Event Dropdown Selection (Completed):**
  - **Venue-First Architecture:** Enforced domain rule that venues must exist before events can be scheduled (`Tenant -> Venue -> Event -> Guests/Tables`).
  - **Two-Step Onboarding Empty State:** `DashboardView` and `EventsView` dynamically show "Step 1: Create First Venue" when 0 venues exist, transitioning to "Step 2: Create First Event" once venues are present.
  - **`CreateVenueDialog`:** Implemented modal for creating venues (`name`, `address`, `city`, `capacity`, `contactPhone`, `mapsUrl`, `description`) with validation and toast feedback.
  - **`CreateEventDialog` Dropdown Selection:** Replaced free-text venue inputs with a selectable Venue dropdown list, including an inline `+ Add New Venue` shortcut that opens `CreateVenueDialog` and auto-selects the newly created venue.
  - **Repository & Provider:** Extended `DashboardRepository` and `DashboardProvider` with `createVenue(...)` and cached `venues` state.
- **Venue Location & Organizer Onboarding Stepper Flow (Completed):**
  - **Maps & Location Helper (`events/maps.py`):** URL-encoded computed directions URLs (Google, Apple, Waze, and Google View) and SSRF-hardened link resolver with host allowlisting and redirect validation (zero external API cost).
  - **Venue Model Location Fields:** Added `place_id`, `maps_source_url`, `location_source`, and `location_confirmed_at` to `Venue` model with migration `0007_add_venue_location_fields.py` (linearized after `0007_rename_events_gues...` to prevent leaf node conflicts).
  - **Link Resolver Endpoint:** Added `POST /api/events/venues/resolve-map-link/` (Organizer-only, throttled to 20/min) returning coordinates from Google short and long links.
  - **Staff Assignment Endpoint:** Added `POST /api/events/events/{id}/assign-staff/` on `EventViewSet`.
  - **Onboarding Status Endpoint:** Added `GET /api/accounts/onboarding-status/` returning real counts and `needs_onboarding` flag (gate staff always `needs_onboarding: false`).
  - **Bulk Guest Creation Endpoint:** Created `guests` app view and URLs mounted at `POST /api/guests/bulk-create/` with duplicate phone detection in a single atomic transaction.
  - **Mobile Dependencies:** Added `maplibre_gl: ^0.20.0`, `url_launcher: ^6.3.1`, and `geolocator: ^13.0.2` to `pubspec.yaml` (100% free OpenFreeMap vector tiles stack; Google Maps SDK removed).
  - **Interactive Map Location Picker:** Implemented `VenueMapPicker` (`lib/src/features/venues/presentation/widgets/venue_map_picker.dart`) with fixed center pin drag, phone GPS button, paste link field with server resolve, and live coordinates badge. Features instant mount emission via `addPostFrameCallback`, 6-decimal-place coordinate rounding, and `EagerGestureRecognizer` for seamless touch handling inside scroll views.
  - **OpenFreeMap & Backend Geo Stack (Phase 5 Completed):**
    - Created `events/text_utils.py` with `normalize_arabic_text()` (strips Harakat/Tatweel, unifies Alef variants, Ta Marbuta, Alef Maqsura, lowercases Latin, collapses whitespace).
    - Added `name_normalized` to `Venue` model with auto-indexing, auto-population on `save()`, and migration `0008_add_venue_name_normalized.py` with data backfill.
    - Updated `VenueViewSet.get_queryset()` to filter using `name_normalized__icontains=normalize_arabic_text(search)`.
    - Implemented `GET /api/events/venues/map/` action returning GeoJSON `FeatureCollection` with role scoping (organizer sees all active tenant venues; staff sees assigned events only) and optional `bbox` query param.
    - Created `events/geo.py` with `GeoSearchProvider` and implemented `GET /api/geo/search/` proxying to Photon with 30 req/min throttling, 24-hour caching, min 3 chars validation, and degraded response fallback (never 500).
    - Added unit test suite `VenueMapOverlayAndGeoSearchTestCase` covering GeoJSON structure, staff scoping, tenant isolation, Arabic normalization, and Photon proxy caching & degradation.
  - **Reusable Map Widgets & MapLibre Integration (Phase 3 Completed):**
    - Created `AppMapView` (`lib/src/core/map/widgets/app_map_view.dart`) thin wrapper around MapLibreMap with style management, camera control (`trackCameraPosition: true`, `onCameraIdle`), gesture priority, and visible attribution.
    - Created `VenueLocation` data model (`lib/src/core/map/models/venue_location.dart`).
    - Implemented `LocationPickerScreen` (`lib/src/core/map/screens/location_picker_screen.dart`) with dual modes: Edit Mode (fixed center pin, GPS, venues clustered overlay, address input) and View Mode (marker only, external direction launchers for Google/Apple/Waze via `url_launcher`). Removed impractical link pasting and resolve buttons from the mobile UI.
    - Refactored `VenueMapPicker` to embed `AppMapView` and support full-screen expansion modal while preserving clean map coordinates without link pasting or resolve buttons.
    - Extended `ApiConstants` and `DashboardRepository` with `venuesMap` and `geoSearch`.
  - **In-Map Search & Offline Fallback (Phase 4 Completed):**
    - Implemented `normalizeArabicText` (`lib/src/core/utils/arabic_text_utils.dart`) in Dart mirroring backend logic.
    - Created `MapSearchBar` (`lib/src/core/map/widgets/map_search_bar.dart`) with instant local "My Venues" search and 400ms debounced Photon "Places" search with `CancelToken` and graceful degradation notice.
    - Created `MapOfflineFallback` (`lib/src/core/map/widgets/map_offline_fallback.dart`) offering GPS capture and manual coordinate confirmation so venue creation is never blocked.
    - Integrated search and offline fallback into `LocationPickerScreen`.
  - **Shared Wizard Scaffold:** Implemented `WizardStepScaffold` styled to match the signup screen (`ElevatedFieldCard`, `AppProgressBar`, `AppButton`, `AppTextField`).
  - **Organizer Onboarding Wizard Screen:** Implemented `OrganizerOnboardingWizardScreen` with Step 1 (Venue - Mandatory), Step 2 (Event - Skippable), Step 3 (Guests - Skippable, conditionally hidden if Step 2 skipped), Step 4 (Staff - Skippable), and Step 5 (Done Screen).
  - **AuthGate & Router Integration:** Gate staff bypass onboarding to `HomeScreen`; organizers with 0 venues are routed to `/organizer-onboarding`. Once a venue exists, onboarding is never forced again.
  - **Home Dashboard Setup Checklist Cards:** Integrated non-blocking setup checklist cards in `DashboardView` guiding organizers through skipped steps.
  - **Full Arabic (RTL) & English Internationalization (Completed):**
    - Enhanced ARB resource catalogs (`app_ar.arb` and `app_en.arb`) with 85+ localization keys covering all mobile views, dialogs, map components, and setup wizards.
    - Standardized localization calls across all screens, views, dialogs, and widgets using the robust `final l10n = AppLocalizations.of(context)!;` pattern for 100% compilation safety and stability against Flutter code generation overwrites.
    - Created standalone utility extension `lib/src/core/utils/l10n_extensions.dart` providing permanent `AppLocalizationsX` extension on `BuildContext`.
    - Localized primary and secondary navigation (`CustomBottomNavBar`, `MoreMenuBottomSheet`, `AppNavigationConstants.getLocalizedLabel`).
    - Localized Home dashboard (`DashboardView`): hero banner lifecycle tags, 2-column Facebook metric cards, RoleGate-filtered quick action chips, setup checklist banners, empty states, and ticket scan actions.
    - Localized tab views: `EventsView`, `GuestsView`, `TasksView`, and `QRScannerView` (including confirmation modal and companion counters).
    - Localized modal dialogs: `CreateVenueDialog` and `CreateEventDialog` (with Arabic date/time formatting, dropdown options, and toast messages).
    - Localized map components: `LocationPickerScreen`, `MapSearchBar`, `MapOfflineFallback`, and `VenueMapPicker`.
    - Localized `OrganizerOnboardingWizardScreen` across all 5 stepper steps.
    - Global RTL mirroring verified via `AppDirectionality` wrapper on `MaterialApp`.
  - **Automated Tests & Robustness:** Added comprehensive test suite in `events/tests.py` covering coordinate validation (including high-precision GPS floats auto-rounded via `to_internal_value`), domestic phone validation (`05...`, `09...`), URL helpers, resolver SSRF checks, onboarding status, and bulk guest creation.
  - **Dashboard Hub Tiles & Venues Hub Feature (Completed):**
    - **Backend Single-Trip Aggregated Dashboard (`GET /api/events/dashboard/`):**
      - Implemented `DashboardView` (`backend/app/events/dashboard_view.py`) providing a single-trip aggregated payload with `hub_summary` (upcoming events count, next event countdown and status label, active venues count, and missing location warning count), attendee metrics, needs-attention items, and tasks (with `Event.is_live` helper properties).
      - Added role scoping: `venues` hub summary is provided exclusively for Owner/Organizer/Admin roles and omitted for Staff roles.
      - Updated `VenueSerializer` with `events_count` (integer annotation) and `has_location` (boolean); implemented `TaskSerializer` and `StaffShiftSerializer` for dashboard tasks and staff shift schedules.
      - Enforced deletion policy in `VenueViewSet.destroy()`: returns `409 Conflict` (`venue_in_use`) if a venue is associated with one or more events, preventing accidental referential integrity breaks while supporting archiving via `is_active=false`.
      - Added test suite `DashboardAndVenueHubTestCase` in `events/tests.py` verifying aggregated data, role scoping, and 409 delete blockage.
    - **Mobile Dashboard Hub Tiles (`HubTilesGrid` & `HubTile`):**
      - Created `WaveCurvePainter` with canvas mirroring for RTL and varying wave phases per tile.
      - Created `HubTile` building on `ElevatedFieldCard` with micro-scale press feedback, brand accents (`AppColors.accentEvent` and `AppColors.accentVenue`), primary KPI count, and dynamic status badges (`Live Now`, `Starts Today`, `In N days: Title`).
      - Integrated `HubTilesGrid` at the top of `DashboardView`, supporting role-based visibility (`RoleGate`), zero-request navigation (`NavigationProvider.setIndex(1)` for Events, `/venues` route for Venues), and bilingual localization (Arabic/English).
    - **Venues Hub Screen (`/venues`):**
      - Created `VenuesHubScreen` (`lib/src/features/venues/presentation/screens/venues_hub_screen.dart`) featuring a synchronized MapLibre vector map and `DraggableScrollableSheet` list view.
      - Implemented `VenuesProvider` (`lib/src/features/venues/presentation/providers/venues_provider.dart`) managing venue loading, filter chips (`All`, `Active`, `Archived`, `Needs Location`), and real-time Arabic-normalized search (`normalizeArabicText`).
      - Implemented `VenueListItem` with capacity badge, linked events count, missing location alerts, and popup actions.
      - Implemented `VenueDetailsSheet` with full metadata and directions launcher.
      - Implemented `VenueShareSheet` for one-tap WhatsApp sharing, copy link, and Google/Apple/Waze navigation shortcuts.
      - Implemented `VenueFormScreen` for creating and editing venues with integrated `VenueMapPicker` (with safe controller lifecycle management and unmount guards to prevent double-disposal exceptions).
      - Added 409 Conflict handling on venue deletion: automatically prompts the user to Archive the venue instead when linked events exist.
      - Registered `/venues` in `AppRouter` and added "Venues and Halls" entry in the More menu bottom sheet.
    - **Request Minimization & Aggregation Architecture:**
      - Documented comprehensive guidelines in `.agents/skills/flutter-networking/SKILL.md` covering single-trip aggregation endpoints, in-memory derivation across multi-view screens, zero-request tab switching, debounced search with `CancelToken`, and live-only polling.
  - **First-Launch Introduction Screen Optimization (`IntroScreen` - Completed):**
    - Refactored `onboarding_screen.dart` to `IntroScreen` (with `typedef OnboardingScreen = IntroScreen` backward-compatibility alias).
    - Removed outdated glassmorphism and replaced with Facebook dark mode tokens (`AppColors.darkScaffold`, `#18191A`, `#242526`) and static wave curve background (`WaveCurvePainter`).
    - Implemented 3 crisp vector illustrations via `CustomPainter` in `intro_illustrations.dart` (Event & Venue management, WhatsApp QR invites, Offline gate scanner).
    - Added persistent top-corner `LanguageToggle` (start) and animated `Skip` button (end, hidden on slide 3).
    - Added bottom synchronized `AppProgressBar` indicator and a single primary `AppButton` ("Next" / "Get Started") navigating to `/auth` (`RouteNames.authGate`), where users can sign in or create an account.
    - Guarded `SignupWizardScreen` close button with `context.canPop()` and added `PopScope` to handle hardware/gesture back safely without `GoError: There is nothing to pop`.
    - Wrapped slides in adaptive scroll layout to ensure zero overflow on small screens (320x568) and high text scaling (200%).
    - Fixed RTL margin bias in `AppProgressBar` using `EdgeInsetsDirectional.only(end: ...)`.
    - Added comprehensive widget test suite in `test/features/onboarding/intro_screen_test.dart` (100% pass).
  - **Core Widgets Hardening & Intrinsic Dimensions Resolution (Completed):**
    - Resolved `LayoutBuilder does not support returning intrinsic dimensions` and `Null check operator used on a null value` in `AppPullToRefresh` (`app_pull_to_refresh.dart`) and `AppButton` (`app_button.dart`).
    - Replaced `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)` inside `AppPullToRefresh` with `LayoutBuilder` + `SingleChildScrollView(physics: AlwaysScrollableScrollPhysics())` + `ConstrainedBox(minHeight: constraints.maxHeight, minWidth: constraints.maxWidth)`. This ensures non-scrollable children (like `AppEmptyState`) expand across the viewport and pull-to-refresh works reliably without triggering intrinsic height measurement crashes.
    - Removed `LayoutBuilder` from universal widget `AppButton`, enabling `AppButton` to reside safely within any parent measuring intrinsic dimensions (`IntrinsicHeight`, `IntrinsicWidth`, slivers, dialogs). Wrapped button text in `Flexible` with `TextOverflow.ellipsis` to prevent flex overflow.
    - Updated `AppEmptyState` primary CTA button constraint to `maxWidth: 280`.
    - Added widget tests in `test/src/core/widgets/app_pull_to_refresh_test.dart` verifying `AppPullToRefresh` with empty states and `AppButton` inside intrinsic containers (27/27 tests passing).
  - **Dashboard Model Compatibility & Strong Typing (Completed):**
    - Added `totalGuests` and `confirmedGuests` alias getters to `DashboardCounts` in `dashboard_model.dart` for seamless interoperability with `totalInvited` and `confirmed`.
    - Strongly typed `data` as `DashboardModel? data` in `DashboardView._buildSetupChecklistCard` and `_buildTwoColumnGrid`, resolving runtime `NoSuchMethodError: Class 'DashboardCounts' has no instance getter 'totalGuests'`.
    - Added unit test suite in `test/features/home/dashboard_counts_test.dart` (100% pass, 29/29 tests).
  - **Unified Continuous Dashboard Layout for Zero-Event States (Completed):**
    - Eliminated disconnected full-screen empty state replacement on the Dashboard when `events.isEmpty`.
    - All core dashboard components remain fully rendered at all times: Top Hub Tiles (`HubTilesGrid`), Hero Welcome Banner (`_buildHeroBanner`), 2-Column Responsive Metric Tiles (`_buildTwoColumnGrid`), and Quick Actions (`_buildQuickActions`).
    - The inline setup card (`_buildSetupChecklistCard`) guides the organizer directly on the dashboard without mentioning venue creation (venue creation is strictly mandatory in post-login onboarding), prompting "Create First Event" (`CreateEventDialog`) when zero events exist, advancing to "Add Guests" and "Send Invitations" as the event lifecycle progresses.
    - Updated `DashboardProvider.loadDashboard()` and `refresh()` to continue fetching `/api/events/dashboard/` when `_events.isEmpty`, populating `hub_summary` (active venues, etc.) and maintaining `DashboardStatus.success`.
    - Added dedicated widget test suite in `test/features/home/dashboard_zero_events_test.dart` (100% pass, 30/30 tests).
  - **Venues Map Layers & Google Maps-Style Search Bar (Completed):**
    - **Backend Coordinate Hardening (`backend/app/events`):** Configured `latitude` and `longitude` in `VenueSerializer` and `VenueNestedSerializer` with `coerce_to_string=False` so coordinates are serialized as numerical floats in API payloads rather than strings. Added unit test coverage `test_venue_coordinates_serialized_as_numbers` and `test_venue_map_layer_endpoint_returns_geojson` in `events/tests.py`.
    - **Runtime Pin Generation (`MapPinBitmapGenerator`):** Implemented `MapPinBitmapGenerator` (`lib/src/core/map/utils/map_pin_bitmap_generator.dart`) producing crisp high-DPI teardrop pins at runtime via Flutter `Canvas` (`venue_pin_amber` #F59E0B, `venue_pin_selected` #7C3AED with glow ring, and `venue_pin_archived` #64748B), eliminating blurry scaling or missing asset bundle errors across screen densities.
    - **Centralized Venue Map Layer Controller (`MapVenuesLayerController`):** Created `MapVenuesLayerController` (`lib/src/core/map/controllers/map_venues_layer_controller.dart`) owning MapLibre GeoJSON source creation (`cluster: true, clusterRadius: 50, clusterMaxZoom: 14`), cluster circle layers with count badges, unclustered venue symbol pins, haloed venue name labels (minzoom 12.0), camera bounds fitting (`CameraUpdate.newLatLngBounds`), zoom controls, and idempotent style reload handling across theme toggles.
    - **Global Google Maps-Style Floating Search Bar (`MapFloatingSearchBar`):** Implemented `MapFloatingSearchBar` (`lib/src/core/widgets/map_floating_search_bar.dart`) in global core widgets: rests as a sleek floating search pill on top of the map, smoothly expands on tap to raise the soft keyboard with auto-focus, lists real-time "My Venues" (instant Arabic-normalized matching) and debounced "Places & Addresses" (Photon geocoding proxy), and closes while flying the map camera to selection.
    - **Screen Integrations (`VenuesHubScreen` & `LocationPickerScreen`):**
      - Upgraded `VenuesHubScreen` (`lib/src/features/venues/presentation/screens/venues_hub_screen.dart`) with `MapVenuesLayerController`, `MapFloatingSearchBar`, floating camera controls (+/- zoom, Fit All Venues, GPS My Location), and an inline warning banner for unlocated venues guiding organizers to add missing coordinates.
      - Upgraded `LocationPickerScreen` (`lib/src/core/map/screens/location_picker_screen.dart`) replacing legacy circle markers and inline search with `MapVenuesLayerController` and `MapFloatingSearchBar`.
    - **Test Coverage:** Added comprehensive unit test suite in `test/core/map/map_venues_layer_controller_test.dart` verifying RFC 7946 `[lng, lat]` coordinate order, icon assignment, bounds calculation, and coordinate validation (34/34 Flutter tests pass; 0 static analysis errors).
    - **Venues Hub Sheet, Animated Search & Gesture Optimization (Completed):**
      - **AppBar Search Action & Animated Dropdown:** Removed the "New Venue" button from the top AppBar actions. Added a search icon action (`IconButton`) as the AppBar suffix. When tapped, an elegant animated search bar drops down from above (`AnimatedPositioned` with `Curves.easeOutCubic`), featuring autofocus, instant search query filtering, category chips, and a smooth collapse button.
      - **True Drag & Tap Resilient Bottom Sheet:** Enhanced the bottom sheet to support natural dragging up and down via a `GestureDetector` tracking vertical drag updates and velocity snaps across snap positions `[0.10, 0.40, 0.85]`, as well as 1-tap toggling between peek and expanded views.
      - **Map Touch Auto-Minimization:** Wrapped the map canvas in a translucent `Listener` so whenever the user touches or interacts with the map, the bottom sheet automatically glides down to peek height (`0.10`), maximizing map visibility.
      - **Ultra-Compact Draggable Sheet & Venue Card:** Initial peek height set to `0.10-0.12` with snap points `[0.10, 0.40, 0.85]`. Replaced large venue cards (~180px) with sleek ~72px compact cards containing inline badges and a 3-dots `PopupMenuButton` for actions (Share, Edit, Archive, Delete).
      - **"New Venue" Extended Floating Action Button:** Added an amber `FloatingActionButton.extended` ("New Venue" with `Icons.add_location_alt_rounded`) positioned above the minimized sheet at `bottom: 84`, leaving map controls at `bottom: 145`.
      - **Resilient Empty State (`AppEmptyState`) & Sheet Overflow Hardening:**
        - Resolved `RenderFlex overflowed by 86 pixels on the bottom` by updating `AppEmptyState` with `LayoutBuilder` adaptive sizing and `SingleChildScrollView(physics: ClampingScrollPhysics())`.
        - Resolved `RenderFlex overflowed by 6.6 pixels on the bottom` in `VenuesHubScreen` (`Column` at line 546) by wrapping the sheet in `LayoutBuilder`, setting peek `minChildSize: 0.10`, tightening drag handle margin (`margin: 4 top, 2 bottom`), reducing row padding, and collapsing divider when height < 48px.
        - Added `android:enableOnBackInvokedCallback="true"` to `AndroidManifest.xml`.
      - **Test Coverage:** Added widget test suites in `test/src/core/widgets/app_empty_state_test.dart` and `test/src/features/venues/venues_hub_sheet_test.dart` verifying zero overflow under 150px, 42.4px, and 35px constrained boxes (37/37 Flutter tests pass; 0 static analysis errors).
    - **Client-Side Form Validation & Bilingual API Error Parsing (Completed):**
      - **Strict Client-Side Validation (`Validators`):** Implemented centralized field validators (`validators.dart`) matching backend Django REST Framework constraints. Validates phone numbers (accepting international E.164 `+966512345678`, standard `966512345678`, and domestic `0512345678`), guest capacity (>0 positive integers), venue name/title (min 2 chars), address (min 3 chars), and map coordinates (rejecting `null`, `(0,0)`, and out-of-bounds coordinates) before firing network requests. Cleans phone numbers (stripping whitespace, hyphens, and parentheses) client-side.
      - **Bilingual Localization (Arabic & English):** Added comprehensive validation and feedback keys to both `app_ar.arb` and `app_en.arb` (`phoneValidation`, `capacityValidation`, `venueSelectValidation`, `venueCoordinatesValidation`, `venueSaveSuccess`, `venueSaveError`, `eventCreateError`).
      - **API Error Parser (`ApiErrorParser`):** Created `api_error_parser.dart` to intercept and extract human-friendly error messages from DRF 400 responses (e.g. `{"contact_phone": ["..."]}`, `detail`, `error`, `non_field_errors`), network timeouts, and server errors, ensuring raw technical exceptions or status codes like `400 Bad Request` are never surfaced to the user.
      - **Screen & Dialog Form Hardening:** Upgraded `VenueFormScreen`, `CreateVenueDialog`, `OrganizerOnboardingWizardScreen`, `CreateEventDialog`, `VenuesProvider`, and `DashboardProvider` with exhaustive client-side validation and friendly localized error toasts.
      - **Test Coverage:** Added comprehensive unit test suites in `test/src/core/utils/validators_test.dart` and `test/src/core/network/api_error_parser_test.dart` verifying all valid/invalid phone formats, capacity bounds, coordinate ranges, and DRF error extraction (58/58 mobile tests pass; 0 static analysis errors).
    - **Venues Map Event Indicators & Interactive Venue Events Inspector (Completed):**
      - **Backend Single-Query ORM Aggregations & Scoping:** Added `events_summary` (`upcoming_count`, `live_count`, `total_count`, `next_event_at`) and `event_state` (`"live"` | `"upcoming"` | `"none"`, where live takes priority over upcoming) to `VenueSerializer` and GeoJSON `map_layer` action. Computed entirely through SQL annotations (`Count` with `filter=Q(...)` and `Min`), strictly eliminating N+1 queries. Added query count test (`assertNumQueries`) ensuring flat SQL queries. `EventViewSet` updated with `venue`, `status`, `is_active`, and `ordering` filtering, guest count annotations, and `StandardResultsSetPagination`. Added unit test suite `VenueEventStateAPITestCase` covering counts, state precedence, staff scoping, tenant isolation, and event filtering.
      - **Runtime Pin Generation (`MapPinBitmapGenerator`):** Added sharp high-DPI pin variants: amber (none), green badge (upcoming), green badge + radio glow ring (live), and violet selected counterparts (`pinSelected`, `pinUpcomingSelected`, `pinLiveSelected`), eliminating missing asset issues across screen densities.
      - **Map Overlays & Name Labels (`MapVenuesLayerController`):** Registers all pin textures on style load; aggregates cluster properties (`has_events`, `has_live`) in `GeojsonSourceProperties`; cluster circles layer styled with green stroke outlines when `has_events > 0` and emerald for live events; soft ambient glow circle layer (`venues-event-glow`) below unclustered pins for venues with events; name labels above pins with halo, max-width, `minzoom: 11.0`, and `text-optional: true` so labels yield gracefully before pins in dense areas, while selected venue always displays its label.
      - **Venues Hub UI, Quick Filters & Map Legend (`VenuesHubScreen`):** Added floating quick filter chips (`All`, `With Events`, `No Events`) updating map pins and list simultaneously. Added compact bottom-start Map Legend (`PositionedDirectional(start: 14, bottom: 84)`) RTL-mirrored and clear of minimized sheet and navigation bars.
      - **Venue Details Sheet & Events Inspector (`VenueDetailsSheet`):** Transformed into a full events inspector with KPI metrics row (Upcoming, Live, Total, Capacity), lazy-loaded partitioned events list (Live first, Upcoming soonest first, Past events collapsible), pagination ('Show more'), loading skeleton, error retry, and empty state with 'Create event here' shortcut opening `CreateEventDialog`. Resolved `ProviderNotFoundException` by providing `ChangeNotifierProvider<VenuesProvider>.value` inside `VenueDetailsSheet.show` modal bottom sheet route.
      - **Map Layer Stability & Concurrency Guard:** Resolved map layer and pin invisibility by removing unsupported layout expression types from `GeojsonSourceProperties` and `textAllowOverlap`, adding dedicated `selectedLabelsLayerId` layer, concurrency mutex (`_isRecreating`), and parallelized, guarded pin bitmap registration via `Future.wait`.
      - **Venues Provider Caching & State (`VenuesProvider`):** Implemented venue events cache per venue, pagination, and cache invalidation.
      - **Test Coverage:** Added test suite in `test/features/venues/venues_provider_test.dart` and expanded `test/core/map/map_venues_layer_controller_test.dart` (65/65 mobile tests pass; 0 static analysis errors).
    - **Offline Map Resilience & MapLibre Pin Rendering Hardening (Completed):**
      - **Standalone Offline Fallback Style (`MapStyleService` & `AppMapView`):** Implemented `MapStyleService.buildOfflineStyleJson` returning a valid, self-contained MapLibre style JSON with a solid theme-adaptive background (`#18191A` dark / `#F1F5F9` light) that requires zero remote network or font requests. If OpenFreeMap style download fails (e.g. DNS failure, `Unable to resolve host "tiles.openfreemap.org"` or offline mode), `MapStyleService` and `AppMapView` cleanly fall back to this offline JSON, guaranteeing `onStyleLoadedCallback` **always fires immediately** and pin textures are registered without hanging.
      - **Guaranteed Initial Camera Bounds Fitting (`MapVenuesLayerController`):** Added `_hasFittedInitialCamera` tracking to `MapVenuesLayerController`. Fixed bug where early post-frame callbacks populated `validVenues` before style load, causing `autoFitCameraIfFirstLoad` to falsely evaluate `wasEmpty` as false and leaving camera stuck at Riyadh coordinates. Camera now automatically frames all valid tenant venues on first load or selection.
      - **Low-Zoom Teardrop Pin Visibility & Cluster Threshold:** Lowered `clusterMaxZoom` from 14 to 9 in `GeojsonSourceProperties`. All venues at normal city/neighborhood zoom levels (>= 10, including default 11.0) now display full teardrop pins directly with event badges (Amber, Upcoming Green Badge, Live Glow Ring, Violet Selected) instead of being hidden under cluster circle count badges.
      - **Pure Icon Layer Isolation & Glyphs Graceful Yield:** Isolated pin textures in `unclusteredPinsLayerId` with zero font glyph dependencies (`iconAllowOverlap: true`, `iconIgnorePlacement: true`), and preserved `textOptional: true` on label layers so if external font glyphs fail to load, text yields gracefully while the venue pins remain 100% visible and interactive.
      - **Test Coverage:** Added unit test coverage in `test/core/map/map_venues_layer_controller_test.dart` for `buildOfflineStyleJson` and `_hasFittedInitialCamera` lifecycle (67/67 mobile tests pass; 0 static analysis errors).
  - **Universal Circular Back Button, Unified Venue Form & Full Arabic Localization (Completed):**
    - **Default Arabic Locale & Full Arabization (`LocaleProvider` & `App`):** Defaulted app language explicitly to Arabic (`const Locale('ar')`) with `_localeKey = 'app_locale_v2'`, automatically cleaning any stale legacy system cache. Wired `localeResolutionCallback` in `MaterialApp.router` (`lib/app.dart`) ensuring Arabic is always the authoritative default locale across all devices and emulators, while persisting user choices made in Settings. Added 15+ localized keys for GPS/location permission warnings, offline mode actions, map search categories, and search empty states across `app_ar.arb`, `app_en.arb`, and `app_localizations.dart`.
    - **Single Source of Truth Unified Venue Creation (`VenueFormScreen`):** Fully unified venue creation across the application into `VenueFormScreen` (`lib/src/features/venues/presentation/screens/venue_form_screen.dart`). Supports both standalone screen mode (with `AppBackButton` and `AppButton`) and wizard step mode (`isWizardStep: true` inside `WizardStepScaffold`). Refactored `OrganizerOnboardingWizardScreen` (Step 1: Add Venue) and `CreateVenueDialog` to delegate to `VenueFormScreen`, completely eliminating duplicate controllers, validations, toasts, and UI code across the app.
    - **Universal Circular Back Button Alignment (`AppBackButton`):** Replaced custom back buttons in `MapFloatingSearchBar` with `AppBackButton`, completing universal adoption across `MoreTabScaffold`, `VenuesHubScreen`, `VenueFormScreen`, `LocationPickerScreen`, `WizardStepScaffold`, `SignupWizardScreen`, and `QRScannerView`.
    - **RTL Directional Layout Alignment:** Converted fixed `Positioned` coordinates (`left`/`right`) to `PositionedDirectional` (`start`/`end`) and `EdgeInsetsDirectional` across `VenueMapPicker` and `VenuesHubScreen`.
    - **Map Legend Relocation & UI Polish:** Relocated the Map Legend to a sleek horizontal pill floating neatly beneath the quick chips (`top: 50, start: 14`), displaying `Venue` (amber), `Upcoming` (green), and `Live Now` (green with ring), hidden smoothly when the search dropdown opens.
    - **Test Coverage:** 67/67 tests passing (100% test suite pass, 0 static analysis errors).
    - **Map Vector Tiles Display, Venue Pins & Name Labels Restoration (Completed):**
      - **Vector Tile Map Display Restored (`MapStyleService` & `AppMapView`):** Replaced the tile-less fallback with `fallbackUrl` (`MapConfig.styleUrlDark` / `MapConfig.styleUrlLight`), ensuring MapLibre's native C++ engine always loads the vector tile layers (roads, water, landmarks, landuse) and leverages native SQLite caching (`mbgl-cache.db`) instead of falling back to a blank canvas.
      - **Symbol Layer Pin Rendering Hardening (`MapVenuesLayerController`):** Fixed `unclusteredPinsLayerId` to use the standard MapLibre token format string `iconImage: '{icon}'` rather than an expression (`['get', 'icon']`), preventing native `resolvedImage` validation discards. Flattened all GeoJSON feature properties to primitive types (`String`, `num`, `bool`), removing nested `events_summary` JSON maps that corrupted JNI / Gson property conversion on Android.
      - **Venue Name Labels & Glyphs Resilience:** Standardized `unclusteredLabelsLayerId` and `selectedLabelsLayerId` on `textField: '{name}'` with `textFont: null` (inherits style font stack) and `textOptional: true`, eliminating native font loading failures and ensuring labels render crisply with high-contrast halos at zoom >= 11 without blocking pins if remote glyphs are unreachable.
      - **Venue Event Glow Layer:** Added `venues-event-glow` circle layer below pins for venues with events (`has_events == 1`), rendering an emerald circle (`#10B981`) with 0.25 opacity and 18px radius.
      - **Singular Style Load Handler (`VenuesHubScreen`):** Streamlined `onStyleLoaded` to execute a single atomic setup (`_layerController.onStyleLoaded`), registering pin bitmaps, building layers, and framing bounds without race conditions.
      - **Test Coverage:** Comprehensive unit tests in `test/core/map/map_venues_layer_controller_test.dart` verifying RFC 7946 GeoJSON, flat primitives, coordinate ordering `[lng, lat]`, icon states, and bounds calculations. 100% tests passing, 0 analyzer errors.
    - **Venue Names Above Pins, Arabic AppBar Button Alignment & Elevated FAB (Completed):**
      - **Venue Name Labels Above Teardrop Pins & Layer Isolation (`MapVenuesLayerController`):** Repositioned venue name labels directly above the teardrop pin head by changing `textAnchor` from `'top'` to `'bottom'` and setting `textOffset: [0, -2.2]` (and `[0, -2.4]` for selected pin). Embedded `registerAllPinBitmaps` directly into `_recreateLayers()` with in-memory bitmap byte caching (`_cachedPinBitmaps` in `MapPinBitmapGenerator`) so pin textures are guaranteed to be in the sprite before symbol layers render. Strictly preserved `textOptional: true` and wrapped label layers in defensive try/catch blocks, ensuring teardrop pins are 100% isolated and never disappear. Removed unsupported `textHaloBlur` to prevent Android JNI conversion errors.
      - **Arabic Mode AppBar Button Alignment (`VenuesHubScreen` & `AppBackButton`):** Realigned the AppBar so the circular Back button is firmly anchored in `leading` (on the right in Arabic RTL, and left in English LTR) with reversed arrow icon `<` pointing outward (`flipInRtl: false`), and the Search button is placed in `actions` (on the left in Arabic RTL, and right in English LTR).
      - **Elevated Floating Action Button & Directional Alignment (`VenuesHubScreen`):** Reordered the `Stack` so the "New Venue" FAB and map controls render on a layer **upper** from `DraggableScrollableSheet`. Elevated FAB to `bottom: 100` and map controls to `bottom: 165` so they float comfortably above the collapsed sheet header. Added safe sheet drag listener (`WidgetsBinding.instance.addPostFrameCallback`) so the FAB and controls smoothly fade out when the sheet is expanded, keeping the venue list unobstructed.
      - **Test Coverage & Quality:** 100% test suite pass (62/62 tests passing, 0 static analysis errors).
    - **Events Feature MVP — List, Form, Details & Guest RSVP Hub (Completed):**
      - **Backend Architecture & Single-Query Optimization (`backend/app/events`):**
        - Added `ends_at` (nullable DateTime), `expected_guests` (PositiveIntegerField, default 0), `details_changed_after_invite` (bool, default False), `cancelled_at` (nullable DateTime), and `cancel_reason` (text, optional) to `Event` model with migration `0010_add_event_mvp_fields.py`.
        - Single-query guest statistics annotations on `EventSerializer`: Computes `guest_summary` (`total_guests`, `confirmed`, `declined`, `pending`, `checked_in`, `expected_guests`) via `Count(filter=Q(...))` and `Sum('confirmed_companions')` without N+1 queries (`assertNumQueries(2)` verified).
        - Added start date validation ensuring new events cannot be created in the past.
        - Enforced delete protection in `EventViewSet.destroy()`: Returns `409 Conflict` (`event_has_guests`) if the event has guests or invitations, requiring the organizer to cancel instead.
        - Added `POST /api/events/events/{id}/cancel/` (sets `status='cancelled'`, records reason and timestamp) and `POST /api/events/events/{id}/duplicate/` (clones structure with ` (copy)` title and 0 guests).
        - Automatically detects date/time/venue modifications in `perform_update()`, flagging `details_changed_after_invite = true`.
        - Extended `GuestSerializer` with `table_number`, `rsvp_status` (`pending`/`accepted`/`declined`), `whatsapp_status`, and `rsvp_responded_at`. Auto-stamps `rsvp_responded_at` on manual RSVP updates via `PATCH /api/events/guests/{id}/`.
        - Backend test suite `EventsMVPTestCase` added in `events/tests.py` (9/9 tests verifying all endpoints, queries, and constraints).
      - **Mobile Core Utilities & Widgets:**
        - Created `AppStackedBar` (`lib/src/core/widgets/app_stacked_bar.dart`): Reusable multi-segment progress bar with proportional color segments (Confirmed Emerald `#10B981`, Declined Red `#EF4444`, Pending Gray `#64748B`) and tiny count labels.
        - Created `EventCountdownFormatter` (`lib/src/core/utils/countdown_formatter.dart`): Precision countdown formatter adhering to exact Arabic dual/plural rules (`Starts in Xd Yh`, `Live now · ends in Xm`, `Ended X days ago`).
      - **Events List Page (`/events` & `EventsView`):**
        - Extended Floating Action Button ("New event" with icon and label) above bottom bar with safe-area spacing; collapses to icon-only on scroll down and expands on scroll up. Gated with `RoleGate` (Owner/Organizer only).
        - Status filter chips: `Upcoming` (default), `Live`, `Finished`, `Cancelled`. Upcoming sorts soonest first; finished sorts most recent first.
        - Paginated infinite scroll (page size 15), `AppPullToRefresh`, shimmer skeleton loading, offline caching, error state with retry, and clear-filter empty state.
        - Redesigned `EventCard` on `ElevatedFieldCard`: Title (max 2 lines), theme status pill, localized countdown line, date & venue, guest count vs target ("12 / 150 expected"), mini stacked RSVP bar, and RoleGate-filtered overflow menu (`Edit`, `Duplicate`, `Add guests`, `Cancel/Delete`).
        - Gate staff view: Limited to assigned events, read-only, FAB and overflow actions hidden.
      - **Create / Edit Event Form Screen (`EventFormScreen`):**
        - Unified full-screen form for new, edit, and duplicate modes.
        - Fields: Title (req), Start date/time (req with past-date validation for new events), End time (opt, validated after start), Venue dropdown with shortcut to `VenueFormScreen`, `expected_guests` (opt number), and Description.
        - Confirmation warning dialog when modifying date/time/venue if guests were already invited.
        - Delete conflict handler detects `event_has_guests` and prompts cancellation instead.
      - **Event Details Screen (`EventDetailsScreen`):**
        - Header: Title, status pill, minute-updating live countdown with `WidgetsBindingObserver` lifecycle guard (stops when screen is hidden/backgrounded), venue card with 1-tap external directions launcher (`LocationPickerScreen.openDirections`) and Edit shortcut.
        - Tab 1: Overview — KPI metrics cards (Total guests, Confirmed, Declined, No reply, Checked-in when live/finished), expected guests progress bar, quick actions (Add guests, Edit event, Share venue directions, Send invitations placeholder), and description.
        - Tab 2: Guests (`GuestsTabView`) — Filter chips (`All`, `Accepted`, `Declined`, `No reply`) with live counts, debounced search by name/phone, paginated list, guest cards with RSVP chips, item actions (Call, WhatsApp `url_launcher`, Manual RSVP override sheet, Delete with confirmation).
      - **Phone-First Add Guests Modal (`AddGuestsSheet`):**
        - (1) Contacts picker (lazy permission request).
        - (2) Paste list parser (e.g. `John +966512345678 +2`) with E.164 normalization, error highlighting, and inline duplicate preview before saving.
        - (3) Quick add form with companion counter and batch queuing.
        - Saves through `POST /api/guests/bulk-create/`.
      - **Localization & Routing:**
        - Added 35+ localization keys in `app_ar.arb` and `app_en.arb` for event statuses, countdowns, KPIs, guest tabs, RSVP dialogs, and validation messages.
        - Registered routes in `AppRouter`: `/events/new`, `/events/:id`, and `/events/:id/edit`.
        - Registered `EventsRepository` and `EventsProvider` in root `MultiProvider` in `app.dart`.
      - **Animated Dropdown Search & Right-Aligned FAB Standard (Completed):**
        - **Animated Dropdown Search Standard (`AppDropdownSearchBar`):** Extracted the Venue page animated search into reusable `AppDropdownSearchBar` (`lib/src/core/widgets/app_dropdown_search_bar.dart`). Integrated into both `VenuesHubScreen` and `EventsView`, featuring AppBar search button, smooth 300ms `Curves.easeOutCubic` slide-down animation, search input, clear button, collapse action, and status filter chips inside `bottomChild`.
        - **Universal Right-Side Floating Action Button:** Enforced physical right-side placement across the whole app in both Arabic (RTL) and English (LTR). Implemented `AlwaysRightFloatFabLocation` (`lib/src/core/widgets/always_right_fab_location.dart`) for `Scaffold`-based FABs (`DashboardView`, `MoreTabScaffold`). Replaced `PositionedDirectional(end: 16)` with `Positioned(right: 16)` in `Stack`-based views (`EventsView` and `VenuesHubScreen`).
        - **Hero Tag Subtree Collision Fix:** Explicitly set unique hero tags (`heroTag: 'events_view_fab_extended'`, `'events_view_fab_collapsed'`, `'dashboard_create_event_fab'`, `'venues_hub_new_venue_fab'`), eliminating the `multiple heroes that share the same tag within a subtree` crash in `HomeScreen`'s `IndexedStack`.
        - **OpenFreeMap Font Stack & Label Styling (`MapVenuesLayerController`):** Explicitly specified `textFont: const ['Noto Sans Regular']` on symbol layers, eliminating 404 font glyph loading errors. Raised venue name labels higher above pin heads (`textOffset: [0, -3.2]` unclustered, `[0, -3.4]` selected) with larger, crisp typography (`textSize: 14.0` unclustered, `15.0` selected, `textHaloWidth: 2.2` - `2.6`, and `textMaxWidth: 11.0`) for enhanced legibility on mobile displays.
        - **Multi-Tenant Schema Migration Executed:** Executed `python manage.py migrate_schemas` inside Docker applying `events.0010_add_event_mvp_fields` to all tenant schemas, resolving the `ProgrammingError: column events_event.ends_at does not exist` 500 error.
        - **Venue Details Modal Deduplication Fix:** Resolved double bottom sheet opening when tapping map pins. Removed redundant call to `_showVenueDetails(venue)` in `VenuesHubScreen.onVenueSelectedCallback` (already invoked inside `_onVenueSelected`), added a 400ms debounce in `MapVenuesLayerController._handleFeatureTapped` for pin/label overlapping taps, and added a static mutex `_isShowing` guard to `VenueDetailsSheet.show()` to guarantee only one sheet can open at a time.
        - **Venue Map Legend Relocation to Bottom Sheet:** Moved the pin color legend (Amber: Venue, Green: Upcoming, Green with ring: Live) from floating on the map into the `DraggableScrollableSheet` directly below the header bar when expanded (`!isVeryCompact`), keeping the collapsed peek (0.10) clean while clearly explaining pin states when viewing venues.
        - **Venue Creation Auto-Refresh & Camera Flight (`VenuesHubScreen`):** Implemented `_handleVenueCreated` and `_handleVenueUpdated` callbacks. Awaiting `venuesProv.loadVenues()`, forcing layer recreation (`_layerController.updateVenues(..., forceRecreate: true)`), and animating the map camera (`CameraUpdate.newLatLngZoom(..., 15.0)`) directly to the newly saved venue.
        - **Test Coverage:** Added widget tests in `test/core/widgets/app_dropdown_search_bar_test.dart` (82/82 mobile tests passing, 0 analyzer errors).
      - **Guests Operations Center & Tables Feature (Phases A through E Completed):**
        - **Backend Architecture & Single-Query Optimization (`backend/app/events` & `backend/app/guests`):**
          - Single-query SQL aggregations on `GuestViewSet.list`: Computes `facets` (`all`, `accepted`, `declined`, `pending`, `checked_in`, `unassigned_table`, `unassigned_confirmed`, `no_reply_3d`, `failed_invites`, `needs_fixing`) and `people_totals` (`invited_people`, `confirmed_people`) via `Count(filter=Q(...))` without N+1 queries (`assertNumQueries(6)` in `TenantTestCase` verified).
          - Enhanced `TableViewSet`: Added `annotated_guest_count` and `annotated_companion_sum` with `Coalesce` to eliminate N+1 queries; added 409 conflict protection (`table_has_guests`) preventing deletion of tables with seated guests.
          - Added batch table generation tool: `@action(detail=True, methods=['post'], url_path='generate-tables')` on `EventViewSet` to generate sequential tables with prefix atomically.
          - Table capacity validation: Atomic `select_for_update` locking on `Table` during guest creation and table assignment in `GuestSerializer`, strictly preventing overbooking beyond capacity.
          - Role-based privacy masking: Masked phone numbers (`•••••••567`) in `GuestSerializer` for gate staff users, restricting gate staff to assigned events in read-only mode.
          - Atomic bulk actions endpoint: `POST /api/guests/bulk-action/` supporting `delete`, `set_rsvp`, and `assign_table` with transaction rollback on error.
          - Copy from event endpoint: `POST /api/guests/copy-from-event/` copying guests from a source event while automatically skipping duplicate phone numbers and generating fresh secure QR tokens.
          - Streaming CSV export: `GET /api/guests/export/` with rate limiting (5 req/min), UTF-8 BOM (`\ufeff`) for Excel Arabic compatibility, gate staff 403 denial, and CSV formula injection protection (`'`, `=`, `+`, `-`, `@`).
          - Backend test suite `GuestsAndTablesTestCase(TenantTestCase)` added in `events/tests.py` with `tenant.auto_create_schema = True` (7/7 tests passing in Docker).
        - **Mobile Shared Architecture & Presentation (`lib/src/features/guests`):**
          - Created `GuestItemModel`, `GuestFacetCounts`, `GuestPeopleTotals`, and `TableModel` with robust serialization and helper getters.
          - Created `GuestRepository` covering all guest/table endpoints, bulk operations, and CSV exports.
          - Created `GuestsProvider` managing event scoping, pagination, active filter state, selection mode, and table caches.
          - Preserved 100% backward compatibility via forward exports in `features/events/data/models/guest_model.dart`, `features/events/presentation/widgets/add_guests_sheet.dart`, and `features/events/presentation/widgets/guests_tab_view.dart`.
        - **Guests Operations Center Page (`GuestsView`):**
          - Top Bar: App title, dynamic Event Switcher Chip (opens bottom sheet with Live/Upcoming first, persists choice per user in `SharedPreferences`), animated dropdown search bar (`AppDropdownSearchBar`), filter trigger, tables management shortcut, and overflow popup menu.
          - Collapsible `NeedsAttentionBanner`: Displays counts for confirmed without table, no reply 3+ days, failed WhatsApp invites, invalid phone numbers; applies matching filters on tap; hidden when zero issues.
          - People totals summary strip (`GuestFilterBar`): "Invited X · Confirmed Y" with horizontally scrolling status count pills (All, Accepted, Declined, No reply, Checked-in) and active filter tags.
          - Deep filter sheet (`GuestFiltersSheet`): Multi-dimension filtering (RSVP, invite status, table assignment, companions, check-in, issues, ordering).
          - Redesigned `GuestListItem` on `ElevatedFieldCard`: Avatar initials with RSVP color ring (green, red, slate), name, companions badge (`+N`), masked/full phone based on role, table chip, invitation status icon, tap for details, long-press for multi-selection.
          - Sticky multi-selection bar (`GuestSelectionBottomBar`): Select all, count badge, bulk assign table, bulk set RSVP, bulk delete with confirmation, export CSV, and reminder placeholder ("Coming next").
          - Tables management sheet (`TablesManagerSheet`): Tables list, occupancy progress indicators, table CRUD with 409 delete conflict handling, and batch table generation tool.
          - Table picker sheet (`TablePickerSheet`): Remaining capacity validation with hard overbooking block.
          - Guest details sheet (`GuestDetailsSheet`): Edit guest info, companions counter, change table, manual RSVP override, quick call / WhatsApp launcher, read-only activity timeline, and delete confirmation.
          - Copy guests sheet (`CopyGuestsSheet`): Copy between events with duplicate phone checks.
          - FAB "Add guests": Strictly on the right side across LTR and RTL (`Positioned(right: 16)`), collapses on scroll down, expands on scroll up, owner/organizer only. If scope is "All events", prompts event selection before opening `AddGuestsSheet`.
        - **Bilingual Localization & Test Coverage:**
          - 40+ localization keys added across `app_en.arb`, `app_ar.arb`, `app_localizations.dart`, `app_localizations_en.dart`, and `app_localizations_ar.dart`.
          - Comprehensive Flutter test suite added in `test/features/guests/guests_feature_test.dart`.
          - 87/87 Flutter tests passing (100% test suite pass; 0 static analysis errors).
    - **Global Guest Directory & Event-Bound Guest Refactor (Completed):**
      - **Backend Architecture & Tenant Data Model Refactor (`backend/app/guests` & `backend/app/events`):**
        - Refactored architecture so the global `guests` app holds the permanent tenant-wide contact book (`Guest`), `GuestGroup`, and `GuestGroupMembership`.
        - `Guest` model: `name`, `phone` (E.164 normalized), `default_companions`, `notes`, `name_normalized` (Arabic-normalized for search), `is_active`, `created_at`, `updated_at`, `created_by`. Unique `(tenant, phone)` constraint.
        - `GuestGroup` model: `name` (unique per tenant), `color` (palette token), `description`. Deleting a group never deletes contacts.
        - `EventGuest` model (in `events.models`): Replaces old event-bound `Guest`. Holds `event` (FK), `guest` (nullable FK with `on_delete=SET_NULL`), `snapshot_name`, `snapshot_phone`, `allowed_companions`, `confirmed_companions`, `rsvp_status`, `table` (FK), `qr_token`, `rsvp_token`, `whatsapp_status`, `is_checked_in`, `source`. Backward-compatible alias `Guest = EventGuest` maintained for old queries.
        - `normalize_phone_number` helper in `events/text_utils.py` (+966 Saudi default, E.164 international format).
        - Contact update propagation: Updates to a directory contact propagate **only** to uninvited upcoming events (`status='upcoming'` and `whatsapp_status='not_sent'`). Past or invited events retain their frozen snapshot records.
        - Contact deletion safety: Deleting a directory contact preserves past event attendance records (`guest_id = NULL`, snapshots retained).
        - Multi-tenant data migration: `guests.0001_initial` and `events.0011_remove_guest_event_remove_guest_table_eventguest_and_more` executed across all tenant schemas with zero data loss, preserving all UUID QR tokens and repointing `CheckInLog.guest` to `EventGuest`.
        - Backend test suite: `GlobalDirectoryAndEventGuestsTestCase` and `GuestsAndTablesTestCase` in `events/tests.py` passing 100% (13/13 tests passing in Docker).
      - **Mobile Global Directory & Event Guests Integration (`lib/src/features/guests` & `lib/src/features/home`):**
        - Created `DirectoryGuestModel` and `GuestGroupModel` with color palette resolvers, initials extraction, and party calculations.
        - Created `DirectoryGuestRepository` and `DirectoryGuestsProvider` managing directory contacts, group filters, debounced search, multi-selection, and CSV export.
        - Rebuilt global Guests tab (`GuestsView`): Top AppBar with search trigger, groups management shortcut, export CSV button, animated dropdown search bar (`AppDropdownSearchBar`), horizontal group filter pills, responsive contact list, sticky multi-selection bottom bar, and always right-aligned FAB (`Positioned(right: 16)`).
        - Created `GroupsScreen`: Full group management UI (CRUD groups, color picker, member counts, delete safety notice).
        - Created `DirectoryGuestDetailsSheet`: Contact inspector modal (edit contact, default companions stepper, assign groups, notes, quick Call/WhatsApp launchers, delete).
        - Created `SelectGuestsSheet`: 3-tab attendee picker (Directory Contacts, Groups, Previous Events) with live deduplication counter and submit to `POST /api/events/events/{id}/guests/add/`.
        - Updated `EventGuestsPanel`: "Add guests" button launches `SelectGuestsSheet`.
        - Gate staff protection: Guests tab completely excluded from both `CustomBottomNavBar` and `IndexedStack` in `HomeScreen` for staff accounts; staff calling directory endpoints receive 403 Forbidden.
        - FAB & Multi-Select Elevation: Floating Action Button and multi-selection bar in `GuestsView` elevated to `bottom: 84` so they rest comfortably above the floating bottom navigation bar in both RTL and LTR.
        - Fast Group Member Selection (`GroupMembersSelectorSheet`): Implemented `POST /api/guests/groups/{id}/set-members/` atomic endpoint and modal selector sheet allowing organizers to quickly view all directory contacts, pre-select members, search in real-time, toggle select all, and batch save group membership directly from the group card and Edit Group dialog.
        - Test suite: `test/features/guests/directory_guests_test.dart` and `test/features/guests/guests_feature_test.dart` passing 100% (101/101 Flutter tests passing, 0 analyzer errors).

- **Local-First Sync Engine & Monotonic Delta Core (Phase A Completed):**
  - **New Django App (`sync`):** Registered `sync` in `TENANT_APPS` in `core/settings.py` (tenant-isolated per organizer schema) and mounted at `path('api/sync/', include('sync.urls'))` in `core/urls.py`.
  - **Models (`backend/app/sync/models.py`):**
    - `SyncSequence`: Per-tenant strictly monotonic sequence counter (`current_seq`), updated under `select_for_update()` inside database transactions so sequence order strictly equals commit order.
    - `ChangeLog`: Sequence-ordered changelog (`entity`, `object_id`, `op` (`upsert`/`delete`), `seq`, `version`, `created_at`) with composite indexes on `['entity', 'object_id']` and `created_at`.
    - `IdempotencyRecord`: Mutation deduplication store (`key`, `endpoint`, `request_hash`, `response_status`, `response_data`, `created_at`).
  - **Sync Service Layer (`backend/app/sync/service.py`):**
    - `allocate_sequences(count)`: Atomic contiguous sequence number generator.
    - `get_current_cursor()`: Retrieves the latest sequence cursor for the tenant schema.
    - `record_change(entity, object_id, op, version, parent_event_id)`: Records individual mutation; cascades parent `Event` upsert when `entity == 'event_guests'` to keep client event counters fresh.
    - `record_changes_bulk(changes_list)`: Records batch of changes using contiguous sequence numbers.
    - `is_cursor_expired(since_cursor)`: Detects if client cursor has fallen behind purged tombstones.
    - `purge_expired_tombstones(days=30)`: Periodic clean-up for tombstones older than retention window.
  - **Entity Versioning & Timestamps:** Added `version = PositiveIntegerField(default=1)` and `updated_at = DateTimeField(auto_now=True, db_index=True)` across all synced entities:
    - `events/models.py`: `Venue`, `Event`, `Table`, `EventGuest`, `Task`, `StaffShift`.
    - `guests/models.py`: `Guest`, `GuestGroup`, `GuestGroupMembership`.
  - **Multi-Tenant Schema Migrations:** Executed `events.0012`, `guests.0002`, and `sync.0001` across all tenant schemas.
  - **Centralized Sync Registry & Serializers (`backend/app/sync/serializers.py`):**
    - Centralized `SyncRegistry` mapping entity names to models and serializers (`venues`, `events`, `tables`, `guests`, `guest_groups`, `guest_group_memberships`, `event_guests`, `tasks`, `staff_shifts`).
    - Enforced gate staff phone masking on event guests (`•••••••567`) in `SyncEventGuestSerializer`.
  - **Standard Mutation Envelope (`backend/app/sync/envelope.py`):**
    - Implemented `build_mutation_envelope(data, changes, deleted, cursor)` returning standard single-trip format `{ data, changes, deleted, cursor }`.
  - **Sync Endpoints (`backend/app/sync/views.py`):**
    - `GET /api/sync/bootstrap/`: Strictly authenticated via JWT Bearer token, returns role/tenant-scoped snapshot (Tier 1: settings/venues/events/tables/groups/tasks/shifts, Tier 2: directory contacts with `directory_mode='full'` if $\le 3000$, else `'paged'`, Tier 3: event guests for live + 30-day upcoming events), cursor, and server timestamp. Gate staff strictly restricted to assigned events and masked phone numbers, zero directory contacts/groups.
    - `GET /api/sync/changes/?since=<cursor>&limit=500`: Delta sync query returning `{ cursor, has_more, changes, deleted }` with 410 Gone for expired cursors and role scoping.
  - **Comprehensive Test Suite (`backend/app/sync/tests.py`):**
    - 12 comprehensive unit tests using `TenantTestCase` verifying monotonic sequence allocation, changelog recording, event cascading, cursor expiry, tombstone purging, authenticated bootstrap, role-scoping for organizers and staff, delta sync upserts/deletes, 410 expired cursor handling, and mutation envelopes. (100% test pass in Docker).

- **Mobile Drift Local-First Database & Bootstrap Engine (Phase B Completed):**
  - **Drift Schema Upgrade (`schemaVersion = 2`):** Expanded `AppDatabase` in `lib/src/core/database/app_database.dart` with dedicated typed tables annotated with `@DataClassName`:
    - `VenuesTable` (`LocalVenue`), `EventsTable` (`LocalEvent` with denormalized guest counts), `TablesTable` (`LocalTable`), `DirectoryGuestsTable` (`LocalDirectoryGuest`), `GuestGroupsTable` (`LocalGuestGroup`), `GuestGroupMembershipsTable` (`LocalGuestGroupMembership`), `EventGuestsTable` (`LocalEventGuest` with unique `qrToken` index), `TasksTable` (`LocalTask`), `StaffShiftsTable` (`LocalStaffShift`), `PendingScans` (preserved for gate scanner offline check-in), `SyncMetadataTable` (`LocalSyncMetadata` with `BigInt cursor`), and `OutboxMutationsTable` (`LocalOutboxMutation`).
  - **Atomic Change Application (`applySyncChanges`):** Executes all deletions (`delete(..).where(id.isIn(..))`) and upserts (`batch.insertAllOnConflictUpdate`) across all 9 synced entities in a single atomic Drift SQLite transaction (`transaction(() async { ... })`), auto-updating `sync_metadata` (cursor, serverTime, directoryMode, directoryTotal, lastSyncAt).
  - **Total Tenant Isolation Wipe (`wipeAllData`):** Deletes all rows across all tables inside a transaction on user logout or tenant change, guaranteeing zero data leakage.
  - **Offline Scanner Engine Compatibility:** Preserved `getGuestByQrToken`, `searchGuests`, `markGuestCheckedIn`, `insertPendingScan`, `getPendingScans`, `watchPendingScansCount`, and `updateScanStatus` with zero regression.
  - **Sync Service Layer (`lib/src/core/sync/sync_service.dart`):**
    - `bootstrap({force})`: Downloads initial snapshot via `GET /api/sync/bootstrap/`, applies Tier 1, 2, and 3 data to Drift in a single transaction, and sets `SyncMetadata`.
    - `syncDelta()`: Pulls incremental changes via `GET /api/sync/changes/?since=<cursor>&limit=500`, handles `has_more` draining loops, and intercepts `410 Gone` (`code: cursor_expired`) to trigger clean re-bootstrapping.
    - `startLiveEventPolling()`: 45-second periodic background polling for live events.
    - Connectivity listener (`connectivity_plus`): Automatically triggers `syncDelta()` upon reconnecting.
    - `wipeAllAndReset()`: Integrates with `AuthProvider.logout()` to reset local SQLite store.
  - **App-Wide Injection (`lib/app.dart`):** Registered `SyncService` in root `MultiProvider` and wired logout wipe callback.
  - **Test Coverage:** Comprehensive unit tests in `test/core/database/sync_database_test.dart` and `test/core/sync/sync_service_test.dart` verifying multi-tier storage, reactive streams, cascade deletions, scanner helpers, bootstrap pulling, delta sync, and 410 cursor expiry recovery (109/109 Flutter tests passing, 0 errors).

- **Mobile UI Stream Conversion - Zero-API Read in UI (Phase C Completed):**
  - **Zero-API Streaming Protocol:** All mobile view providers read lists, compute counters/facets, and apply searches and filters purely from local Drift SQLite reactive streams. Zero HTTP roundtrips for browsing, searching, or filtering.
  - **`EventsProvider` (`lib/src/features/events/presentation/providers/events_provider.dart`):** Subscribes to `_db.watchEvents()`. In-memory status filtering (`upcoming`, `live`, `finished`, `cancelled`) and Arabic-normalized search (`normalizeArabicText`). Pull-to-refresh triggers delta sync without list reload.
  - **`GuestsProvider` (`lib/src/features/guests/presentation/providers/guests_provider.dart`):** Dynamically subscribes to `_db.watchEventGuests(eventId)` and `watchTables(eventId)`. In-memory facets (`GuestFacetCounts`: all, confirmed, declined, pending, checkedIn, unassignedConfirmed, noReply3d, failedInvites, invalidPhone) and `GuestPeopleTotals` computed in $< 1$ms. Zero network calls on filter/sort changes.
  - **`DirectoryGuestsProvider` (`lib/src/features/guests/presentation/providers/directory_guests_provider.dart`):** Subscribes to `_db.watchDirectoryGuests()` and `watchGuestGroups()` in full mode ($\le 3000$ directory contacts). Instant in-memory group membership checks and Arabic search.
  - **`VenuesProvider` (`lib/src/features/venues/presentation/providers/venues_provider.dart`):** Subscribes to `_db.watchVenues()` and `watchEvents()`. Derives venue events cache and KPI summaries reactively.
  - **`DashboardProvider` (`lib/src/features/home/presentation/providers/dashboard_provider.dart`):** Reactively derives Hub summary (events and active venues), selected event attendee counts, and task/shift streams from local Drift tables.
  - **App Injection (`lib/app.dart` & `venues_hub_screen.dart`):** Injected `database` and `syncService` into all providers.
  - **Test Suite (`test/core/database/sync_ui_streams_test.dart`):** 3 unit tests verifying zero-API reactive propagation, in-memory status filtering, Arabic search normalizer, dynamic facet calculation, and group filtering (112/112 Flutter tests passing, 100% green).

- **Single-Trip Mutation Envelope & Backend Wiring (Phase D Completed):**
  - **App Registry Bootstrapping (`backend/app/sync/__init__.py`):** Configured lazy attribute resolution (`__getattr__`) to prevent early model loading during `apps.populate()`, ensuring clean startup without `AppRegistryNotReady` exceptions.
  - **Idempotency Engine (`backend/app/sync/idempotency.py`):** `get_idempotency_key`, `check_idempotency`, and `record_idempotency` caching 24h mutation responses under `IdempotencyRecord`.
  - **`MutationEnvelopeMixin` (`backend/app/sync/mixins.py`):** DRF viewset mixin automatically intercepting mutations, enforcing idempotency checks, incrementing entity version, writing to `ChangeLog`, cascading parent event updates into the changelog and mutation envelope, and returning `{ data, changes, deleted, cursor }` with backward-compatible top-level dictionary attributes.
  - **Events App Endpoints Refactored (`backend/app/events/views.py` & `urls.py`):**
    - `VenueViewSet`: CRUD with `MutationEnvelopeMixin`.
    - `EventViewSet`: CRUD with `MutationEnvelopeMixin`; custom actions `cancel`, `duplicate`, `generate_tables`, and `add_guests` updated to single-trip envelopes.
    - `TableViewSet`: CRUD with `MutationEnvelopeMixin`.
    - `GuestViewSet` (Event guests): CRUD with `MutationEnvelopeMixin`.
    - `BulkActionGuestsView`: Added idempotency checks and single-trip envelope return.
    - `CheckInView`: Added idempotency checks and single-trip envelope return.
    - `CheckInSyncView`: Offline batch sync mounted at `/api/events/check-in/sync/` with atomic per-item idempotency and envelope return.
    - `TaskViewSet` & `StaffShiftViewSet`: Created ViewSets with `MutationEnvelopeMixin` mounted at `/api/events/tasks/` and `/api/events/shifts/`.
  - **Guests App Endpoints Refactored (`backend/app/guests/views.py`):**
    - `GuestViewSet` (Directory contacts): CRUD with `MutationEnvelopeMixin` and deletion warning for upcoming event links.
    - `GuestGroupViewSet`: CRUD with `MutationEnvelopeMixin`, plus `add_members`, `remove_members`, and `set_members` returning single-trip envelopes containing updated group and created/deleted `guest_group_memberships`.
    - `BulkCreateGuestsView`: Atomic bulk creation at `/api/guests/bulk-create/` returning single-trip envelope with directory contacts, event guests, and cascaded parent event.
  - **Backend Test Suite (`backend/app/sync/tests.py`):** Added `MutationEnvelopeAndIdempotencyTestCase` with 5 new tests verifying create/update envelopes, idempotency key deduplication, deletion tombstones, directory & group mutations, and bulk creation with event cascades.

- **Optimistic UI Mutations & Local Reconciliation in Mobile Repositories (Phase E Completed):**
  - **UUID v4 Idempotency Key Generator (`lib/src/core/utils/idempotency_utils.dart`):** RFC 4122 v4 compliant UUID generator using `dart:math` Random.secure().
  - **Mobile Repositories Envelope Interceptor & Direct Drift Application:**
    - `EventsRepository` (`lib/src/features/events/data/repositories/events_repository.dart`): Injected `AppDatabase`, attached `Idempotency-Key` header on all mutation requests (`createEvent`, `updateEvent`, `cancelEvent`, `duplicateEvent`, `deleteEvent`, `updateGuestRsvp`, `deleteGuest`, `bulkCreateGuests`), and immediately applied returned `changes` and `deleted` to Drift via `_db.applySyncChanges(...)`.
    - `GuestRepository` (`lib/src/features/guests/data/repositories/guest_repository.dart`): Injected `AppDatabase`, attached `Idempotency-Key` header on all mutations (`updateGuestRsvp`, `deleteGuest`, `bulkCreateGuests`, `bulkAction`, `copyFromEvent`, `addGuestsToEvent`, `createTable`, `updateTable`, `deleteTable`, `generateTables`), and reconciled directly into Drift.
    - `DirectoryGuestRepository` (`lib/src/features/guests/data/repositories/directory_guest_repository.dart`): Injected `AppDatabase`, attached `Idempotency-Key` header on all mutations (`createGuest`, `updateGuest`, `deleteGuest`, `createGroup`, `updateGroup`, `deleteGroup`, `addMembersToGroup`, `removeMembersFromGroup`, `setGroupMembers`, `bulkCreate`), and reconciled directly into Drift.
    - `DashboardRepository` (`lib/src/features/home/data/repositories/dashboard_repository.dart`): Injected `AppDatabase`, attached `Idempotency-Key` header on all mutations (`createVenue`, `updateVenue`, `deleteVenue`, `toggleTask`, `checkInOnline`, `syncOfflineScans`, `createEvent`), and reconciled directly into Drift.
  - **Zero-Refetch Protocol:** UI providers never refetch lists after mutations; Drift reactive streams emit changes instantly to UI subscribers.
  - **Dependency Injection (`lib/app.dart`):** Wired `_database` into all repository constructors at root `MultiProvider`.
  - **Unit Test Suite (`test/core/sync/mutation_envelope_reconciliation_test.dart`):** Added unit test suite covering UUID generator format, repository `Idempotency-Key` header transmission, and immediate Drift database reconciliation across events, event guests, cascaded counters, directory contacts, and groups.
  - **Guest Group Membership Reconciliation & Real-Time Sync (Bug Fix Completed):**
    - **Backend Single-Trip Envelope Cascading (`backend/app/guests/views.py`):** Refactored `GuestViewSet` (`create`, `update`, `destroy`) and `BulkCreateGuestsView` to automatically detect touched `GuestGroupMembership` and `GuestGroup` instances, update group `version` and `member_count`, and cascade them directly into the mutation envelope's `changes['guest_groups']`, `changes['guest_group_memberships']`, and `deleted['guest_group_memberships']`.
    - **Drift SQLite Resilient Key Mapping (`AppDatabase.applySyncChanges`):** Updated `guest_group_memberships` parser to accept both `guest`/`guest_id` and `group`/`group_id`.
    - **Reactive Group Counts & Filter Alignment (`DirectoryGuestsProvider`):** In `_applyLocalGuests()`, dynamically derived each contact's active group IDs from both `_rawLocalMemberships` and `raw.groupIds`, computed accurate `derivedGroupCounts` from active contacts, and unified group filtering with fallback matching.
    - **Fast Member Selector Sheet (`GroupMembersSelectorSheet`):** Pre-selects members from both Drift memberships and denormalized group JSON, with automatic fallback to repository fetch if local tables are initially empty.
    - **Floating Action Button Bottom Inset Elevation (`GuestsView` & `EventsView`):** Dynamically elevated FAB and multi-select bars using `fabBottom = MediaQuery.of(context).padding.bottom + 88.0`, ensuring they float cleanly above the floating bottom navigation bar on all device screen sizes and navigation configurations.

  - **Global YouTube-Style Filter Chips (`AppFilterChip` & `AppFilterBar` - Completed):**
    - **YouTube Visual Design Tokens (`lib/src/core/widgets/app_filter_chip.dart`):** Implemented high-contrast monochrome inverted design matching YouTube's filter chips.
      - *Light Mode:* Unselected chip uses soft neutral gray (`#F2F2F2`) with dark text (`#0F0F0F`), borderless. Selected chip inverts to solid high-contrast black (`#0F0F0F`) with white text (`#FFFFFF`) and `FontWeight.w600`.
      - *Dark Mode:* Unselected chip uses dark charcoal gray (`#272727`) with light text (`#F1F1F1`), borderless. Selected chip inverts to solid high-contrast white (`#F1F1F1`) with black text (`#0F0F0F`) and `FontWeight.w600`.
      - *Support Capabilities:* Avatars (colored group circle dots), icons (`IconData`), count indicators (`label (count)`), action pills (`AppFilterChip.action` for `+ New Group`), trailing badges, custom border radii, and 180ms smooth cubic color transition.
    - **`AppFilterBar` Standard Container:** Horizontal scroll container with standard 16px start/end padding and 8px inter-chip spacing.
    - **Global Consumer Integration:** Replaced all legacy `ChoiceChip`, `FilterChip`, and ad-hoc container implementations across:
      - `GuestsView` (`lib/src/features/home/presentation/views/guests_view.dart`): Group filter row with group colors and `+ New Group` action chip.
      - `EventsView` (`lib/src/features/home/presentation/views/events_view.dart`): Event status filter bar and search dropdown bar.
      - `VenuesHubScreen` (`lib/src/features/venues/presentation/screens/venues_hub_screen.dart`): Main venues filter bar and quick map floating filter chips.
      - `SelectGuestsSheet` (`lib/src/features/events/presentation/widgets/select_guests_sheet.dart`): Attendee group filter pills.
    - **`DioClient` Testing Constructor Fix (`lib/src/core/network/dio_client.dart`):** Added `@visibleForTesting DioClient.withDio(...)` and `@visibleForTesting factory DioClient(...)` to resolve compiler errors in unit tests.
    - **Comprehensive Test Suite (`test/src/core/widgets/app_filter_chip_test.dart`):** 100% test coverage verifying light/dark inverted monochrome colors, count formatting, avatar/icon rendering, tap callbacks, action chips, and `AppFilterBar`.

- **Staff Management Feature (Completed):**
  - **Data Layer:** `StaffMemberModel`, `StaffAssignedEventModel`, `CreateStaffResponse` under `lib/src/features/staff/data/models/`. `StaffRepository` (`lib/src/features/staff/data/repositories/staff_repository.dart`) with `Idempotency-Key` headers, sync integration, and conflict handling (`StaffHasHistoryException`, `StaffLimitReachedException`).
  - **State Management:** `StaffProvider` (`lib/src/features/staff/presentation/providers/staff_provider.dart`) supporting status filters (`StaffFilter`: `all`, `active`, `invited`, `disabled`), real-time search with `normalizeArabicText`, optimistic updates, and global dependency injection in `lib/app.dart`.
  - **Staff List Screen (`StaffListScreen`):** YouTube-style `AppFilterBar` with dynamic counts, collapsible search bar, staff cards with initials avatars and assigned events count, pull-to-refresh, empty state, and right-aligned collapsing FAB.
  - **Staff Form Screen (`StaffFormScreen`):** Dual create/edit form with name, phone, email, and upcoming event assignment. Automatically launches `CredentialsSheet` upon creation.
  - **Staff Details Screen (`StaffDetailsScreen`):** Contact shortcuts (1-tap phone call `tel:`, WhatsApp `wa.me`), assigned events list with interactive manager, reset password, activate/deactivate, and delete with 409 conflict dialog.
  - **One-Time Credentials Sheet (`CredentialsSheet`):** Modal sheet displaying login identifier and temporary password (monospace), "Copy Credentials", "Send via WhatsApp" (`wa.me` localized pre-filled message), explicit warning that temporary password is shown only once, zero local storage, and zero logging.
  - **Reusable Staff Picker Sheet (`StaffPickerSheet`):** Universal single- and multi-select bottom sheet with instant Arabic-normalized filtering, active staff filter, empty state with `+ Add Staff` shortcut, and static `showSingle` / `showMulti` helpers exported for Event Details and upcoming Tasks feature.
  - **Forced Password Change (`ChangePasswordScreen`):** Forced first-login gate intercepting staff with `mustChangePassword == true` in `AuthGate`, calling `/api/accounts/change-password/`, updating secure storage, and routing to gate check-in scanner.
  - **More Menu Bottom Sheet Redesign:** Redesigned UI/UX with elevated cards, tinted icon containers (Sky Blue for Staff, Purple for Venues, Emerald for Profile, Amber for Help, Cyan for Analytics, Slate for Settings), subtitles, and haptic feedback (`HapticFeedback.lightImpact()`). Reordered secondary items so Staff Management is strictly index 1 (second choice, directly following Venues).
  - **Dashboard & Event Integrations:** Added RoleGate-protected quick action chip "Invite Staff" in `DashboardView` navigating to `/staff/new`. Added "Assigned Gate Staff" card with avatar chips and "Manage Staff" picker dialog to `EventDetailsScreen` overview. Connected Onboarding Step 4 to automated temporary password generation with `CredentialsSheet`.
  - **Bilingual Localization:** Fully localized in English and Arabic (`app_en.arb`, `app_ar.arb`, and `app_localizations.dart`). Complete 100% Arabic coverage across all staff screens, forms, dialogs, status badges, action buttons, hints, and error toasts.
  - **Permission Subclassing Fix (`accounts/staff_views.py`):** `IsOrganizerOrOwnerPermission` subclasses `BasePermission` with `has_object_permission`, preventing DRF `get_object()` `AttributeError` on detail endpoints.
  - **Unit & Provider Tests (`test/features/staff/staff_test.dart`):** Complete 6-test suite covering JSON parsing, computed properties (`initials`, `assignedEventIds`, status flags), status filtering, Arabic-aware search, and provider CRUD operations (100% test pass; 0 static analysis errors).
  - **Settings Screen UI/UX Optimization (`SettingsScreen`):** Streamlined `settings_screen.dart` from 666 down to 461 lines without adding any new widget files or increasing app bundle size. Unified with Facebook Dark/Light tokens (`AppColors.cardDark` `#242526`, `AppColors.cardBorderDark` `#3E4042`, `AppColors.textDark` `#E4E6EB`, `AppColors.textSecondaryDark` `#B0B3B8`, `AppColors.primary` `#6C4CE8`). Replaced redundant switches and duplicate sections with a clean profile/workspace card, side-by-side bilingual language selector with haptics, unified 3-way theme selector (`Light`, `Dark`, `System`), grouped system & Drift SQLite info card, and confirmation logout modal. (132/132 tests passing; 0 static analysis errors).
  - **More Menu Navigation Destinations (`HelpSupportScreen`, `ProfileScreen`, `AnalyticsScreen`):**
    - **Support Constants (`AppSupportConstants`):** Centralized support phone (`+218927633595`), WhatsApp link (`https://wa.me/218927633595`), email (`m.m.abuqamar@gmail.com`), and temporary policy URLs (`privacyPolicyUrl`, `termsOfServiceUrl`).
    - **Help & Support (`/help` -> `HelpSupportScreen`):** Direct contact action launchers (WhatsApp, Phone, Email via `url_launcher`), interactive accordion FAQ cards (offline check-in, staff management, venue maps, guest RSVPs), legal policy links, and platform build badge.
    - **Profile (`/profile` -> `ProfileScreen`):** User identity hero card with avatar initials and role badge, tenant/workspace details, SQLite Local-First status pill, account security with change password navigation, and confirmation logout dialog.
    - **Analytics (`/analytics` -> `AnalyticsScreen`):** 2x2 KPI metrics grid (Total & Upcoming Events, Active Venues, Invited & Checked-in Guests, Check-in Rate %), RSVP distribution with `AppStackedBar` (Confirmed, Pending, Declined), gate operations status, and `AppPullToRefresh` reusing single-trip `DashboardProvider` data.
    - **More Menu Sheet Hardening:** Wrapped in `SingleChildScrollView` to prevent flex overflows on small viewports and high font scaling; wired all 6 destinations to router.
    - **Full Bilingual Localization:** Complete Arabic (RTL) and English coverage across ARB catalogs and generated classes.
    - **Comprehensive Test Suite (`test/features/more/more_menu_items_test.dart`):** Widget test coverage for Help, Profile, Analytics, constants, and More menu destinations (137/137 tests passing; 0 static analysis errors).
  - **RTL vs LTR UX/UI Standards & Back Navigation Direction Unification:**
    - Standardized Top-Right placement for back navigation in Arabic (RTL) across all screen headers.
    - Fixed back button chevron direction: In RTL (Arabic), back chevron strictly points to the **RIGHT** (`>` via `Icons.arrow_forward_ios_rounded`), while in LTR (English), back chevron points to the **LEFT** (`<` via `Icons.arrow_back_ios_new_rounded`).
    - Unified universal back button across the entire app with `AppBackButton`. Removed all ad-hoc `flipInRtl: false` overrides from `event_details_screen.dart`, `event_form_screen.dart`, `staff_details_screen.dart`, `staff_form_screen.dart`, `staff_list_screen.dart`, and `venues_hub_screen.dart`. Added `AppBackButton` to `groups_screen.dart`.
    - Added RTL vs LTR UX/UI instructions to `.agents/skills/flutter-ui-ux/SKILL.md` and `.agents/rules/ui-ux-rules.md`.
  - **Consistent Floating Action Button (FAB) Elevation Across All Tabs:**
    - Resolved guests page FAB high-floating issue: moved FAB from body `Stack` to `Scaffold.floatingActionButton` with `AlwaysRightFloatFabLocation(offsetY: 70)`.
    - Unified FAB vertical elevation across `DashboardView`, `EventsView`, and `GuestsView` so all buttons sit comfortably right above the bottom navigation bar.
    - Adjusted `ListView` scroll bottom padding to 120px to ensure smooth, un-obscured scrolling.
    - Added widget tests in `test/core/widgets/app_back_button_test.dart` and updated `directory_guests_test.dart` (145/145 tests passing; 0 static analysis errors).
  - **Human-Readable Name & Workspace Resolution Across Mobile UI:**
    - Replaced raw UUIDs and machine tenant slugs (e.g. `941a63c7-9fb0-4e03-9c03-516c606b9577`) with real human names across `ProfileScreen`, `MoreMenuBottomSheet`, `SettingsScreen`, `DashboardView`, and `StaffMemberModel`.
    - Enhanced `_isUuidOrRawId` regex safeguarding in `AuthProvider` and `StaffMemberModel` to filter out 36-character hyphenated UUIDs, 32-character hex strings, embedded slugs, and machine strings.
    - Implemented `getLocalizedDisplayName(context)`, `getLocalizedWorkspace(context)`, and `getLocalizedRole(context)` in `AuthProvider` providing localized names and roles (e.g. `المنظم` in Arabic, `OWNER` / `Organizer` in English).
    - Preserved internal `tenantSlug` in `SecureStorageService` and `TenantInterceptor` for backend `X-Tenant-ID` routing.
    - Resolved horizontal layout overflow (`RIGHT OVERFLOWED BY 38 PIXELS`) in `ProfileScreen._buildInfoRow` with `Flexible(fit: FlexFit.loose)` on label and `Expanded` with `TextOverflow.ellipsis` on value.
    - Completely tokenized `ProfileScreen`, `MoreTabScaffold`, `CustomBottomNavBar`, `AppBackButton`, and `MoreMenuBottomSheet` using `context.colors` design tokens (`surface`, `border`, `accent`, `textPrimary`, `textSecondary`, `danger`, `success`), removing all ad-hoc colors and `isDark ?` conditionals.
    - Added background profile refresh in `AuthProvider.fetchUserProfile()` calling `/api/accounts/me/`.
    - 145/145 Flutter unit and widget tests passing; 0 static analysis errors.
  - **Profile Screen Hardening, Dynamic Name Editing & Universal RTL Back Chevron Fix (Completed):**
    - **Universal RTL Back Chevron Resolution (`AppBackButton`):** Fixed the back navigation chevron direction. In Flutter, `Icons.arrow_back_ios_new_rounded` has `matchTextDirection: true`. When rendered in an RTL environment (Arabic), Flutter automatically applies a horizontal mirror matrix (`scale X = -1.0`), cleanly rendering the chevron pointing to the **RIGHT** (`>`). In LTR (English), it renders pointing to the **LEFT** (`<`). Eliminated manual conditional icon swapping that previously caused a double-inversion rendering `<` in Arabic. Verified with widget tests in `test/core/widgets/app_back_button_test.dart`.
    - **Dynamic Name Editing & Backend Persistence (`PATCH /api/accounts/me/`):** Added `patch` method to `CurrentUserProfileView` in Django REST backend (`backend/app/accounts/views.py`), updating `full_name`, `first_name`, and `last_name` on `request.user`. Added `updateFullName` in `AuthProvider` updating local state, writing to `SecureStorageService`, and syncing to the backend. Added "Edit Name" action in `ProfileScreen` with modal bottom sheet, field validation, and success toast feedback.
    - **Context-Aware Localized Avatar Initials (`getLocalizedInitial`):** Added `getLocalizedInitial(context)` to `AuthProvider`. Derives clean single-character initials from localized display names (e.g. `'ا'` for `'المنظم'` in Arabic, `'O'` for `'Organizer'` in English, `'م'` for `'محمود'`), preventing erroneous `'0'` or `'U'` avatar displays.
    - **Zero-Overflow Layout Hardening (`ProfileScreen` & `SettingsScreen`):** Master-detail rows in `ProfileScreen._buildInfoRow` use `Flexible(fit: FlexFit.loose)` on labels and `Expanded` with `TextOverflow.ellipsis` on values, permanently eliminating the `RIGHT OVERFLOWED BY 38 PIXELS` error. Replaced remaining hardcoded colors in `SettingsScreen` with `context.colors` design tokens (`accent`, `accentHover`, `textOnAccent`, `success`, `successContainer`).
    - **Comprehensive Test Suite (`test/features/profile/profile_screen_test.dart`):** Added tests verifying UUID suppression, localized role and workspace values, Arabic avatar initials, and zero overflow on narrow 320px screens in RTL (148/148 tests passing; 0 analyzer errors).

  - **Human-Readable Identity, UUID Elimination & RTL Back Chevron (Completed):**
    - **Backend Full Name & Workspace Propagation:** Updated `backend/app/tenants/tasks.py` in `provision_tenant_schema` to assign `first_name`, `last_name`, and `full_name` from `Client` to the newly provisioned Organizer `User`. Updated `UnifiedLoginSerializer` and `CurrentUserProfileSerializer` in `backend/app/accounts/serializers.py` to filter out raw UUIDs and resolve human-friendly names (e.g. `'المنظم'` / `'موظف بوابة'` and `'مساحة العمل'`).
    - **Flutter AuthProvider Identity Sanitization:** Updated `isOwner` in `AuthProvider` to check both `'owner'` and `'organizer'`. Hardened `getLocalizedDisplayName`, `getLocalizedWorkspace`, `getLocalizedRole`, and `getLocalizedInitial` to guarantee that no raw UUID or machine identifier is ever displayed in UI headers, avatar chips, or settings cards.
    - **Universal RTL Back Navigation Chevron (`AppBackButton`):** In `app_back_button.dart`, dynamically select `Icons.arrow_forward_ios_rounded` when `isRtl` is true and `flipInRtl` is active, ensuring the back arrow points to the **RIGHT** (`>`) in RTL Arabic (returning to the previous screen) and to the **LEFT** (`<`) in LTR English.
    - **Zero-Overflow Profile Information Cards:** Guaranteed zero overflow in `ProfileScreen._buildInfoRow` by applying `Expanded(child: Text(..., overflow: TextOverflow.ellipsis))` alongside `Flexible(fit: FlexFit.loose)` on labels.

- **Design Token Theming & Adaptive Theme Migration (Completed):**
  - **Single Design-Token System (`lib/src/core/theme/`):** Replaced fragmented dark/light theme definitions and ad-hoc colors with unified tokens: `AppColorPalette`, `context.colors`, and `AppColors`. Facebook-style dark mode palette (`#18191A` canvas, `#242526` surface, `#3A3B3C` elevated inputs, `#3E4042` borders, `#E4E6EB` primary text, `#B0B3B8` secondary text, `#6C4CE8` brand violet).
  - **Adaptive Theme Architecture:** Integrated `adaptive_theme: 3.7.1` behind an isolated `ThemeModeController` (`lib/src/core/theme/theme_mode_controller.dart`), providing clean light/dark/system switching, state persistence, and `resolvedBrightness(context)` without leaking package internals to screens or providers.
  - **Dark Mode Contrast Hardening:** Fixed guest names and secondary list items appearing black in dark mode by binding all typography and list tiles strictly to `context.colors.textPrimary` and `context.colors.textSecondary`.
  - **App Renaming:** Updated branding to "فعاليات" in Arabic and "Faaliyat - GuestFlow" in English across native Android/iOS manifests and localized strings.

- **Tasks Management Feature (End-to-End Implementation Completed):**
  - **Backend Model & Endpoints (`backend/app/events/`):**
    - `Task` model in `events/models.py` (`event`, `title`, `description`, `assigned_to`, `due_at`, `priority`: `low`/`medium`/`high`, `is_completed`, `completed_at`, `completed_by`, `created_by`, `version`, `source`: `manual`/`suggested`, `suggested_key`).
    - Derived status: server-annotated `status` (`done` | `overdue` | `open`).
    - Permissions: Organizer has full CRUD; Staff has scoped visibility to assigned and unassigned open tasks for their assigned events, with completion toggling and a 10s undo window.
    - ViewSet: `TaskViewSet` at `/api/events/tasks/` equipped with `MutationEnvelopeMixin` for single-trip synchronization.
    - Aggregated summaries: Integrated `task_summary` into `EventSerializer` and `/api/events/dashboard/`.
  - **Local-First Drift Schema & Sync (`lib/src/core/database/`):**
    - Added `CachedTasks` table to Drift SQLite schema with indexes on `(eventId, status)` and `(assignedToId, status)`.
    - Integrated task changes and deletions into `AppDatabase.applySyncChanges` and single-trip mutation envelopes.
  - **Mobile UI & Architecture (`lib/src/features/tasks/`):**
    - `TasksView` bottom tab: YouTube-style filter bar (`All`, `Pending`, `Due Today`, `Overdue`, `Completed`), event selector dropdown, live search with Arabic normalization, priority indicators, swipe-to-complete with 10s undo toast, and collapsing FAB.
    - `CreateEditTaskSheet`: Bottom sheet with title, description, event picker, `StaffPickerSheet` assignment, priority selector, and date-time picker.
    - Integrations: Embedded task breakdown cards in `EventDetailsScreen` and dashboard attention links.

- **New Device Bootstrap Sync Bug Fix (Completed):**
  - **Root Cause:** When logging in or syncing on a new device (`meta.cursor == 0`), `GET /api/sync/bootstrap/` failed with a 500 error (`NameError: name 'timezone' is not defined` in `sync/serializers.py` line 34 and `events/serializers.py` line 367), preventing Drift SQLite from hydrating initial event, venue, guest, task, and shift records.
  - **Resolution:**
    - Added `from django.utils import timezone` to `backend/app/sync/serializers.py` and `backend/app/events/serializers.py`.
    - Added `from django.db.models import Count, Q, Sum` to `backend/app/events/serializers.py`.
    - Hardened `backend/app/sync/idempotency.py` to extract `Idempotency-Key` safely from both `request.headers` and `request.META['HTTP_IDEMPOTENCY_KEY']`.
    - Secured `record_idempotency` by encoding `response_data` via `json.loads(json.dumps(response_data, cls=JSONEncoder))` ensuring Decimal (venue coordinates) and datetime objects are safely stored in PostgreSQL `JSONField` without serialization errors.
    - Updated `backend/app/sync/tests.py` fixtures with valid venue addresses and coordinates.
    - Verified all 17/17 tests in `sync.tests` and 9/9 tests in `events.tests_tasks` pass with 100% success.

- **Staff Dark Mode Contrast & Theme Hardening (Completed):**
  - **Root Cause:** In dark mode, `StaffFormScreen` and staff dialogs rendered blinding white cards and low-contrast text because `ElevatedFieldCard` defaulted to hardcoded `Colors.white`, `AppButton` defaulted disabled backgrounds to `Color(0xFFE2E8F0)`, `AppTextField` lacked disabled/read-only tokens, and `staff_picker_sheet.dart` / `change_password_screen.dart` used `isDark ? Color(...) : Color(...)` conditionals.
  - **Resolution:**
    - Refactored `ElevatedFieldCard` default `backgroundColor` to `null` -> dynamically resolves to `context.colors.surface` with `context.colors.border` and elevation shadows.
    - Tokenized `AppButton` and `AppTextField` with dedicated `readOnly`, `disabledBorder`, `surfaceSunken` fill, and WCAG 4.5:1 text contrast (`textSecondary` on `surfaceSunken`).
    - Enforced immutable phone field in edit mode (`readOnly: isEdit`) with localized helper text.
    - Tokenized all screens and widgets in `features/staff` (`StaffFormScreen`, `StaffDetailsScreen`, `StaffListScreen`, `CredentialsSheet`, `StaffPickerSheet`, `ChangePasswordScreen`), completely eliminating `isDark` branching and hardcoded hex colors (including `staff_list_screen.dart:421`).
    - Standardized `AdaptiveTheme` (`package:adaptive_theme`) as the root theme provider with pre-computed design tokens accessed through `context.colors`, eliminating non-performant `isDark` ternary conditionals in widget build methods across the application.
    - Updated project skills (`flutter-ui-ux`, `flutter-performance`, `flutter-architecture`) and `.agents/rules/flutter-rules.md` to mandate `AdaptiveTheme` and forbid `isDark` branching.
    - Added comprehensive widget test suite `test/features/staff/staff_theme_test.dart` (all 7/7 tests passed).

- **External Launchers & Real-Device Launcher Hardening (Completed):**
  - **Root Causes on Real Devices:**
    1. Android 11+ Package Visibility: Missing `<queries>` in `AndroidManifest.xml` caused `canLaunchUrl` to return `false` for HTTPS, WhatsApp, and Google Maps.
    2. iOS URL Schemes: Missing `LSApplicationQueriesSchemes` in `Info.plist` for `whatsapp`, `comgooglemaps`, and `waze`.
    3. `canLaunchUrl` HTTPS Gating: Calling `canLaunchUrl` before launching standard HTTPS URLs fails on Android 11+ even when a browser exists.
    4. WhatsApp Number Normalization: `wa.me/` fails if the number contains `+`, spaces, dashes, or leading `00`.
    5. Platform-View Touch Swallowing: MapLibre native platform view swallowed touch events for overlay buttons in `LocationPickerScreen`.
  - **Resolution:**
    - Added comprehensive `<queries>` block to `AndroidManifest.xml` and `LSApplicationQueriesSchemes` to `Info.plist`.
    - Created pure `PhoneNormalizer` (`lib/src/core/utils/phone_normalizer.dart`): converts Arabic-Indic digits (`٠-٩`), strips leading `+` and `00`, prepends country code (`966`), and validates 8-15 digit international length.
    - Created centralized `ExternalLauncher` (`lib/src/core/utils/external_launcher.dart`):
      - Pure URI builders (`whatsappChatUri`, `whatsappNativeChatUri`, `googleDirectionsUri`, `appleMapsUri`, `wazeUri`, `geoUri`, `telUri`, `mailtoUri`).
      - Typed `LaunchResult` (`success`, `fallbackUsed`, `copiedToClipboard`, `failed`, `cancelled`).
      - Fallback chains: Native App -> Web URI -> Clipboard Copy -> AppToast user feedback. Never throws unhandled exceptions to UI.
      - Never gates HTTPS launches on `canLaunchUrl` on Android.
    - Migrated all 9 launch call sites across the entire application to `ExternalLauncher`.
    - Added `LocationPickerScreen` touch barrier (`GestureDetector(behavior: HitTestBehavior.opaque)`).
    - Added architecture guardrail test (`url_launcher_guardrail_test.dart`) preventing direct `package:url_launcher` imports outside `external_launcher.dart`. All 24/24 launcher tests passed.

- **AppToast Top Overlay Architecture (Completed):**
  - **Root Cause:** `CherryToast` wrapped its content inside a standard `AlertDialog`, inheriting the theme's dialog border and rendering a broken, rectangular outline box on physical devices.
  - **Resolution:** Completely replaced `CherryToast` with custom lightweight `_ToastOverlayWidget` inserted directly into Flutter's `OverlayEntry`. Features smooth slide-and-fade animation, drag-to-dismiss, and theme token styling (`colors.surface`, `colors.border`, `colors.accent`, `colors.danger`, `colors.success`).

- **Floating Action Button Safe-Area Hardening (Completed):**
  - Upgraded `AlwaysRightFloatFabLocation` to dynamically calculate `scaffoldGeometry.minViewPadding.bottom + 88.0` (with bottom nav bar) or `minViewPadding.bottom + 16.0` (without nav bar), guaranteeing consistent 16px floating clearance above the bottom navigation bar on physical devices with 34px gesture insets or 3-button navigation bars.

- **Phone Number Prefix & Country Architecture — Libya (+218) Standard (Completed):**
  - **Problem Statement:** Phone numbers across all user types and entities (Staff, Guests, Venues, Onboarding) previously defaulted to Saudi Arabia (`+966`) without any country dial code or flag selector in the UI. Domestic numbers entered as `0927633595` or `927633595` were mistakenly assigned `+966` or failed validation.
  - **Catalog & Asset Implementation:**
    - Created comprehensive country catalog asset `mobile/events/assets/data/countries.json` with 250+ nations and registered in `pubspec.yaml` (`- assets/data/`).
    - Prioritized Arab/MENA region with **Libya (`LY`, `+218`, `🇱🇾`, example `927633595`)** as index #0 and platform default.
    - Created immutable `CountryCode` model and synchronous in-memory `CountryCodes` catalog in `lib/src/core/models/country_code.dart` with `defaultCountry = Libya (+218)`, `findByDialCode`, `findByIso`, and prefix parsing `extractCountry`.
  - **Composite Phone Input Widget (`AppPhoneField`):**
    - Built production-ready `AppPhoneField` (`lib/src/core/widgets/app_phone_field.dart`) combining a dedicated country calling code button (flag + dial code) and an LTR national number input.
    - Automatically strips domestic leading zero on E.164 output (e.g. `0927633595` -> `+218927633595`).
    - Smart international paste detection: automatically resolves country code and sets flag if user pastes a number with international prefix `+`.
    - Meets WCAG 4.5:1 text contrast for read-only / disabled states (`readOnly: isEdit` in StaffFormScreen).
  - **Country Picker Modal (`CountryPickerBottomSheet`):**
    - Modal bottom sheet with bilingual search (Arabic Harakat & Alef normalization via `normalizeArabicText`, English, and dial code search).
    - Tokenized design with active country checkmark and haptic feedback.
  - **Backend & Core Utilities Alignment:**
    - Updated `PhoneNormalizer` (`lib/src/core/utils/phone_normalizer.dart`) with `defaultCountryCode = '218'`, Libyan mobile prefix recognition (`091`..`096`, `9`), and automatic leading zero stripping.
    - Updated Django backend `normalize_phone_number` (`backend/app/events/text_utils.py`) to default to `+218` (Libya), handling Libyan domestic numbers (`09...` 10 digits -> `+2189...`, `9...` 9 digits -> `+2189...`) while preserving existing international formats.
  - **Feature Integration Across Mobile App:**
    - `StaffFormScreen`: Integrated `AppPhoneField` with immutable phone in edit mode.
    - `AddGuestsSheet`: Integrated `AppPhoneField` for single-guest entry, updated bulk-import paste instructions to Libyan format, and aligned quick normalization with `PhoneNormalizer.toE164(raw, fallbackCountryCode: '218')`.
    - `VenueFormContent`: Integrated `AppPhoneField` for venue contact phone.
    - `OrganizerOnboardingWizardScreen`: Updated example phone placeholders to Libyan numbers (`092 123 4567`).
    - ARB localization files (`app_en.arb`, `app_ar.arb`): Updated phone validation error and hint strings to Libyan standard (`09xxxxxxxx` / `+2189xxxxxxxx`).
  - **Test Suite Verification:**
    - `test/core/widgets/app_phone_field_test.dart` (8/8 tests passed).
    - `test/core/utils/external_launcher_test.dart` (24/24 tests passed).
    - `test/features/staff/staff_theme_test.dart` (7/7 tests passed).
    - `test/features/staff/staff_test.dart` (6/6 tests passed).
    - `test/core/architecture/url_launcher_guardrail_test.dart` (1/1 tests passed).
    - Zero static analysis errors via `analyze_files`.

- **Venue Map Label Anti-Collision, Details Sheet Directions, & GuestFlow Rebranding (Completed):**
  - **Map Label Duplication Resolution:**
    - *Root Cause:* In `MapVenuesLayerController`, layer 6 (`venues-unclustered-labels`) filtered only on `['!', ['has', 'point_count']]`. When a venue was selected, both layer 6 (with font size 14, offset `[0, -3.2]`) and layer 7 (`venues-selected-label`, with font size 15, offset `[0, -3.4]`) rendered the label at the same time, producing duplicated text ghosting behind each other.
    - *Resolution:* Partitioned the label layers into mutually exclusive filters. Layer 6 now uses `['all', ['!', ['has', 'point_count']], ['!=', ['get', 'is_selected'], true]]`, while layer 7 uses `['all', ['!', ['has', 'point_count']], ['==', ['get', 'is_selected'], true]]`. Exactly one label is rendered per venue with zero ghosting.
  - **Venue Details Sheet Navigation & Directions:**
    - *Root Cause:* Users previously had to tap "Share" (which opened `VenueShareSheet`) just to access external navigation apps (Google Maps, Apple Maps, Waze).
    - *Resolution:* Directly integrated the Directions action into `VenueDetailsSheet`:
      - Added dedicated Directions & Navigation card in the sheet body with one-tap Google Maps button, Apple Maps, Waze, and GPS coordinates clipboard copy.
      - Added direct "Directions" button (`ElevatedButton.icon`, Google Blue) in the bottom action bar that launches Google Maps via `ExternalLauncher.openDirections`.
      - Updated `EventVenueDialog` so its "Directions" button launches navigation with `ExternalLauncher.openDirections` instead of merely copying text.
  - **Platform-Wide App Rebranding to "GuestFlow":**
    - Replaced legacy app names ("فعاليات" and "Faaliyat" / "events") across all platform targets:
      - Flutter ARB: `appTitle: "GuestFlow"` in `app_en.arb` and `app_ar.arb`.
      - Flutter Localization classes: `appTitle => 'GuestFlow'` in `app_localizations_en.dart` and `app_localizations_ar.dart`.
      - Root `App` fallback title: `onGenerateTitle: ... ?? 'GuestFlow'`.
      - Android: Updated `app_name` to "GuestFlow" in `android/app/src/main/res/values/strings.xml` and `res/values-ar/strings.xml`.
      - iOS: Updated `CFBundleDisplayName` and `CFBundleName` to "GuestFlow" in `ios/Runner/Info.plist`.
      - Web: Updated `<title>` and `<meta name="apple-mobile-web-app-title">` in `web/index.html`, and `name`/`short_name` in `web/manifest.json`.
  - **Verification:**
    - 44/44 unit and widget tests passing across `map_venues_layer_controller_test.dart`, `venues_provider_test.dart`, `venue_location_test.dart`, `map_style_service_test.dart`, `venues_hub_sheet_test.dart`, `external_launcher_test.dart`, and `url_launcher_guardrail_test.dart`.
    - Zero static analysis errors via `analyze_files`.

  - **Multi-Select & Bulk Delete Across Guests, Staff, and Venues (Completed):**
    - **Global Guest Directory Bulk Delete (`DirectoryGuestsProvider` & `GuestsView`):**
      - Implemented `deleteSelected()` in `DirectoryGuestsProvider` with support for local-first Drift database synchronization and batch API deletion.
      - Added bulk delete action button to `_buildMultiSelectBar` in `GuestsView` with localized confirmation dialog (`bulkDeleteTitle`, `bulkDeleteConfirm(count)`), destructive styling via `context.colors.danger`, and instant success feedback via `AppToast.success(l10n.guestsDeletedSuccess)`.
    - **Staff Management Multi-Select on Long Press (`StaffProvider` & `StaffListScreen`):**
      - Added full selection state to `StaffProvider`: `_selectedIds`, `isMultiSelectMode`, `selectedCount`, `isStaffSelected()`, `startSelection()`, `toggleSelection()`, `selectAll()`, `clearSelection()`, and `deleteSelected()`.
      - Enhanced `StaffListScreen`: Long press on any staff card triggers `HapticFeedback.mediumImpact()` and activates selection mode; cards display leading checkboxes and `colors.accent` highlight borders.
      - Integrated floating bottom action bar (`_buildMultiSelectBar`) with live selected count label, "Select All", destructive "Delete" button with confirmation dialog (`bulkDeleteStaffTitle`, `bulkDeleteStaffConfirm(count)`), "Cancel", and automatic hiding of the "Add Staff" FAB.
    - **Venues Hub Multi-Select on Long Press (`VenuesProvider`, `VenueListItem`, & `VenuesHubScreen`):**
      - Added full selection state to `VenuesProvider`: `_selectedIds`, `isMultiSelectMode`, `selectedCount`, `isVenueSelected()`, `startSelection()`, `toggleSelection()`, `selectAll()`, `clearSelection()`, and `deleteSelected()`.
      - Enhanced `VenueListItem`: Added `onLongPress` and `isMultiSelectMode` properties; renders leading checkbox and accent border during multi-select while hiding the trailing 3-dots popup menu.
      - Enhanced `VenuesHubScreen`: Long press on any venue list item triggers haptic feedback and enters multi-select mode; displays floating bottom action bar with "Select All", destructive "Delete" with confirmation dialog (`bulkDeleteVenuesTitle`, `bulkDeleteVenuesConfirm(count)`), and "Cancel". Re-syncs vector map layers (`_layerController.updateVenues()`) on successful deletion and hides the "New Venue" FAB during multi-select.
    - **Localization & Test Coverage:**
      - Added localized strings in English and Arabic (`app_en.arb`, `app_ar.arb`, `app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_ar.dart`): `bulkDeleteStaffTitle`, `bulkDeleteStaffConfirm`, `bulkDeleteVenuesTitle`, `bulkDeleteVenuesConfirm`, `venuesDeletedSuccess`, and `guestsDeletedSuccess`.
      - Unit and widget test suite in `directory_guests_test.dart`, `staff_test.dart`, and `venues_provider_test.dart` (30/30 tests passing, 0 analyzer errors).

- **Mobile MVP 1 & Permissions Strategy (Source of Truth):**
  - **Full Feature Development in MVP 1:** Build and wire all platform capabilities, UI flows, and management features first across the mobile application.
  - **Permission Gating via RoleGate:** Use `RoleGate` and user permission catalogs (`hasPermission`, `role == 'staff'`) to cleanly hide, restrict, or show actions and UI components for gate/shift staff without fragmenting the codebase or creating divergent UI paths.

---

## 5. Maintenance Protocol for Agents

1. **Before Starting Any Task:** Read `doc/project-blueprint.md` / `blueprint.md`. Use this to understand current tools, packages, paths, and architecture without unnecessary codebase scanning.
2. **After Completing Any Task:** Modify and update `doc/project-blueprint.md` AND `blueprint.md` with:
   - Newly created or modified files/directories.
   - Newly implemented features, tools, or dependencies.
   - Updated architecture or API endpoints.
   - Completed workflow steps.

## SOLID Principles (Rule and Skill)
- Added .agents/rules/solid-principles.md
- Added .agents/skills/solid-principles/SKILL.md
- Added doc/SOLID_PRINCIPLES.md
- Integrated SOLID principles (SRP, OCP, LSP, ISP, DIP) into architecture and coding standards.

## Provider-Agnostic Integration Architecture (Rule and Skill)
- Added `.agents/skills/provider-agnostic-integration-architecture/SKILL.md`
- Added `.agents/rules/provider-agnostic-integration-architecture.md`
- Added `.cursor/rules/provider-agnostic-integration-architecture.mdc`
- Mandates Hexagonal Architecture (Ports and Adapters), interchangeable adapters, asynchronous Celery queues, Transactional Outbox, webhook isolation, and strict tenant isolation for all third-party external integrations (WhatsApp, SMS, Email, Payments, Cloud Storage).
- Updated `AGENTS.md`, `.agents/AGENTS.md`, and `.agents/workflows/api-integration.md` to enforce this rule across all integrations.

## Widget Reuse Protocol (MANDATORY)
- **Do NOT create new widgets if a matching or adaptable widget already exists in `lib/src/core/widgets/`.**
- Always inspect `lib/src/core/widgets/` first before creating any UI component (e.g., `ElevatedFieldCard`, `AppButton`, `RoleGate`, `AppToast`, `AppTextField`, `AppProgressBar`, `AppSegmentedControl`, `MoreTabScaffold`, `AppPullToRefresh`, `AppEmptyState`, etc.).
- When styling cards, surfaces, or buttons, reuse the established Facebook-style theme tokens and existing core widgets to preserve UI/UX consistency across the app.
- **Pull-to-Refresh Standard (Facebook Style):** Never use static refresh buttons in AppBars. Always wrap screens in `AppPullToRefresh` to provide natural top-to-bottom drag refresh with haptic feedback.
- **Empty States & Zero-State Onboarding:** Never show dead-end empty states. Always use `AppEmptyState` with an actionable Call-To-Action button (e.g. "Create First Event" opening `CreateEventDialog`) that opens the creation flow directly. Ensure pull-to-refresh remains functional even on empty states.


