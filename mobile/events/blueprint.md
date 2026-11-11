# GuestFlow - Project Blueprint & Source of Truth

> [!IMPORTANT]
> **Source of Truth Rule for AI Agents**: ALWAYS read this file (`blueprint.md` / `doc/project-blueprint.md`) BEFORE planning, searching, or coding. DO NOT scan or re-read the entire codebase repeatedly. ALWAYS update this file immediately after completing any coding task or architectural change.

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
- **Docker Infrastructure:** Configured & verified (`web`, `celery_worker`, `db`, `rabbitmq`). Gunicorn configured with `--reload` for live-reloading in development.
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
- `SettingsScreen`: Interactive Arabic/English language selector cards (dynamic RTL/LTR switching) and 3-way theme mode selector (Light/Dark/System + adaptive switch).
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
- **Mobile MVP 1 & Permissions Strategy (Source of Truth):**
  - **Full Feature Development in MVP 1:** Build and wire all platform capabilities, UI flows, and management features first across the mobile application.
  - **Permission Gating via RoleGate:** Use `RoleGate` and user permission catalogs (`hasPermission`, `role == 'staff'`) to cleanly hide, restrict, or show actions and UI components for gate/shift staff without fragmenting the codebase or creating divergent UI paths.

---

## 5. Maintenance Protocol for Agents

1. **Before Starting Any Task:** Read `blueprint.md` / `doc/project-blueprint.md`. Use this to understand current tools, packages, paths, and architecture without unnecessary codebase scanning.
2. **After Completing Any Task:** Modify and update `blueprint.md` AND `doc/project-blueprint.md` with:
   - Newly created or modified files/directories.
   - Newly implemented features, tools, or dependencies.
   - Updated architecture or API endpoints.
   - Completed workflow steps.

## SOLID Principles (Rule and Skill)
- Added .agents/rules/solid-principles.md
- Added .agents/skills/solid-principles/SKILL.md
- Added doc/SOLID_PRINCIPLES.md
- Integrated SOLID principles (SRP, OCP, LSP, ISP, DIP) into architecture and coding standards.

## Widget Reuse Protocol (MANDATORY)
- **Do NOT create new widgets if a matching or adaptable widget already exists in `lib/src/core/widgets/`.**
- Always inspect `lib/src/core/widgets/` first before creating any UI component (e.g., `ElevatedFieldCard`, `AppButton`, `RoleGate`, `AppToast`, `AppTextField`, `AppProgressBar`, `AppSegmentedControl`, `MoreTabScaffold`, `AppPullToRefresh`, `AppEmptyState`, etc.).
- When styling cards, surfaces, or buttons, reuse the established Facebook-style theme tokens and existing core widgets to preserve UI/UX consistency across the app.
- **Pull-to-Refresh Standard (Facebook Style):** Never use static refresh buttons in AppBars. Always wrap screens in `AppPullToRefresh` to provide natural top-to-bottom drag refresh with haptic feedback.
- **Empty States & Zero-State Onboarding:** Never show dead-end empty states. Always use `AppEmptyState` with an actionable Call-To-Action button (e.g. "Create First Event" opening `CreateEventDialog`) that opens the creation flow directly. Ensure pull-to-refresh remains functional even on empty states.


