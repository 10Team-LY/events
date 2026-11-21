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

### Web Frontends (`/web`)
- **Framework:** Next.js 14 (App Router), React 18, TypeScript, Tailwind CSS
- **Design Tokens:** Charcoal Facebook dark mode (`#18191A`, `#242526`, `#3A3B3C`, `#3E4042`, `#E4E6EB`) and clean light mode.
- **Features:**
  - **Admin Website (`/web/admin`):** Dedicated Next.js Super Admin portal for tenant management, cascade schema deletion, and infrastructure telemetry.
  - **Organizer Website (`/web/organizer` - Planned):** Separate dedicated website in `/web/organizer` to be built in the future for organizers.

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
- **Staff Management & Security Architecture (Completed):**
  - **User Model Additions (`accounts/models.py`):** Added `full_name`, `must_change_password`, `temp_password_expires_at`, `disabled_at`, `invited_at`, `token_version` (session revocation), auto-sync of name in `save()`, derived `status` property (`invited`/`active`/`disabled`), and tenant-level staff constraints.
  - **Database Migration:** Safe migration `0004_add_staff_management_fields.py`.
  - **JWT Session Revocation (`accounts/authentication.py`):** Enhanced `TenantJWTAuthentication` to check `user.is_active` and compare `validated_token['token_version']` against `user.token_version`. Instant `401 Unauthorized` (`user_inactive` / `token_revoked`) triggers client-side local cache wipe and logout.
  - **Staff Service & Password Security (`accounts/staff_service.py`):** Cryptographically secure, human-readable 10-char temporary password generator (`[2-9a-km-zA-HJ-NP-Z]`). Atomic `assign_staff_to_events` and `assign_staff_to_event` ensuring consistency between staff and event relationships.
  - **Serializers (`accounts/serializers.py`):** `StaffListSerializer` (with assigned events count and derived status), `StaffDetailSerializer` (nested assigned events), `StaffCreateSerializer` (with tenant-scoped uniqueness checks), `StaffUpdateSerializer`, and `ChangePasswordSerializer`.
  - **Staff API ViewSet (`accounts/staff_views.py`):** `StaffViewSet` at `/api/accounts/staff/` (Owner/Organizer only): list (Arabic search, status filters, event scoping), create (returns `temporary_password` once, never logged or stored in plain text), retrieve, partial_update, deactivate, activate, reset-password, assign-events, and delete protection (returns `409 Conflict` with `code="staff_has_history"` if check-in logs or history exist).
  - **Forced First-Login Change Password:** Endpoint `POST /api/accounts/change-password/` validates old temporary password, updates password, clears `must_change_password`, bumps `token_version`, and issues fresh tokens.
  - **Sync Isolation:** Staff rows and updates are synced exclusively to organizer/owner devices; gate staff devices are strictly restricted to assigned events and tickets.
  - **Comprehensive Unit Tests (`accounts/tests_staff.py`):** Complete test suite covering password generation, hashing, one-time disclosure, 401 token revocation, 409 delete protection, phone normalization, and tenant isolation.
- **Phone Number and Email Uniqueness Multi-Tenant Architecture (Completed):**
  - **Organizers (Global Uniqueness):**
    - `Client` (`tenants_client`): Enforced `unique_organizer_contact_email` and `unique_organizer_contact_phone` conditional constraints on `Client` (ignoring empty strings).
    - `UserDirectory` (`tenants_userdirectory`): Dropped global table-level `unique=True` on `phone_number` and `email`. Added role-conditional constraints `unique_organizer_phone_userdir` and `unique_organizer_email_userdir` for `role__in=['organizer', 'owner']`.
    - `TenantRegisterSerializer`: Added HTTP-level uniqueness validation for `contact_email` and `contact_phone` against `Client` and `UserDirectory`.
    - `CheckAvailabilityView`: Scoped to `role__in=['organizer', 'owner', 'admin']` so staff/guest contacts in other tenants do not falsely block new organizer registration.
  - **Staff (Tenant-Level Uniqueness):**
    - `User` (`accounts_user`): Replaced `unique_tenant_user_phone` with `unique_tenant_staff_phone` (`fields=['phone_number']`, `condition=Q(role='staff', phone_number__gt='')`) and `unique_tenant_staff_email` (`fields=['email']`, `condition=Q(role='staff', email__gt='')`).
    - `UserDirectory`: Added composite tenant constraints `unique_staff_phone_per_tenant_userdir` (`fields=['tenant', 'phone_number']`) and `unique_staff_email_per_tenant_userdir` (`fields=['tenant', 'email']`) for `role='staff'`.
    - `StaffCreateSerializer` & `StaffUpdateSerializer`: Enforces uniqueness within the active tenant strictly for `role=staff`.
    - `StaffViewSet`: Added automatic username collision fallback (`staff_{phone_number}`) and tenant-scoped `UserDirectory` updates/deletion.
    - `UnifiedLoginSerializer`: Enhanced multi-candidate resolution across tenant schemas when staff in different workspaces share a phone number or email.
  - **Guests (Tenant-Level Uniqueness):**
    - `Guest` (`guests_guest`): Added `email` field (`models.EmailField(blank=True, default='', db_index=True)`).
    - `Guest` Constraints: Added conditional `unique_tenant_guest_phone` (`phone__gt=''`) and `unique_tenant_guest_email` (`email__gt=''`).
    - `DirectoryGuestSerializer` & `GuestViewSet`: Added `email` field, tenant-level validation, search filtering, and bulk import support.
    - Flutter: Added `email` field to `DirectoryGuestModel`.
  - **Migrations:** Applied `tenants.0008_update_uniqueness_constraints`, `accounts.0005_update_staff_uniqueness_constraints`, and `guests.0003_add_guest_email_and_constraints`.
  - **Automated Tests (`accounts/tests_uniqueness.py`):** 17 automated tests passing with 100% success covering positive, negative, cross-tenant, cross-entity, empty email, and unified login scenarios.
- **Event Creation Wizard & Venue Scheduling Backend (Completed & Tested):**
  - **Draft Events Lifecycle:** Added `EventStatus.DRAFT = 'draft'`, `wizard_step` (PositiveSmallIntegerField, default 1), and `published_at` to `Event` model. Migration `events.0015` applied across all schemas. Staff accounts strictly excluded from draft events. Draft events bypass mandatory venue validation on initial step.
  - **Periodic Draft Cleanup:** Celery beat task `delete_stale_draft_events(retention_days=30)` in `events/tasks.py` periodically purges stale drafts older than 30 days.
  - **Venue Scheduling & Conflict Prevention (`events/availability_service.py`):**
    - Enforced mandatory `ends_at` (default start + 4h) with half-open `[date, ends_at)` intervals.
    - `GET /api/events/venues/availability/?starts_at=...&ends_at=...`: Returns batch list of venue availability with `is_available` and `conflicts`.
    - `GET /api/events/venues/{id}/schedule/?from=...&to=...`: Returns venue booking schedule with time intervals.
    - `POST /api/events/events/{id}/publish/`: Authoritative conflict prevention using `Venue.objects.select_for_update()` row lock. Returns `409 Conflict` with `code="venue_conflict"` and `next_available_slots` (up to 3 non-conflicting slots).
  - **Staff Roles & Granular Capabilities (`events/capabilities.py` & `events/staff_service.py`):**
    - Added `default_role` (`gate_scanner`, `reception`, `usher`, `supervisor`) to `User` in `accounts/models.py`.
    - Capabilities catalog: `scan_tickets`, `manual_checkin`, `view_guests`, `view_phone_numbers`, `edit_rsvp`, `seat_guests`, `complete_tasks`.
    - `EventStaff` through-model in `events/models.py` (`event`, `staff`, `role`, `capabilities`, `gate_name`, `shift_start`, `shift_end`, `instructions`, `source`, `accepted_at`).
    - `GET /api/events/events/{id}/staff-suggestions/`: Proposes staff assignments matching default roles, distributes gate scanners across gates round-robin, detects double-booking conflicts, and supplies reasons.
    - `PUT /api/events/events/{id}/staff/`: Atomically replaces staff assignments with conflict warnings.
    - `HasEventCapability` permission enforcement across check-in, guest list (masked phone numbers), RSVP editing, seating, and task completion.
  - **Tables & Seating Management Module (`events/seating_service.py`):**
    - `Table` model extended with `name`, `shape` (`round` / `rect`), `zone`, `pos_x`, `pos_y`.
    - `EventGuest` extended with `seat_locked = BooleanField(default=False)`.
    - Universal seat accounting: `calculate_party_seats` (`declined` = 0; `confirmed` = `1 + confirmed_companions`; `pending` = `1 + allowed_companions`).
    - `POST /api/events/events/{id}/generate-tables/`: Batch table generation supporting custom shapes and zones.
    - `POST /api/events/events/{id}/copy-tables/`: Clones table layout and capacities from another event.
    - `POST /api/events/events/{id}/auto-seat/`: Deterministic auto-seating with group clustering, locked guest protection, balanced/sequential modes, spare seat buffer, dry-run diff preview, and optimistic plan versioning.
    - `POST /api/events/events/{id}/clear-seating/`: Unseats all non-locked guests for the event.
    - `POST /api/events/guests/move/`: Atomic guest moves under `select_for_update()` row locks with capacity validation and locked guest protection.
    - `POST /api/events/guests/{id}/toggle-lock/`: Toggles guest seat lock.
    - `TableViewSet.destroy()`: Returns `409 Conflict` (`table_has_guests`) if seated guests exist.
- **Tripoli Map Baseline & Generic Stepper Refactoring (Mobile Core):**
  - Migrated `MapConfig.defaultCenter` from Riyadh to Tripoli, Libya (`LatLng(32.8872, 13.1913)`, defaultZoom `11.0`).
  - Extracted centralized generic `WizardStepScaffold` to `lib/src/core/widgets/wizard_step_scaffold.dart` using design tokens (`context.colors`), supporting step headers, progress bars, skip actions, and "Save draft and exit" callbacks.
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
  - **Local-First Data Persistence, Staff SQLite Sync & Venues Dropdown Architecture (Phase E Completed):**
    - **Root Cause Resolution for Empty Venues Dropdown:**
      - Fixed reference inequality failure in `DropdownButton<VenueModel>` by adding `operator ==` and `hashCode` based on `id` in `VenueModel` (`mobile/events/lib/src/features/home/data/models/venue_model.dart`).
      - Eliminated redundant, blocking network call `dashProvider.repository.fetchVenues(isActive: true)` in `event_form_screen.dart` (`_loadVenues()`). Replaced with immediate local Drift SQLite reading via ambient `VenuesProvider` and fallback to `AppDatabase.getVenues()`.
      - Updated `EventsView._openCreateEvent` and `CreateEventDialog` to read and watch ambient `VenuesProvider.allVenues` rather than `DashboardProvider.venues`, eliminating false empty-venue states and unnecessary modal dialogs.
    - **Dedicated `VenuesRepository` & Singleton Provider Life Cycle:**
      - Created `VenuesRepository` (`lib/src/features/venues/data/repositories/venues_repository.dart`) with local SQLite stream methods (`watchVenues`, `watchAllVenues`, `getLocalVenues`, `getAllLocalVenues`) and mutation envelope reconciliation (`_applyEnvelope`).
      - Promoted `VenuesRepository` and `VenuesProvider` to root `MultiProvider` in `lib/app.dart`.
      - Refactored `VenuesHubScreen` to consume the ambient `VenuesProvider`, eliminating transient provider disposal on navigation.
    - **Staff Local-First Persistence & Synchronization Engine:**
      - Added typed `StaffTable` (`LocalStaff`) to `AppDatabase` in `lib/src/core/database/app_database.dart` with schema bump to version 3 and safe migration `from == 2 && to >= 3 => await m.createTable(staffTable)`.
      - Added `StaffMemberModel.fromLocal(LocalStaff)` and `toCompanion()`, alongside ID-based `operator ==` and `hashCode`.
      - Implemented atomic `'staff'` upsert and delete handlers in `AppDatabase.applySyncChanges()` and updated `getTotalCachedCount()`.
      - Updated backend sync registry (`backend/app/sync/serializers.py`): mapped `User` in `SyncRegistry.ENTITIES['staff']` and `SyncRegistry.MODEL_TO_ENTITY` so `ChangesSyncView` pulls staff changes.
      - Updated `StaffViewSet` (`backend/app/accounts/staff_views.py`) to record `ChangeLog` entries and return mutation envelopes for `create`, `partial_update`, `deactivate`, `activate`, and `destroy`.
      - Fixed `backend/app/accounts/staff_service.py` (`record_changes_bulk`) to pass change dictionaries instead of tuples.
      - Injected `AppDatabase` and `SyncService` into `StaffProvider`, listening to reactive `watchStaff()` Drift SQLite stream.
    - **Onboarding Local-First Persistence & Background Delta Sync:**
      - Injected `AppDatabase` into `OnboardingRepository` (`lib/src/features/onboarding/data/repositories/onboarding_repository.dart`), ensuring venues and events created in the onboarding wizard are immediately saved to Drift SQLite.
      - Updated `_DataReadyGateState._checkData()` in `auth_gate.dart`: if Tier-1 data is present locally, display the UI immediately without blocking and launch asynchronous background delta sync (`syncService.syncDelta().ignore()`).
    - **Verification & Test Coverage:**
      - 100% pass across Flutter unit tests (`venues_provider_test.dart`, `tenant_isolation_test.dart`).
      - 100% pass across Django backend test suites (`accounts`, `sync`).
      - 0 static analysis errors in `flutter analyze`.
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

    - **Omnipresent Multi-Channel Communication Suite (Normal Call, WhatsApp Chat, WhatsApp Call - Completed):**
      - **ExternalLauncher Extension (`ExternalLauncher.openWhatsAppCall`):**
        - Added `openWhatsAppCall(phone, {context, fallbackCountryCode})` in `lib/src/core/utils/external_launcher.dart` providing direct deep-linking to the contact's WhatsApp conversation (`whatsapp://send?phone=$digits` / `https://wa.me/$digits`), granting users instant 1-tap access to WhatsApp voice and video calling.
        - Refactored `whatsappChatUri` and `whatsappNativeChatUri` to cleanly omit redundant query parameters when message text is empty.
        - Refined fallback chain: when both native app and web links fail, cleanly copies the contact's phone number to the clipboard and presents an informative localized toast (`couldNotOpenWhatsApp`).
      - **Guest Communication Integrations:**
        - `GuestListItem` (`guest_list_item.dart`): Added `onWhatsAppCall` property and rendered green WhatsApp call icon (`Icons.phone_in_talk_rounded`, `#25D366`) alongside WhatsApp chat (`Icons.chat_bubble_outline_rounded`, `#25D366`) and normal cellular call (`Icons.call_outlined`, `#8B6BF7`) with localized tooltips.
        - `EventGuestsPanel` (`event_guests_panel.dart`): Implemented `_whatsAppCallGuest(phone)` and connected to `GuestListItem.onWhatsAppCall`.
        - `GuestDetailsSheet` (`guest_details_sheet.dart`): Added WhatsApp call button in a balanced 3-column communication action bar (Call, WhatsApp Chat, WhatsApp Call), positioning the organizer RSVP management button full-width below.
        - `DirectoryGuestDetailsSheet` (`directory_guest_details_sheet.dart`): Added WhatsApp call `IconButton.filledTonal` with tooltip.
        - `GuestsView` (`guests_view.dart`): Embedded instant 1-tap communication icons (WhatsApp Chat, WhatsApp Call, Phone Call) directly on directory guest cards in the global directory view when not in multi-selection mode.
      - **Staff Communication Integrations:**
        - `StaffDetailsScreen` (`staff_details_screen.dart`): Added WhatsApp call action button (`Icons.phone_in_talk_rounded`, `#25D366`, `WA Call` / `اتصال واتساب`) to the quick actions row with `_callWhatsApp(phone)`.
        - `StaffListScreen` (`staff_list_screen.dart`): Added quick communication action icons (WhatsApp Chat, WhatsApp Call, Phone Call) directly to each `StaffListCard` in the staff directory list.
        - `EventDetailsScreen` (`event_details_screen.dart`): Upgraded assigned staff chips to `ActionChip` navigating directly to `StaffDetailsScreen` (`/staff/:id`) on tap.
      - **Internationalization & Testing:**
        - Added bilingual localization strings (`whatsAppCallAction`, `whatsAppCallGuestTooltip`) across `app_en.arb`, `app_ar.arb`, `app_localizations.dart`, `app_localizations_en.dart`, and `app_localizations_ar.dart`.
        - Unit test suite in `test/core/utils/external_launcher_test.dart` and architectural guardrail test `test/core/architecture/url_launcher_guardrail_test.dart` verifying empty message URLs and WhatsApp call delegation (28/28 tests passing, 0 analyzer errors).

    - **Centralized Event-Driven Connectivity Monitor & Health Verification (Completed):**
      - **Backend Endpoints Cleanup (`backend/app/core/`):**
        - Removed unnecessary `/api/health/ready/` and `/api/v1/health/ready/` endpoints and `HealthReadyView` from `core/urls.py`, `core/urls_public.py`, and `core/views.py`.
        - The backend API generates zero overhead for connectivity monitoring; all internet reachability detection is handled strictly at the OS level on mobile devices.
      - **Mobile Network Layer (`lib/src/core/network/connectivity/`):**
        - `ConnectivityState`: Immutable state model representing `checking`, `online`, `offline`, and `reconnecting` with `hasNetworkInterface`, `isBackendReachable`, and `retryAttempt`.
        - `BackendHealthChecker`: Single-flight health verifier reusing the app's existing `Dio` instance with strict 4s timeouts (`connectTimeout`, `receiveTimeout`), `isHealthCheck` tagging, and `Completer`-based deduplication.
        - `ConnectivityMonitor`: The single source of truth for connectivity. Owns one `connectivity_plus` stream, debounces interface switches (300ms), transitions immediately to `offline` on interface loss without HTTP requests, and verifies reachability when an interface is detected.
        - **Zero Polling When Online:** Completely avoids periodic timers and background polling while online.
        - **Limited Exponential Backoff with Jitter:** When network is present but backend is unreachable, schedules retries (5s, 10s, 20s, 30s max) with ±15% random jitter.
        - **Lifecycle Awareness (`WidgetsBindingObserver`):** Pauses retry timers when app is backgrounded (`paused`/`hidden`) to conserve battery and CPU; performs a single controlled verification upon app resume (`resumed`).
        - `NetworkStatusInterceptor`: Passive Dio interceptor observing live application traffic. Any 2xx response immediately confirms reachability and resets retry backoff. True network-level failures (socket timeouts, drops) notify the monitor, while normal HTTP application responses (400, 401, 403, 404, 409, 422) never mark the app offline.
      - **SyncService Integration (`lib/src/core/sync/sync_service.dart`):**
        - Refactored `SyncService` to eliminate duplicate `Connectivity` subscriptions and listen directly to `ConnectivityMonitor`.
        - Triggers `syncDelta()` only upon a genuine transition from `offline` to `online`, strictly preventing duplicate concurrent synchronizations.
      - **Global Root Connectivity Banner (`lib/src/core/widgets/global_connectivity_banner.dart`):**
        - Mounted in `MaterialApp.router` root builder in `app.dart`.
        - Displays non-intrusive animated status banner:
          - Offline: Warning container with localized "You're offline. Your data is saved locally."
          - Reconnecting: Info container with subtle progress indicator and "Reconnecting..."
          - Syncing: Info container with spinner and "Synchronizing pending changes..."
          - Recovered: Success container with "You're back online." that automatically dismisses after 3 seconds.
        - Fully compliant with design tokens (`context.colors`), dark/light themes, and RTL/LTR Arabic and English localization.
      - **Test Coverage:**
        - Unit test suite `test/core/network/connectivity_monitor_test.dart` covering all 15 scenarios (startup without network, Wi-Fi reachability, backend failure backoff, interface switching debounce, simultaneous deduplication, retry jitter, lifecycle background/foreground, HTTP 401/403 pass-through, SyncService single-trigger, and 30-min zero-polling verification).
        - Widget test suite `test/core/widgets/global_connectivity_banner_test.dart` verifying all banner states, RTL Arabic rendering, and auto-dismissal. 100% test pass (58/58 tests passing, 0 analyzer errors).

    - **Offline-First Startup and Authentication (Phase A Completed):**
      - **Root-Cause Discovery & Elimination:** Cold boot in airplane mode previously failed because `AuthInterceptor.onRequest` automatically called `_refreshToken()` when an access token was expiring/expired. When offline, `refreshDio.post()` caught connection errors and unconditionally called `onLogout()` and rejected with `UnauthorizedException()`, wiping local session credentials.
      - **Classified Token Refresh (`AuthInterceptor`):**
        - Errors during token refresh are strictly classified into `TokenRefreshResult.success`, `TokenRefreshResult.unauthorized`, and `TokenRefreshResult.networkError`.
        - Connection timeouts, socket drops, DNS errors, 5xx responses, and captive portals return `TokenRefreshResult.networkError`, strictly preserving local credentials and offline state without calling `onLogout()`.
        - Only true 401/403 `invalid_grant` or token revocation responses trigger `onLogout()`.
        - Single-flight refresh completer (`Completer<TokenRefreshResult>? _refreshCompleter`) prevents duplicate concurrent refresh requests.
        - Automatic `lastServerVerifiedAt` stamping on all 2xx responses containing an `Authorization` header.
      - **Session Restore & Security Grace Window (`AuthProvider` & `SecureStorageService`):**
        - Introduced `AuthStatus`: `unauthenticated`, `authenticated`, and `authenticatedOffline`.
        - Cold boot reads tokens and cached user profile from `SecureStorageService` without awaiting `/api/accounts/me/`, restoring `authenticatedOffline` in $< 10$ms with zero blocking HTTP calls.
        - Enforces configurable `OFFLINE_GRACE_DAYS` (default 14 days; 7 days for gate staff roles). If offline duration exceeds the grace window, flags `isGracePeriodExpired = true` and requires reconnecting.
        - Added `markServerVerified()` to update `lastServerVerifiedAt` in secure storage upon 2xx responses.
        - Lazy profile update in background with 3s timeout.
      - **Drift Tier-1 & Bootstrap Verifications (`AppDatabase`):**
        - Added `hasTier1Data()` checking if any events or venues exist in local SQLite.
        - Added `isBootstrapComplete()` checking if initial snapshot completed.
      - **Zero-Block Startup & Router Gate (`AuthGate` & Screens):**
        - `_DataReadyGate`: If tier-1 data exists, navigates immediately to role home. If Drift is empty offline, shows `SetupRequiredScreen`.
        - `ReconnectRequiredScreen`: Dedicated screen when offline grace window expires, explaining session verification with retry and logout buttons.
        - `SetupRequiredScreen`: First-time setup screen when cold booting offline with an empty database, with retry bootstrap and logout.
        - `_OrganizerOnboardingGate`: Added 1.5s timeout on `fetchOnboardingStatus()`, falling back to `HomeScreen` immediately if offline or if tier-1 data already exists locally.
        - `HomeScreen`: Displays top warning banner with Retry when bootstrap was interrupted (`isBootstrapIncomplete == true`).
      - **Full Bilingual Localization:** Added all keys to `app_en.arb`, `app_ar.arb`, and `app_localizations.dart`.
      - **Test Suite (`test/core/network/offline_auth_test.dart` & `test/features/auth/offline_auth_screens_test.dart`):** 12 comprehensive unit and widget tests covering cold start with stored session, expired tokens offline, network vs auth refresh errors, grace window expiry, staff 7-day grace window, Drift tier-1 checks, ReconnectRequiredScreen, SetupRequiredScreen, and HomeScreen incomplete banner. 100% test pass (230/230 tests green, 0 static analysis errors).

    - **OS-Level Internet Detection & Lightweight Offline Request Handling (Completed):**
      - **Native Platform Channels:**
        - **Android (`ConnectivityChannel.kt`):** Uses Android `ConnectivityManager` with `NetworkCapabilities` (`NET_CAPABILITY_INTERNET`, `NET_CAPABILITY_VALIDATED`, `NET_CAPABILITY_NOT_SUSPENDED`) via native `NetworkCallback`. Network is only flagged online when Android OS itself confirms validation.
        - **iOS (`ConnectivityChannel.swift`):** Uses Apple's `Network` framework `NWPathMonitor` on a dedicated dispatch queue to monitor `.satisfied` network paths and interface types (`.wifi`, `.cellular`, `.wiredEthernet`).
        - **Flutter Native Bridge (`NativeConnectivityPlatform`):** Unified channel wrapper communicating via `com.tenteam.events/connectivity` (EventChannel) and `getInitialConnectivity` (MethodChannel), with graceful fallback to `connectivity_plus` during test execution.
      - **Zero Backend Health-Check Requests:**
        - Completely eliminated `BackendHealthChecker`, `/api/health/ready/` client queries, retry backoff timers, and polling loops.
        - The backend is contacted strictly when real user business requests or synchronization jobs require it.
      - **Centralized Connectivity Monitor & Minimal State:**
        - `ConnectivityMonitor`: Single source of truth. Deduplicates events to prevent redundant listener notifications or widget rebuilds.
        - `ConnectivityState`: Clean state model (`checking`, `online`, `offline`, `reconnecting`), `NetworkType` (`wifi`, `mobile`, `ethernet`, `none`, `other`), `isValidated`, `lastOnlineAt`, `lastChangedAt`.
      - **Action-Time Connectivity Gate & AppToast Integration:**
        - `ConnectivityGate.ensureActionAllowed`: Online-only actions are blocked when offline using non-blocking `AppToast.noInternet`, preserving user inputs and form data without modal dialogs or bottom sheets. Offline-capable actions write immediately to Drift with optimistic updates and `AppToast.offlineSaved`.
        - `OnlineOnlyButton`: Shows cloud-off badge when offline; tapping triggers `AppToast.noInternet` rather than disabling the button.
      - **Subscription Deduplication:**
        - Removed duplicate `Connectivity()` subscription from `CheckInSyncService`, routing synchronization triggers through the central `ConnectivityMonitor`.
      - **Status Bar & Global Banner:**
        - Retains solid background, status bar coloring (`SystemUiOverlayStyle`), dedicated layout height, and non-overlapping structure.
        - Refined messages: Offline (`"أنت غير متصل بالإنترنت. تم حفظ التغييرات محلياً."` / `"You're offline. Your changes are saved locally."`), Reconnecting (`"جارٍ إعادة الاتصال بالشبكة..."` / `"Reconnecting to network..."`), Online (`"تمت استعادة الاتصال بالإنترنت"` / `"You're back online."`).
        - **Silent Background Synchronization:** Decoupled `GlobalConnectivityBanner` from `SyncService`. Background sync operates 100% silently in the background with zero intrusive UI banners, preventing disruptive "جاري المزامنة" banners on app startup or during data synchronization.
      - **Test Pass Rate:** 100% test pass rate across 234 automated tests with 0 analyzer errors or warnings.

    - **User Action Bounded Timeouts & Server Reachability Handling (Completed):**
      - **Bounded Timeout Policy (`ApiConstants` & `DioClient`):**
        - Added `defaultConnectTimeout = Duration(seconds: 8)` (detects dropped SYN packets / dead servers in 8s instead of 30s).
        - Added `defaultReceiveTimeout = Duration(seconds: 10)`, `defaultSendTimeout = Duration(seconds: 10)`, `interactiveActionTimeout = Duration(seconds: 10)`, and `backgroundSyncTimeout = Duration(seconds: 45)`.
        - Configured `DioClient` `BaseOptions` with the bounded connect, receive, and send timeouts.
      - **Unified Bilingual Error Messages (`ApiErrorParser`):**
        - Intercepts `TimeoutException`, `DioExceptionType.connectionTimeout`, `sendTimeout`, `receiveTimeout`, and `connectionError` and maps them to:
          - Arabic: `"لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً."`
          - English: `"Unable to reach the server. Please try again later."`
        - Business errors (HTTP 400, 401, 403, 404, 409) remain distinctly parsed and are never masked as reachability errors.
      - **Action-Time Wrapper (`ConnectivityGate.runAction<T>`):**
        - Centralized helper executing interactive user requests under `interactiveActionTimeout`.
        - Evaluates `action.policy` before initiating network traffic; aborts `onlineOnly` requests offline with `AppToast.noInternet`.
        - Catches `TimeoutException` and `DioException` connection errors and triggers non-blocking `AppToast.requestTimeout` / `AppToast.serverUnreachable`.
        - Screen state, input form values, and caller controllers are 100% preserved so the user can easily retry without re-typing.
      - **AppToast & Localization Updates:**
        - Updated `AppToast.serverUnreachable` and `AppToast.requestTimeout` fallbacks.
        - Synchronized `app_ar.arb`, `app_en.arb`, `app_localizations_ar.dart`, and `app_localizations_en.dart`.
      - **Automated Verification:** 240/240 tests pass (`+240: All tests passed!`) with 0 static analysis errors or warnings.

    - **Action-Time Connectivity Gate & Online-Only Action Policy (Phase C Completed):**
      - **Policy Registry (`lib/src/core/network/connectivity/action_policy.dart`):**
        - `offlineCapable`: local write + Drift outbox, optimistic UI update (e.g. `completeTask`, `reopenTask`, `editTask`, `changeRsvp`, `assignTable`, `editCompanions`, `editGuest`, `groupMembership`, `editEvent`, `checkInScan`). Zero network checks, zero UI delays.
        - `onlineOnly`: strictly requires server reachability (e.g. `createEvent`, `createVenue`, `createStaff`, `createTask`, `createGuest`, `deleteItem`, `sendInvitations`, `copyFromEvent`, `exportData`, `changePassword`, `logoutAll`, `deleteAccount`, `resetPassword`, `manualSync`).
        - `promptOffline`: prompts user decision (`bulkImport`).
      - **ConnectivityGate (`lib/src/core/network/connectivity/connectivity_gate.dart`):** Centralized helper `ConnectivityGate.ensureActionAllowed(context, action: action)`.
        - If offline, displays `_OfflineActionNoticeSheet` with reason-aware explanation and a single-flight reachability verifier button ("Check Connection"). Zero polling loops.
        - Captive portal detection provides "Open Sign-In Page" shortcut button.
      - **OnlineOnlyButton Widget:** Reusable button wrapper that renders a subtle cloud-off badge when offline while preserving tap interactions to trigger `ConnectivityGate` rather than leaving dead disabled buttons.
      - **Gating Call Sites:** Event creation (`create_event_dialog.dart`), venue creation (`venue_form_screen.dart`), staff creation (`staff_form_screen.dart`), venue bulk delete (`venues_hub_screen.dart`), staff bulk delete (`staff_list_screen.dart`), guest bulk delete (`guests_view.dart`).
      - **Test Coverage:** Comprehensive unit and widget tests in `test/core/network/connectivity_gate_test.dart` (12/12 tests green).

    - **Banner, Sync Sheet & Data Freshness Subtitles (Phase D Completed):**
      - **GlobalConnectivityBanner Status Bar & Solid Layout Architecture:**
        - **Status Bar Painting:** Seamlessly paints the mobile status bar with a 100% solid, fully opaque background color matching the connection state (Amber for offline/captive portal, Deep Orange for backend unreachable, Royal Blue for reconnecting/syncing, Emerald Green for recovered online). Updates `SystemUiOverlayStyle` with `statusBarColor: solidBg` and `statusBarIconBrightness: Brightness.light` for crisp white system icons.
        - **Non-Overlapping Layout:** Replaced floating overlay Stack with a root layout wrapper in `app.dart`. Takes dedicated vertical layout height (`topPadding + 38.0px`) directly above the application screens, pushing the AppBar and screen body downward so zero text, buttons, or titles are ever covered or overlapped.
        - **Safe Top Padding Removal:** Applies `MediaQuery.removePadding(removeTop: isVisible)` to the screen child when the banner is active, preventing duplicate status bar spacing on nested `Scaffold` and `AppBar` widgets.
        - **Natural Arabic RTL Copywriting:** Refined Arabic localized messages (`أنت غير متصل بالإنترنت • البيانات محفوظة محلياً`, `جارٍ إعادة الاتصال بالخادم...`, `الخادم غير متاح حالياً • التطبيق يعمل دون اتصال`, `تمت استعادة الاتصال بالإنترنت`) with proper RTL alignment and crisp typography.
        - Announces transitions via `SemanticsService.announce` for screen-reader accessibility. Auto-dismisses the recovered online banner after 3 seconds.
      - **Sync & Offline Status Sheet (`SyncOfflineStatusSheet`):** Integrated in `SettingsScreen` under "Sync & Offline Storage". Displays connectivity state, last server sync relative time, pending outbox mutations count, cached SQLite records count, and a manual "Sync Now" button triggering `SyncService.syncDelta()`.
      - **SyncFreshnessSubtitle:** Lightweight, stream-driven subtitle (`watchSyncMetadata()`) rendering relative time since last sync ("Updated 5m ago" / "محدّث منذ 5 د") in AppBars across `DashboardView`, `GuestsView`, `StaffListScreen`, and `VenuesHubScreen`.

    - **Read Architecture Audit & Local Drift Persistence (Phase E Completed):**
      - Created CLI tool `mobile/events/tool/offline_read_audit.dart` scanning presentation and provider files for direct remote HTTP reads.
      - Enhanced `AppDatabase` with convenience read queries (`getEvent()`, `getEvents()`, `getVenue()`, `getVenues()`, `getPendingOutboxCount()`, `watchPendingOutboxCount()`, `getTotalCachedCount()`).
      - Migrated `event_details_screen.dart` to load from local Drift SQLite (`db.getEvent()`) in $< 1$ms offline with silent background remote refresh.
      - Migrated `event_form_screen.dart` to immediately read cached venues from `DashboardProvider.venues`.
      - Protected in-memory state in `staff_provider.dart` and `staff_details_screen.dart` when offline.
      - Full test pass rate across all 251 tests in the application (251/251 tests green, 0 static analysis errors).

    - **Guest Creation Fix & Global Error Sanitization (Completed):**
      - **Root Cause & Fix for "0 Guests Created":**
        - In `AddGuestsSheet` (`add_guests_sheet.dart`), redesigned the Quick Add tab to provide a dedicated primary CTA `AppButton` ("Save Guest" / "Save All (N)" / "حفظ الضيف" / "حفظ الكل (N)") alongside secondary `OutlinedButton` ("Add Another" / "إضافة آخر").
        - Quick Add automatically includes the current draft text fields (Name & Phone) directly in the save submission without forcing the user to tap "Add Another" first.
        - Hardened submission with `ConnectivityGate.ensureActionAllowed(context, action: AppAction.createGuest)`.
        - Prevented false "0 guests saved" success toasts: if the backend reports `created_count == 0` due to duplicate phone or validation error, the sheet remains open and surfaces a clear localized warning/error toast (`guestPhoneAlreadyExists` / "رقم الهاتف مسجل بالفعل لضيف آخر").
      - **Backend Soft-Deleted Reactivation (`backend/app/guests/views.py`):**
        - Updated `BulkCreateGuestsView.post` to check for existing soft-deleted contacts (`not existing_guest.is_active`): automatically reactivates them (`is_active = True`, updates name, notes, and companions, bumps sync version, and includes in `created_guests`).
      - **Universal Error Message Sanitization (`ApiErrorParser`):**
        - Sanitized error handling across `DirectoryGuestsProvider`, `GuestsView`, `GuestSelectionBottomBar`, `TablesManagerSheet`, `SelectGuestsSheet`, and `GuestDetailsSheet`.
        - Replaced raw `e.toString()` dumps and technical English errors (`Failed to ...: $e`, `DioException [...]`) with `ApiErrorParser.parse(e, locale: ...)`.
        - Added direct `Map` parsing support to `ApiErrorParser` so backend validation errors (e.g. `{'error': '...'}` or DRF field dicts) are cleanly converted into human-friendly strings.
        - Extended `ApiErrorParser` with localized Arabic ("لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.") and English timeout/unreachable messages.
      - **Bilingual Localization Resources (`lib/l10n/`):**
        - Added keys `saveGuestBtn`, `saveAllGuestsBtn`, `guestPhoneAlreadyExists`, `guestNameRequired`, `guestPhoneRequired`, `guestsAddedWithDuplicates`, `noGuestsToAdd`, `guestNameHint`, and `queuedGuestsCount` to `app_ar.arb`, `app_en.arb`, `app_localizations.dart`, and both generated files.
      - **Test Coverage:**
        - Created unit test suite in `test/features/guests/guests_save_and_error_handling_test.dart` verifying error sanitization and duplicate phone handling (243/243 Flutter tests pass; 0 static analysis errors).

- **Mobile MVP 1 & Permissions Strategy (Source of Truth):**
  - **Full Feature Development in MVP 1:** Build and wire all platform capabilities, UI flows, and management features first across the mobile application.
  - **Permission Gating via RoleGate:** Use `RoleGate` and user permission catalogs (`hasPermission`, `role == 'staff'`) to cleanly hide, restrict, or show actions and UI components for gate/shift staff without fragmenting the codebase or creating divergent UI paths.

---

- **Cross-Tenant Data Isolation & Client-Side Session Purge Architecture (Completed):**
  - **Root Cause Analysis:**
    - The PostgreSQL backend (`django-tenants`) strictly enforces schema-per-tenant isolation.
    - When an Organizer logged out via `ProfileScreen`, `authProvider.logout()` was executed, which cleared `FlutterSecureStorage` but **never purged Drift SQLite (`_db.wipeAllData()`)** or in-memory provider lists (`StaffProvider._staffList`).
    - When a new Organizer of another tenant registered or logged in on the same device, Drift SQLite retained all tables of the prior tenant (`venues`, `events`, `tables`, `directory_guests`, `guest_groups`, `event_guests`, `tasks`, `staff_shifts`, `sync_metadata`).
    - `_OrganizerOnboardingGate` observed `db.hasTier1Data() == true` due to cached venues/events and erroneously bypassed onboarding for the new tenant.
    - `SyncService.bootstrap()` inspected `meta.cursor > 0`, falsely assumed initial snapshot completed, skipped re-bootstrapping, and UI providers streamed Tenant A's cached data.
  - **Mobile Client-Side Remediation:**
    - **Drift Tenant Stamping & Active Isolation (`AppDatabase`):** Added `setActiveTenantSlug(String tenantSlug)` and `getActiveTenantSlug()` leveraging `syncMetadataTable` (with `key: 'active_tenant_slug'`) without breaking code-generated Dart classes or schema versions.
    - **SyncService Tenant-Mismatch Guard (`SyncService`):** Enhanced `bootstrap({bool force = false, String? tenantSlug})` to verify `active_tenant_slug` against current tenant slug. Automatically purges the database (`_db.wipeAllData()`) upon cross-tenant mismatch before fetching the fresh snapshot.
    - **AuthProvider Central Logout Hooks (`AuthProvider`):** Added `registerLogoutHook` and async cleanup to `logout()`. Registered central hook in `app.dart` ensuring that ANY logout (explicit or token expiration 401) immediately purges SQLite via `_syncService.wipeAllAndReset()`, clears `_staffProvider.clear()`, and resets `_dashboardProvider.clear()`.
    - **ProfileScreen Logout Hardening (`ProfileScreen`):** Directly awaits `syncService.wipeAllAndReset()`, `staffProvider.clear()`, and `dashboardProvider.clear()` before executing logout.
    - **Gate Tenant Integrity Checks (`AuthGate`):** In `_DataReadyGateState` and `_OrganizerOnboardingGateState`, validated that cached data belongs strictly to the authenticated `tenantSlug`. If mismatched, automatically triggers `syncService.wipeAllAndReset()`.
    - **Login & Signup Tenant Mismatch Cleansing (`LoginProvider` & `SignupProvider`):** Clears previous secure storage tokens upon detecting tenant switch.
    - **In-Memory Provider Cleansing:** Added `clear()` methods to `StaffProvider` and `DashboardProvider`.
  - **Backend Defense-in-Depth:**
    - **Tenant Slug Propagation in Sync API (`BootstrapSyncView` & `ChangesSyncView`):** Added `'tenant_slug': str(request.tenant.slug)` in root JSON response for both `/api/sync/bootstrap/` and `/api/sync/changes/`.
    - **Scoped UserDirectory Routing (`UnifiedLoginSerializer`):** Scoped user lookups to `request.tenant` when `X-Tenant-ID` is present.
  - **Verification & Test Coverage:**
    - Created `mobile/events/test/core/sync/tenant_isolation_test.dart` verifying complete database wipe on logout, automatic tenant-mismatch purging in `SyncService.bootstrap`, in-memory clearing of `StaffProvider` and `DashboardProvider`, and `AuthProvider` central logout hooks.
    - Updated `backend/app/sync/tests.py` testing `tenant_slug` presence in sync responses.

  - **Events & Accounts Test Suite Multi-Tenant Schema & Isolation Hardening (Completed):**
    - **Root Cause Analysis:**
      - Test classes (`VenueAPITestCase`, `VenueLocationAndOnboardingTestCase`, `VenueMapOverlayAndGeoSearchTestCase`, `VenueEventStateAPITestCase`, `EventsMVPTestCase`, `DashboardAndVenueHubTestCase`, and `StaffManagementTestCase`) were either inheriting from standard `django.test.TestCase` or missing schema auto-creation (`tenant.auto_create_schema = True`). In `django-tenants`, `events` is registered in `TENANT_APPS`, meaning `events_venue`, `events_event`, and `events_table` tables exist strictly within tenant schemas and not in `public`. This caused `django.db.utils.ProgrammingError: relation "events_venue" does not exist`.
      - Missing `import events.geo` before mock patching caused `AttributeError: module 'events' has no attribute 'geo'`.
      - Passing `auto_create_schema=False` as a keyword argument to `Client.objects.create(...)` triggered `TypeError: Client() got unexpected keyword arguments: 'auto_create_schema'`.
      - Strict assertion mismatches existed for mutation envelopes (`200 OK` vs legacy `204 NO_CONTENT`), conflict deletions (`409 CONFLICT` vs `400`), mandatory venue map coordinates in `diff_city_data`, `ends_at` chronology after event date modification, and multi-tenant schema search-path query counts (`assertNumQueries`).
    - **Resolution Applied:**
      - `backend/app/events/geo.py`:
        - Replaced third-party `requests` library with Python's built-in `urllib.request` and `urllib.parse`, eliminating runtime `ModuleNotFoundError: No module named 'requests'` and allowing zero-dependency execution without requiring Docker image rebuilds.
        - Extracted upstream HTTP dispatch into `GeoSearchProvider._fetch_upstream()`.
      - `backend/app/events/tests.py`:
        - Updated `VenueMapOverlayAndGeoSearchTestCase` to mock `GeoSearchProvider._fetch_upstream` directly, removing `events.geo.requests.get` dependencies.
        - Refactored `DashboardAndVenueHubTestCase` to inherit from `TenantTestCase` with `setup_tenant(cls, tenant)` (`tenant.auto_create_schema = True`) and `super().setUp()`.
        - In `VenueAPITestCase.test_organizer_can_delete_unlinked_venue` and `EventsMVPTestCase.test_delete_succeeds_when_zero_guests`, updated assertions to accept `status.HTTP_200_OK` alongside `204` reflecting `MutationEnvelopeMixin.destroy()`.
        - In `VenueAPITestCase.test_cannot_delete_venue_used_by_event`, updated assertion to expect `status.HTTP_409_CONFLICT`.
        - In `VenueAPITestCase.test_unique_name_city_constraint`, added valid coordinates (`latitude` and `longitude`) to `diff_city_data` satisfying `VenueSerializer.validate()` mandatory location requirements.
        - In `EventsMVPTestCase.test_event_details_changed_after_invite_flag`, patched both `date` and `ends_at` together to maintain `ends_at > date`.
        - In `test_guest_summary_single_query_count` and `test_flat_query_count_as_venues_grow_no_n_plus_one`, calibrated `assertNumQueries` to reflect tenant schema search-path setting and task summary queries under `TenantTestCase`.
      - `backend/app/accounts/tests.py`:
        - In `CurrentUserProfileViewTest.setUp`, instantiated `Client` objects, explicitly set `client.auto_create_schema = False`, and called `client.save()`, eliminating `TypeError`.
      - `backend/app/accounts/tests_staff.py`:
        - In `StaffManagementTestCase`, added `@classmethod def setup_tenant(cls, tenant): tenant.auto_create_schema = True`, ensuring all tenant app schemas and tables are provisioned.

  - **Local-First Guest and Staff Selection & Event Assignment (Completed):**
    - **Drift Local Database One-Time Queries (`AppDatabase`):**
      - Added instant, one-time read queries: `getDirectoryGuests()`, `getGuestGroups()`, and `getGuestGroupMemberships()` in `lib/src/core/database/app_database.dart`.
    - **Directory Guests Local-First Architecture (`DirectoryGuestsProvider`):**
      - Removed blocking `_directoryMode != 'full'` guard, guaranteeing local SQLite records are always loaded into memory regardless of sync metadata status.
      - Maintained `_allGuests` alongside `_guests` and exposed public `List<DirectoryGuestModel> get allGuests` representing the complete, unfiltered directory list.
      - Made `primeFromLocal()` public to immediately load SQLite directory guests, groups, and memberships on startup with zero blank frames before stream emission.
      - Added `loadDirectory({bool silent = false})` with non-destructive state retention and decoupled `loadInitialData()` from blocking screen navigation.
      - Updated `refresh()` to re-query SQLite via `primeFromLocal()` immediately upon guest addition, and updated `createGuest()` to populate `_allGuests`.
      - Added `clear()` method to purge directory state on logout, wired into central logout hooks in `app.dart`.
    - **Staff Local-First Architecture (`StaffProvider` & `StaffRepository`):**
      - Added `_primeFromLocal()` to instantly populate `_staffList` from `_database.getStaffList()` at startup.
      - Hardened `loadStaff()` to read from SQLite without blocking when local staff records exist.
      - Qualified active staff in `StaffPickerSheet` as `s.isActive && !s.isDisabled`, ensuring newly created invited staff are immediately assignable.
      - Upgraded `StaffRepository.assignStaffToEvent` with direct optimistic Drift updates to `StaffTable.assignedEventIds` for all affected staff members.
    - **Select Guests & Staff Picker Sheets (`SelectGuestsSheet` & `StaffPickerSheet`):**
      - Upgraded `SelectGuestsSheet` to consume `dirProv.allGuests` with local Arabic normalization search, eliminating search filter leakage from `GuestsView`.
      - Added direct Drift SQLite reading (`_loadLocalGuestsDirectly()`) on `SelectGuestsSheet` initialization, ensuring directory guests render instantly from SQLite in $< 1$ms even if provider memory is empty or initializing.
      - Eagerly primed `DirectoryGuestsProvider.loadDirectory(silent: true)` in `EventDetailsScreen` and `SelectGuestsSheet`.
      - Removed blocking `loadInitialData()` and `loadStaff()` network requests from sheet `initState`, achieving 100% offline, zero-network-request opening.
    - **Backend Mutation Envelope Hardening (`backend/app/events` & `backend/app/accounts`):**
      - Updated `EventViewSet.assign_staff` (`POST /api/events/events/{id}/assign-staff/`) to return a complete mutation envelope (`changes: {'events': [...], 'staff': [...]}`) with affected staff.
      - Updated `accounts/staff_service.py` (`assign_staff_to_event`) to track both newly assigned and unassigned staff in changelog and return all affected instances.
    - **Verification & Automated Tests:**
      - Added unit tests in `mobile/events/test/features/guests/directory_guests_test.dart` for `allGuests` and `clear()`.
      - Added unit tests in `mobile/events/test/features/staff/staff_test.dart` for `assignedEventIds` and picker active staff qualification.
      - Added widget tests in `mobile/events/test/features/events/select_guests_sheet_test.dart` and `mobile/events/test/features/staff/staff_picker_test.dart` verifying instant local rendering, direct SQLite fallback, and zero network requests.

### Super Admin Web Application MVP & Platform Operations Center (Completed)
- **Super Admin Web Application (`/web/admin`):**
  - Standalone Next.js 14 App Router project located exclusively in `/web/admin/` (completely isolated from the future organizer website).
  - Routes:
    - `/` (Platform Overview & Operations Dashboard): 12 KPI cards, date range filtering (`today`, `7d`, `30d`, `90d`, `all`), real infrastructure telemetry status bar, recent organizers feed, and recent platform audit log feed.
    - `/login` (Admin Login): Theme-aware charcoal Facebook dark palette with persistent client-side initialization script, zero white flash on boot, and credentials authentication.
    - `/organizers` (Organizers & Tenants Management): Search, multi-state filters (`all`, `active`, `suspended`, `ready`, `pending`, `failed`), tabbed detail inspector (Overview, Subscription, Database Schema), soft account suspension/reactivation (`PATCH /public/tenants/<slug>/`), and **Cascade Deletion Modal** (`DELETE /public/tenants/<slug>/`) dropping PostgreSQL schema CASCADE with typed confirmation.
    - `/events` (Platform Events Overview): Global view of client events across all tenant schemas and venues, status filter (`upcoming`, `live`, `finished`, `cancelled`), and event inspection modal.
    - `/venues` (Venues & Halls Overview): Global directory of venues, capacities, and GPS map pin status.
    - `/users` (Platform Users Directory): Global directory of user accounts across public and tenant schemas with role filtering (`admin`, `owner`, `staff`).
    - `/subscriptions` (Tenant Subscriptions & Plans): Subscription plan catalog (`weekly`, `monthly`, `yearly`), validity extension modal (`+7d`, `+30d`, `+90d`, `+365d`), plan change dropdown, and active/suspended toggle.
    - `/subscriptions/payments` (Bank Transfer Payment Requests): Review organizer bank wire transfer receipts, view uploaded proof links, approve & auto-activate subscriptions, or reject with required administrative notes.
    - `/communication/whatsapp` (WhatsApp Delivery Telemetry): Platform-wide message dispatches (Queued, Sent, Delivered, Failed), success rate gauge, provider health indicator, and multi-colored conversion funnel.
    - `/operations/rabbitmq` (RabbitMQ Broker Telemetry): Real-time AMQP queue depths (`celery`), ready/unacked counts, active consumers, node information, and publish/deliver throughput rates via RabbitMQ Management API.
    - `/operations/celery` (Celery Worker Fleet): Real-time Celery worker processes, prefork concurrency slots, in-flight task execution inspector, and registered task catalog via `celery_app.control.inspect()`.
    - `/security/audit-logs` (Security & Platform Audit Trail): Immutable audit logs recording Super Admin operations, schema deletions, payment approvals, and action payload JSON inspection.
    - `/security/settings` (Platform Operational Controls): Platform maintenance mode lockdown toggle (returns 503 for non-admins), self-registration toggle, default free trial duration, and platform broadcast announcement banner.
    - `/system-status` (Real-time System Telemetry): PostgreSQL query latency, total Postgres schemas count, Celery worker ping, and provisioning health breakdown.
  - Dark/Light Theme: Facebook dark mode design tokens (`#18191A`, `#242526`, `#3A3B3C`, `#3E4042`, `#E4E6EB`, `#B0B3B8`, `#7C3AED`).
  - Zero CORS: `next.config.mjs` API proxy rewrites `/api/*` to `http://127.0.0.1:8000/api/*`.
- **Backend Tenant & Platform Operations Center (`backend/app/tenants`):**
  - **Models (`tenants/models.py`):** Added `SubscriptionPlan`, `PaymentVerification`, `PlatformAuditLog`, and `PlatformSettings` in the public schema (`SHARED_APPS`). Added `plan` ForeignKey to `Client`.
  - **Endpoints (`tenants/admin_views.py` & `admin_urls.py` mounted at `/api/public/admin/`):**
    - `GET /api/public/admin/dashboard/overview/`
    - `GET /api/public/admin/monitoring/rabbitmq/`
    - `GET /api/public/admin/monitoring/celery/`
    - `GET /api/public/admin/events/`
    - `GET /api/public/admin/venues/`
    - `GET /api/public/admin/users/`
    - `GET, PATCH /api/public/admin/subscriptions/`
    - `GET, PATCH /api/public/admin/payments/`
    - `GET /api/public/admin/communication/whatsapp/`
    - `GET /api/public/admin/audit-logs/`
    - `GET, PATCH /api/public/admin/settings/`
  - Added `TenantDetailManageView` (`GET`, `PATCH`, `DELETE /api/public/tenants/<uuid:slug>/`) with soft suspension toggle and cascade schema deletion via `client.delete(force_drop=True)`.
  - Added `SystemMonitoringView` (`GET /api/public/tenants/monitoring/`) providing real-time telemetry, database latency in ms, total Postgres schemas count, Celery/RabbitMQ status, and tenant lifecycle breakdown.

### Post-Signup Organizer Onboarding Flow & Infinite Bootstrap Loop Fix (Completed)
- **Infinite Bootstrap Loop Resolution:**
  - Resolved the rapid loop of `GET /api/sync/bootstrap/` calls occurring after signup / login.
  - Updated `AuthProvider.markServerVerified()` in `lib/src/core/providers/auth_provider.dart` to only call `notifyListeners()` when transitioning from `AuthStatus.authenticatedOffline` to `AuthStatus.authenticated`, eliminating redundant GoRouter refresh rebuild cascades on every 2xx response.
- **Starting Cursor 0 Handling:**
  - Updated `isBootstrapComplete()` in `lib/src/core/database/app_database.dart` and `sync_service.dart` to recognize `cursor: 0` as a valid starting cursor for new tenant schemas (`meta.cursor >= BigInt.zero && meta.lastBootstrapAt != null`).
  - Updated `syncDelta()` in `lib/src/core/sync/sync_service.dart` to verify `meta.lastBootstrapAt != null` rather than requiring `cursor > 0`, allowing empty new workspaces to query delta changes cleanly without forcing full snapshots.
- **DataReadyGate & Organizer Onboarding Flow Unblocked:**
  - Refactored `_DataReadyGate` in `lib/src/features/auth/presentation/auth_gate.dart` to track data readiness: once initial bootstrap completes successfully, users proceed to `_OrganizerOnboardingGate`.
  - Reserved `SetupRequiredScreen` exclusively for cases where the device is offline and has no locally cached data.
  - Increased `fetchOnboardingStatus()` network timeout in `_OrganizerOnboardingGate` to 5 seconds.
  - Brand-new organizers completing OTP verification in `SignupWizardScreen` now navigate directly to `OrganizerOnboardingWizardScreen` (Venue with map location -> Event -> Guests -> Staff -> Done) and then land on the Home Dashboard.
- **Test Coverage:**
  - Added test suite for starting cursor 0 in `test/core/sync/sync_service_test.dart` (5/5 tests passing).
  - Added unit test suite in `test/features/auth/data_ready_gate_test.dart` (2/2 tests passing). Zero static analysis errors across the workspace.

### Sync Engine Optimization & Duplicate Request Elimination (Completed)
- **App-Wide Single-Flight Mutex & Request Coalescing (`SyncService`):**
  - Upgraded `SyncService.syncDelta()` with an in-flight future lock (`Completer<void> _activeSyncFlight`).
  - Concurrent callers invoking `syncDelta()` while a flight is active join and await the same in-flight execution, guaranteeing identical queries with the same cursor are never sent simultaneously.
  - Implemented a 300ms coalescing window (`_lastSyncCompletedAt`, `_coalesceWindow = 300ms`) that collapses rapid successive calls across view lifecycle changes or multiple provider mounts into one execution.
  - Added support for `force: true` (for explicit user pull-to-refresh or forced syncs) to bypass the coalescing window.
  - Implemented pending follow-up scheduling (`_pendingFollowUpSync`): if a forced sync is requested mid-flight, a sequential follow-up executes cleanly after the active flight finishes.
  - Added structured sync logging: `[SYNC_TRIGGERED]`, `[SYNC_COALESCED]`, `[SYNC_FOLLOW_UP]`, `[SYNC_STARTED]`, `[SYNC_COMPLETED]`, `[SYNC_SKIPPED]`, and `[SYNC_ERROR]` with execution timings, cursors, and sources.
- **Bulk Guest Creation & UI Callback Deduplication:**
  - Resolved duplicate ~230ms `GET /api/sync/changes/?since=7` requests after `POST /api/guests/bulk-create/`.
  - In `AddGuestsSheet._submitGuests()` (`add_guests_sheet.dart`), removed redundant double invocation (`dirProv.refresh()` followed by `widget.onGuestsAdded?.call()`). Standardized on single callback delegation (`widget.onGuestsAdded?.call() ?? dirProv.refresh()`).
  - Fixed phone search bug in `SelectGuestsSheet` (`cleanPhone.contains(cleanQuery)` when `cleanQuery` was empty string matching all guests).
  - Verified bulk operations guarantee: 1, 10, 50, 100, 500 guests -> 1 bulk create API call -> Drift atomic transaction -> exactly 1 sync cycle.
- **Automated Concurrency & Sync Test Suite:**
  - Added concurrency coalescing test (5 simultaneous `syncDelta()` calls produce exactly 1 HTTP request).
  - Added coalescing window test (rapid calls within 300ms are collapsed; forced calls bypass).
  - Added bulk guest creation envelope + delta sync test.
  - 8/8 tests in `test/core/sync/sync_service_test.dart` passing. Zero test regressions across `data_ready_gate_test`, `directory_guests_test`, `dashboard_test`, and `staff_test`.

### Universal Keyboard-Aware Form Sheet Architecture & FAB System Insets Positioning (Completed)
- **Universal Keyboard-Aware Sheet Architecture (`AppKeyboardAwareSheet` & `AddGuestsSheet`):**
  - **Reusable Three-Tier Container (`AppKeyboardAwareSheet` in `lib/src/core/widgets/app_keyboard_aware_sheet.dart`):** Created a standard keyboard-resilient modal bottom sheet container implementing:
    1. Fixed Header (drag handle pill `38x4px`, title, optional subtitle, circular close button, optional fixed tabs).
    2. Flexible Scrollable Viewport (`Expanded`/`Flexible` containing `SingleChildScrollView` or `ListView`) ensuring form fields scroll freely without RenderFlex overflows or layout clipping.
    3. Fixed Sticky Action Footer (`actions` / `actionBuilder`) anchored above the keyboard using `AnimatedPadding` driven by `MediaQuery.viewInsetsOf(context).bottom` with `200ms` `Curves.easeOutCubic` animation, with safe area inset compensation (`SafeArea(top: false, bottom: keyboardInset == 0)`).
    - Exposed static helper `AppKeyboardAwareSheet.show(...)` with `isScrollControlled: true` and `useSafeArea: true`.
  - **`AddGuestsSheet` Refactoring (`lib/src/features/guests/presentation/widgets/add_guests_sheet.dart`):**
    - Modal sheet now wraps root content in `AnimatedPadding` consuming bottom keyboard insets with 0.90 max viewport height.
    - Decoupled the Quick Add tab into an `Expanded(child: ListView(...))` for text input fields (`AppTextField`, `AppPhoneField`, companions stepper) and a fixed sticky footer for `AppButton` ("Save Guest" / "Save All") and `OutlinedButton` ("Add Another"), keeping primary actions permanently accessible above the virtual keyboard.
    - Decoupled the Paste List preview into scrollable rows and a fixed sticky footer for "Save Selected Guests".
    - Added horizontal padding to `TabBar` to eliminate subpixel RenderFlex overflow.
  - **App-Wide Form and Picker Sheets Hardened:**
    - `SelectGuestsSheet` (`select_guests_sheet.dart`): Added `AnimatedPadding` and adjusted sticky action bar bottom padding for keyboard visibility.
    - `GroupMembersSelectorSheet` (`group_members_selector_sheet.dart`): Added keyboard-aware `AnimatedPadding` and adjusted sticky save button padding.
    - `StaffPickerSheet` (`staff_picker_sheet.dart`): Added keyboard-aware `AnimatedPadding` and safe-area adjustments for confirm button.
    - `CountryPickerBottomSheet` (`country_picker_bottom_sheet.dart`): Added keyboard-aware `AnimatedPadding` for country search.

- **Centralized Floating Navigation Insets & FAB Positioning (`AppNavigationConstants` & `AlwaysRightFloatFabLocation`):**
  - **Centralized Layout Constants (`AppNavigationConstants` in `lib/src/core/constants/app_navigation_constants.dart`):**
    - Added `fabSpacing = 12.0` and getter `totalNavBarHeight = barHeight + bottomMargin = 76.0`.
    - Added dynamic `getFloatingBottomOffset(context, {bool hasBottomNav = true, double additionalOffset = 0.0})` calculating `bottomInset + totalNavBarHeight + fabSpacing` (when nav bar present) or `bottomInset + 16.0` (when nav bar absent).
  - **Dynamic FAB Location (`AlwaysRightFloatFabLocation` in `lib/src/core/widgets/always_right_fab_location.dart`):**
    - Refactored to dynamically evaluate `scaffoldGeometry.minViewPadding.bottom` and consume `AppNavigationConstants.totalNavBarHeight` + `AppNavigationConstants.fabSpacing`, replacing legacy hardcoded 88px offset.
    - Added `respectBottomNav: false` support with standard 16.0px bottom clearance for secondary screens without a bottom navigation bar.
    - Preserves physical right alignment across both RTL (Arabic) and LTR (English) layouts.
  - **Secondary Scaffolds & Views Alignment:**
    - `MoreTabScaffold` (`more_tab_scaffold.dart`): Configured `AlwaysRightFloatFabLocation(respectBottomNav: false)` to eliminate the 88px gap on secondary screens without a bottom navigation bar.
    - `VenuesHubScreen` (`venues_hub_screen.dart`): Replaced hardcoded `bottom: 100` and `bottom: 165` with `AppNavigationConstants.getFloatingBottomOffset(...)`.
    - `StaffListScreen` (`staff_list_screen.dart`): Replaced manual calculation with `AppNavigationConstants.getFloatingBottomOffset(context, hasBottomNav: false)`.
    - `GuestsView` (`guests_view.dart`): Replaced hardcoded `bottom: 86` on the multi-select bottom bar with `AppNavigationConstants.getFloatingBottomOffset(context, hasBottomNav: true)`. Wrapped FAB in `AnimatedScale` to hide when keyboard appears.
    - `EventsView` (`events_view.dart`): Wrapped FAB in `AnimatedScale` to hide when keyboard appears.

- **Automated Test Coverage & Verification:**
  - Added unit and widget test suites:
    - `test/src/core/widgets/always_right_fab_location_test.dart` (3 tests verifying RTL/LTR physical right alignment, bottom navbar clearance, and standalone screen offset).
    - `test/src/core/widgets/app_keyboard_aware_sheet_test.dart` (1 test verifying header, scrollable content, and fixed action footer positioning above keyboard insets).
    - `test/src/features/guests/add_guests_sheet_keyboard_test.dart` (2 tests verifying action buttons remain visible above virtual keyboard in Quick Add and Paste List tabs).
  - Hardened `test/core/network/connectivity_monitor_test.dart` with mock secure storage and HTTP adapter.
  - **100% Test Pass Rate:** 265/265 automated Flutter tests passing (`All tests passed!`).
  - **Static Analysis:** `flutter analyze mobile/events` -> 0 issues found!

- **Guest Companions Batch Update & Local-First Drift Persistence (Completed):**
  - **Problem Solved:** Prevented server hammering when adjusting guest companions in `GuestDetailsSheet`. Previously, every tap on `+` or `-` fired an immediate HTTP PATCH request, overwhelming Django and PostgreSQL. Furthermore, `GuestRepository.updateGuest` previously failed to call `_applyEnvelope`, leaving Drift SQLite `eventGuestsTable` out of sync with the backend.
  - **Local UI Draft State & Dedicated Save CTA (`guest_details_sheet.dart`):**
    - Added `_draftCompanions` state variable and `_adjustDraftCompanions(delta)` modifying counts locally via `setState` with 0 network calls.
    - Added dynamic party calculation `1 + _draftCompanions` and `+_draftCompanions`.
    - Added an inline Save Changes CTA (`l10n.saveChangesBtn`, "حفظ التعديلات") and Cancel/Revert button that dynamically appears when `_draftCompanions != _guest.allowedCompanions`.
    - Dispatches a single HTTP PATCH request on save with loading indicators, and shows localized `AppToast.success`.
  - **Mutation Envelope Processing & Idempotency (`guest_repository.dart`):**
    - Updated `GuestRepository.updateGuest` to pass `_idempotentOptions()` with `Idempotency-Key`.
    - Added `await _applyEnvelope(response.data)` and unwrapping of `response.data['data']`, ensuring Django's `MutationEnvelopeMixin` envelopes are processed and written to Drift SQLite.
  - **Local Database Persistence (`app_database.dart` & `guests_provider.dart`):**
    - Added `updateEventGuestCompanions(guestId, allowedCompanions)` to `AppDatabase` for direct local SQLite companion updates.
    - Updated `GuestsProvider.updateGuest` to optimistically update SQLite locally before dispatching to the repository.
    - The reactive Drift stream `watchEventGuests(eventId)` immediately updates the guest lists and selectors throughout the app.

- **FAB Elevation, Dynamic Device Insets & Scanner UI/UX Polish (Completed):**
  - **Problem Solved:** Resolved issue where the Floating Action Button (FAB) was sitting ~5px under or touching the top edge of the floating navigation bar. The root cause was that nested Scaffolds inside `HomeScreen` report `0.0` for `ScaffoldPrelayoutGeometry.minViewPadding.bottom`, causing the FAB to miss the physical Android/iOS gesture navigation bar inset (16-34px) that the outer `CustomBottomNavBar` was respecting via `SafeArea`.
  - **Dynamic Inset Resolution (`AlwaysRightFloatFabLocation.of(context)`):**
    - Added factory constructor `AlwaysRightFloatFabLocation.of(context)` in `lib/src/core/widgets/always_right_fab_location.dart` extracting `math.max(media.viewPadding.bottom, media.padding.bottom)` from `BuildContext` to accurately reflect the true physical device bottom inset.
    - Added `bottomPadding` parameter to `AlwaysRightFloatFabLocation` with fallback to `minViewPadding.bottom`.
  - **Generous Spacing Standards (`AppNavigationConstants`):**
    - Increased `fabSpacing` from `12.0` to `20.0` px in `lib/src/core/constants/app_navigation_constants.dart` (standard 8-pt grid `76 + 20 = 96px`), creating a clean, modern, generous ~20px floating gap above the navbar and eliminating shadow overlap.
    - Updated `getFloatingBottomOffset` to compute `math.max(media.viewPadding.bottom, media.padding.bottom)`.
  - **Screen Alignments:**
    - Updated `DashboardView`, `EventsView`, and `GuestsView` to consume `AlwaysRightFloatFabLocation.of(context)`.
    - Updated `MoreTabScaffold` and `StaffListScreen` to use `AlwaysRightFloatFabLocation.of(context, respectBottomNav: false)`.
  - **Scanner FAB UI/UX Polish (`dashboard_view.dart`):**
    - Connected missing `onTap` callback to directly push `QRScannerView.push(context, selectedEvent.id)` with `HapticFeedback.lightImpact()`.
    - Maintained `onLongPress` for `ManualLookupDialog` with `HapticFeedback.mediumImpact()`.
    - Wrapped in `Material(color: Colors.transparent)` + `Ink` with `BorderRadius.circular(30)` to ensure ripple and touch highlights render with premium aesthetics.
    - Upgraded gradient and ambient drop shadow (`blurRadius: 18, offset: (0, 6)`).
  - **Automated Test Coverage:**
    - Updated `test/src/core/widgets/always_right_fab_location_test.dart` verifying `fabSpacing = 20.0` and `AlwaysRightFloatFabLocation.of(context)` with mock device viewPadding (4/4 tests pass).

- **Universal App-Wide Keyboard-Aware Dialogs, Staff Management Sheets & Global FAB Alignment (Completed):**
  - **Universal Reusable Confirmation Dialog (`AppConfirmationDialog`):**
    - Created `lib/src/core/widgets/app_confirmation_dialog.dart` providing a unified, tokenized, Facebook dark/light themed dialog with `AppConfirmationDialog.show(context, ...)`.
    - Features auto-wrapped scrollable content (`SingleChildScrollView`) eliminating keyboard/RenderFlex overflow on any device or orientation. Supports customizable `icon`, `isDestructive`, `confirmLabel`, `cancelLabel`, and custom `contentWidget`.
    - Systematically replaced raw ad-hoc `AlertDialog`s across the entire application:
      - `StaffDetailsScreen` (`_confirmResetPassword`, `_toggleActivation`, `_confirmDelete`, and `StaffHasHistoryException` history conflict dialogs).
      - `StaffListScreen` (`_confirmBulkDeleteStaff`).
      - `TablesManagerSheet` (`_deleteTable`).
      - `GroupsScreen` (`_confirmDeleteGroup`).
      - `GuestsView` (`_confirmBulkDelete`).
      - `GuestDetailsSheet` (`_deleteGuest`).
  - **Keyboard-Aware Staff Form Sheet & Sticky Footer Architecture:**
    - Created `StaffFormSheet` (`lib/src/features/staff/presentation/widgets/staff_form_sheet.dart`) using `AppKeyboardAwareSheet` with a three-tier architecture: fixed header, independently scrollable form content (`full_name`, `AppPhoneField`, `email`, and event assignment checkboxes), and fixed sticky `AppButton` footer positioned above the virtual keyboard via animated transitions.
    - Upgraded `StaffFormScreen` (`lib/src/features/staff/presentation/screens/staff_form_screen.dart`) with `Expanded` form list and sticky bottom action footer respecting `MediaQuery.viewInsetsOf(context).bottom`, plus a static `StaffFormScreen.showSheet` convenience launcher.
    - Wired "+ Add Staff" FAB and empty-state action in `StaffListScreen`, edit staff action in `StaffDetailsScreen`, and empty-state shortcut in `StaffPickerSheet` to `StaffFormSheet.show(context)`.
    - Hardened `CredentialsSheet` with `ConstrainedBox(maxHeight: 0.90)` and scrollable content to prevent keyboard and landscape overflows.
  - **App-Wide Floating Action Button (FAB) & Navigation Bar Integration:**
    - Standardized `StaffListScreen` FAB using `Scaffold.floatingActionButtonLocation = const AlwaysRightFloatFabLocation(respectBottomNav: false)` and wrapped FAB in `AnimatedScale(scale: isKeyboardOpen ? 0.0 : 1.0)` to cleanly hide when the software keyboard opens.
    - Hardened `_buildStaffCard` with `Expanded` on event assignment rows, eliminating horizontal RenderFlex overflows on narrow screens.
    - Added `AnimatedScale` keyboard concealment to `DashboardView` FAB.
    - Added keyboard detection in `VenuesHubScreen` to smoothly conceal FAB and floating map controls whenever the keyboard is active.
    - Ensured consistent `AlwaysRightFloatFabLocation` physical right alignment across Arabic RTL and English LTR without overlapping the floating custom bottom navbar.
  - **Automated Test Coverage & Quality Verification:**
    - Added unit and widget test suites:
      - `test/src/core/widgets/app_confirmation_dialog_test.dart` (verifying rendering, confirm, cancel, and tokenized styling).
      - `test/src/features/staff/staff_form_sheet_test.dart` (verifying header, scrollable fields, and sticky submit button shifting upward above 300px keyboard insets).
      - `test/src/features/staff/staff_list_fab_test.dart` (verifying `AlwaysRightFloatFabLocation` placement and smooth keyboard scale-down).
    - **100% Test Pass Rate:** 269/269 automated Flutter tests passing (`All tests passed!`).
    - **Static Analysis:** `flutter analyze mobile/events` -> 0 issues found! No warnings, no deprecations, no errors.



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

## Strict Local-First, Zero-Network Reads, and Outbox Synchronization Architecture (Completed)
- **Zero-Network Navigation & Read Guarantee:**
  - 100% of read operations (screen navigation, tab switches, list browsing, item detail viewing, searching, filtering, sorting, statistics calculation) are served strictly and reactively from the local Drift SQLite database (`AppDatabase`).
  - Screen navigation and opening item details (`EventDetailsScreen`, `StaffDetailsScreen`, `VenueDetailsSheet`, `EventGuestsPanel`, `DashboardView`, `TasksView`) trigger **0 HTTP requests**.
  - `EventDetailsScreen`: Removed `repo.fetchEvent(widget.eventId)` and post-frame callback loading `loadStaff`/`loadDirectory`. Directly streams from `db.watchEvent(eventId)`.
  - `StaffDetailsScreen`: Removed `repo.getStaffDetail(staffId)` on mount. Directly streams from `db.watchStaffMember(staffId)`.
  - `VenueDetailsSheet`: Derives associated events from local Drift `_rawLocalEvents` (`db.watchEventsForVenue(venueId)`) without network calls.
  - `EventGuestsPanel`: Removed automatic `loadGuests(refresh: true)` on mount. Attaches directly to `db.watchEventGuests(eventId)` and `db.watchTables(eventId)`.
- **Decoupled Inbound Delta Sync (`syncDelta`):**
  - Removed automatic `_syncService.syncDelta()` calls from `DashboardProvider.loadDashboard()`, `StaffProvider.loadStaff()`, `DirectoryGuestsProvider.loadDirectory()`, `VenuesProvider.loadVenues()`, and `GuestsProvider.loadTables()`.
  - Delta synchronization (`GET /api/sync/changes/`) is strictly restricted to:
    1. Initial bootstrap / Login.
    2. Explicit user Pull-to-Refresh (`force: true`).
    3. Network Reconnection (offline $\rightarrow$ online transition).
    4. Conditional live-event polling (`event.isLive == true`).
- **Persistent Outbox Engine (`OutboxService`):**
  - Created `mobile/events/lib/src/core/sync/outbox_service.dart` backed by `OutboxMutationsTable` in Drift SQLite.
  - Supports idempotent queuing (`Idempotency-Key` header with UUID v4), sequential FIFO dispatch, and exponential backoff retry (2s $\rightarrow$ 60s) on transient network failures.
  - Directly reconciles server response envelopes (`changes`/`deleted`) into Drift without executing redundant follow-up GET requests.
  - Integrated `OutboxService` into `lib/app.dart` with lifecycle management and offline-to-online auto-drain.
- **Sync Loop Prevention:** Server delta sync applications update Drift without inserting into `OutboxMutationsTable`.
- **Structured Audit Logging:** Added `[LOCAL_READ]` tags in `AppDatabase` stream watchers and `[NETWORK]` tags via `StructuredAuditInterceptor` in `DioClient`.
- **Automated Test Suite:** Created `mobile/events/test/core/sync/zero_network_reads_and_outbox_test.dart` (8/8 tests passing, 100% green). Verified all 16 sync and database test suites pass.

## Keyboard-Aware Forms & Floating Action Button (FAB) Positioning Architecture (Completed)
- **Universal Reusable FAB Widget (`AppFloatingActionButton` in `lib/src/core/widgets/app_floating_action_button.dart`):**
  - Brand-standard, keyboard-aware Floating Action Button (`AppFloatingActionButton` and `AppFloatingActionButton.extended`).
  - Automatically scales down (`scale: 0.0`) when software keyboard opens (`MediaQuery.viewInsetsOf(context).bottom > 0`) to prevent covering footers and inputs.
  - Integrated `isVisible` property for smooth animated entry and exit (`AnimatedScale`, 180ms `Curves.easeOutCubic`).
  - Styled with Facebook theme tokens (`colors.accent`, 16px border radius, elevation 4).
- **Self-Healing FAB Positioning Geometry (`AlwaysRightFloatFabLocation` & `AppNavigationConstants`):**
  - Standardized visual gap to 16.0 logical pixels (`AppNavigationConstants.fabSpacing = 16.0`) immediately above the floating bottom navigation bar.
  - Solved root cause of excessive ~96px gap: In `HomeScreen`, `Scaffold` has `extendBody: true`, causing Flutter's layout engine to inject `totalNavBarHeight + systemInset` (e.g. 110px on gesture nav) into `MediaQuery.padding.bottom`. The previous implementation added another `76.0px` (`totalNavBarHeight`), double-counting navbar height and pushing the FAB halfway up the screen.
  - Implemented self-healing geometry in `AlwaysRightFloatFabLocation` and `getFloatingBottomOffset`: `if (resolvedBottomSafeArea >= barHeight)`, `baseBottomOffset = resolvedBottomSafeArea + fabSpacing + offsetY`, preventing double-counting and guaranteeing an exact 16.0px visual gap across gesture navigation (34px), 3-button navigation (48px), and 0px system insets.
  - Secondary screens without a navbar (`respectBottomNav: false`) safely offset from device bottom padding.
- **Empty State Single CTA Rule (Elimination of Duplicate Buttons):**
  - Enforced strict rule: exactly ONE primary CTA button should ever be visible on any screen.
  - When a collection has no data (empty state): the Floating Action Button is completely hidden, and the centered empty state widget displays its primary action button (e.g. "+ Add Guest", "+ New Event", "+ Add Venue", "+ Add Staff").
  - When a collection contains data: the centered empty state widget is hidden, and the Floating Action Button is displayed in its normal position above the custom bottom navigation bar.
  - Handled loading states correctly (`isLoading && collection.isEmpty` shows skeletons/spinners with no empty-state CTA and no FAB) so temporary loading is never treated as an empty database.
  - Handled search/filter empty states with actionable "Clear Filter" buttons in `AppEmptyState`, concealing the creation FAB to prevent contradictory actions.
  - Applied consistently across:
    - `EventsView`: Gated on `isOwner && eventsProv.events.isNotEmpty`.
    - `GuestsView`: Replaced legacy raw column with `AppEmptyState`, gated on `!dirProv.isMultiSelectMode && dirProv.guests.isNotEmpty`, adopted `AppFloatingActionButton.extended`.
    - `StaffListScreen`: Upgraded filtered empty state to `AppEmptyState`, gated on `!staffProv.isMultiSelectMode && staffProv.filteredStaff.isNotEmpty`.
    - `VenuesHubScreen`: Gated FAB on `!venuesProvider.isMultiSelectMode && filteredVenues.isNotEmpty`; aligned floating map controls to `fabBottom` when empty and `fabBottom + 65` when populated.
    - `DashboardView`: Gated ticket scanner FAB on `selectedEvent != null`.
- **Universal Keyboard-Aware Bottom Sheet Architecture (`AppKeyboardAwareSheet` in `lib/src/core/widgets/app_keyboard_aware_sheet.dart`):**
  - Three distinct sections: fixed header (title, subtitle, close button), scrollable form body (`Expanded` + `SingleChildScrollView`), and pinned action footer above keyboard with `EdgeInsets.only(bottom: viewInsets.bottom)`.
  - Replaced legacy fixed-height `showModalBottomSheet` patterns in `AddGuestsSheet`, `StaffFormSheet`, and related form sheets.
- **Automated Verification & Zero-Defect Test Suite:**
  - `always_right_fab_location_test.dart`: Verifies 16px geometry, self-healing offset, gesture vs 3-button safe areas, and RTL positioning.
  - `app_floating_action_button_test.dart`: Verifies extended/collapsed rendering, `isVisible: false` scale-down, keyboard auto-hide, and tap handling.
  - `events_view_fab_test.dart`: Verifies Scenario A (0 events = 1 centered CTA, 0 FAB) and Scenario B (populated events = 1 FAB, 0 duplicate CTA).
  - `staff_list_fab_test.dart`: Verifies FAB keyboard scale down and `AlwaysRightFloatFabLocation`.
  - 100% test pass (11/11 tests green), 0 analyzer errors across the Flutter app.

## Home Dashboard UI/UX & Shell Layout Architecture (Phases A through E Completed)
- **Phase A — Shell Insets & Frosted Glass Custom Bottom Navigation:**
  - `ShellInsets` (`lib/src/core/layout/shell_insets.dart`): Centralized InheritedWidget computing `navHeight`, `navBottomMargin` (8dp), `safeBottom`, and `fabClearance` (56dp). Exposes `bottomInset`, `navClearance`, `ShellScrollPadding`, and `SliverShellBottomInset`.
  - `CustomBottomNavBar` Frosted Glass: Floating pill with `ClipRRect(24)` + `BackdropFilter(sigma: 24)` using tokens `colors.navGlass` and `colors.navGlassBorder`, isolated inside `RepaintBoundary`. Features top 20px background scrim gradient and bottom safe-area extension. Dynamically reports measured height via `onHeightMeasured` responding to text scaling up to 135%.
  - Body Extension (`HomeScreen`): `extendBody: true` enables scroll content to pass under the frosted glass bar and melt cleanly without abrupt clipping.
- **Phase B — FAB Placement & Lifecycle Policy:**
  - Ticket scanner FAB in `DashboardView`: Exclusively reserved for gate staff accounts (`authProvider.isStaff && selectedEvent != null`). Completely removed from the Dashboard for organizer/owner accounts (`!authProvider.isStaff`), eliminating visual clutter and bottom content overlap. Organizers access scanning anytime via Quick Actions.
  - Zero-event state / empty state: Ticket scanner FAB completely hidden on Dashboard and Collections; empty states present a single centered CTA, preventing duplication.
- **Phase C — Dashboard Header, Hub Tiles & Active Event Card:**
  - Header: Role badge (`OWNER`/`STAFF`) moved next to workspace chip; event switcher dropdown; "Updated <time>" with `SyncFreshnessSubtitle`; connectivity pill with padded dot, expandable offline/server-unreachable label, and 1-tap navigation to Settings/Sync.
  - Hub Tiles (`HubTilesGrid` & `HubTile`): Slimmer 118dp height, 1px accent border, vertical amber/event gradient, and wave curve anchored strictly below status chips with theme-adaptive contrast.
  - Compact Active Event Card: Replaced bulky 200+dp hero banner with refined ~140dp card featuring status pill, `EventCountdownFormatter` countdown, date/time, venue with pin, guests summary, trailing chevron, and calm zero-event empty state.
- **Phase D — Setup Card, Stage-Aware KPIs & Quick Actions:**
  - Setup Card: Circular progress ring (`2/5`, `3/5`, `4/5`) showing only the next immediate action, cleanly collapsing when complete.
  - Stage-Aware KPIs: Before event (RSVP summary & days left), Live (checked-in %, arrivals rate, scanner status), After (attended, no-shows). Neutral grey/green styling for zero values (no false red warnings).
  - Quick Actions: Section title with lighter 44dp tonal/outlined chips, tactile haptic feedback, and smooth horizontal scrolling.
- **Phase E — Copy, Plurals & Performance:**
  - Arabic dual/plural grammar for count and countdown strings (`غداً`, `بعد يومين`, `موقع واحد`, `موقعان`, `مواقع نشطة`, `فعالية قادمة`).
  - Staggered, accessible transitions, 0 static analysis errors, and 100% test pass rate across 57 test suites.

## Import Guests & Staff from Phone Contacts & VCF Files (Completed)
- **Feature Scope:**
  - Added two comprehensive import channels for both Guests and Staff:
    1. Import directly from device phone contacts (with on-demand runtime permissions).
    2. Import from standard `.vcf` (vCard) files via native file picker.
  - Follows Local-First architecture: persists imported records to Drift SQLite database first, updates the UI immediately, sends a single bulk HTTP request per confirmed batch, and triggers `SyncService.syncDelta()` once after batch persistence.
- **Packages & Platform Permissions:**
  - Added dependencies in `mobile/events/pubspec.yaml`:
    - `flutter_contacts: ^2.1.0` (device address book retrieval).
    - `file_picker: ^8.1.7` (native OS file dialogs for `.vcf`).
    - `permission_handler: ^11.3.1` (granular contact permissions & app settings redirection).
  - Android (`mobile/events/android/app/src/main/AndroidManifest.xml`): added `<uses-permission android:name="android.permission.READ_CONTACTS" />`.
  - iOS (`mobile/events/ios/Runner/Info.plist`): added `<key>NSContactsUsageDescription</key>`.
- **Domain & Services Architecture (`lib/src/features/contacts_import/`):**
  - `ImportContactModel`: Domain model holding `id`, `name`, `phones`, `emails`, `selectedPhoneIndex`, `selectedEmailIndex`, `validationStatus` (`valid`, `duplicate`, `invalid`, `missingPhone`), `duplicateReason`, and helper getters.
  - `VcfParserService`: Pure Dart vCard parser supporting vCard 2.1, 3.0, and 4.0 specifications. Handles multiline line-unfolding (leading space/tab), Quoted-Printable byte-level hex decoding (`=D8=B3=D8=A7...`) for legacy Arabic exports, UTF-8 strings, multiple `TEL` and `EMAIL` fields, and malformed card tolerance without crashing.
  - `PhoneContactsService`: On-demand consented contacts retrieval via `flutter_contacts` (`FlutterContacts.getAll(properties: {phone, email})`) and permission handling via `permission_handler` (`openAppSettings`).
  - `FilePickerService`: File picker for `.vcf` / `.vcard` files with UTF-8 decoding and Latin-1 fallback.
- **State Management & Deduplication (`ContactImportProvider`):**
  - Provider state manager managing multi-selection (`selectedIds`), real-time search with `normalizeArabicText`, filter chips (`all`, `valid`, `duplicates`, `invalid`), select/deselect all, and phone number selection dialog.
  - Multi-tenant duplicate detection: checks imported batch against local Drift SQLite records (`LocalDirectoryGuest`, `LocalEventGuest`, `LocalStaff`) and within the import batch itself, normalizing phone numbers (`PhoneNormalizer.toE164`) and email addresses before comparison.
- **Presentation UI/UX (`ContactImportSheet`):**
  - Keyboard-aware, Facebook dark/light theme bottom sheet (`AppColors.cardDark`, `AppColors.primary`).
  - Search bar with clear button, filter chips with counts (`AppFilterChip`), "Select All" / "Deselect All", phone switcher dialog for contacts with multiple numbers, status badges (`Duplicate`, `Missing Phone`), summary footer (Imported, Skipped, Invalid), and permission denial state with direct "Open App Settings" CTA.
- **Workflow Integrations:**
  - Guests (`AddGuestsSheet`): Tab 1 ("Pick from Contacts") features interactive cards for "Import from Phone Contacts" and "Import from VCF File", opening `ContactImportSheet` scoped to `ImportTarget.guests`. Saves locally to Drift and fires single batch API call.
  - Staff (`StaffListScreen`): Replaced direct manual form navigation with an options bottom sheet (`_openAddStaffOptions`) offering "Add Staff Manually", "Import from Contacts", and "Import from VCF File".
- **Backend Staff Bulk Create Endpoint (`POST /api/accounts/staff/bulk-create/`):**
  - Added atomic `@action(detail=False, methods=['post'], url_path='bulk-create')` in `StaffViewSet` (`backend/app/accounts/staff_views.py`).
  - Enforces tenant-level phone and email uniqueness (`unique_tenant_staff_phone`, `unique_tenant_staff_email`), quota limits (`MAX_STAFF_PER_TENANT`), cryptographically secure 10-char temporary passwords, public `UserDirectory` record links, and mutation envelope return (`data`, `changes`, `deleted`, `cursor`).
- **Drift SQLite Data Layer:**
  - Added `getEventGuests(int eventId)` in `AppDatabase` (`lib/src/core/database/app_database.dart`).
- **Bilingual Internationalization:**
  - Added complete English and Arabic keys across `app_en.arb` and `app_ar.arb` (import options, headers, statuses, duplicates, phone switcher, settings redirection).
- **Automated Tests:**
  - `vcf_parser_test.dart` (10/10 tests green).
  - `contact_import_provider_test.dart` (5/5 tests green).
  - `contact_import_sheet_test.dart` (2/2 tests green).
  - `backend/app/accounts/tests_staff.py` (10/10 tests green in Docker).
  - Zero analyzer errors across `mobile/events`.

- **Android Gradle Plugin Warning Suppression:**
  - Configured `tasks.withType<JavaCompile>().configureEach { options.compilerArgs.add("-Xlint:-options") }` in `mobile/events/android/build.gradle.kts` to suppress JDK obsolete source/target Java 8 warnings emitted during plugin compilation.

## Project-Wide Bulk Operations Architecture & Sequential Loop Elimination (Completed)
- **Problem Resolved:**
  - Eliminated sequential HTTP mutation loops (e.g. `for (id in ids) DELETE /api/guests/guests/{id}/`) across the entire Flutter mobile application.
  - Replaced sequential network dispatch with a single HTTP request containing all selected IDs, immediate Drift SQLite local execution, zero redundant post-mutation GET requests, and no delta sync loops.
- **Backend Bulk Endpoints & Validation (`backend/app/`):**
  - **Shared Validation Utility (`app/sync/bulk.py`):** Created `validate_bulk_ids(request, max_limit=500)` enforcing non-empty arrays, positive integer types, and upper batch limits.
  - **Directory Guests & Groups (`guests/views.py`):**
    - `POST /api/guests/guests/bulk-delete/`: Atomic bulk delete of directory contacts in a single SQL operation. Cleans group memberships, updates touched groups' `member_count` and `version`, sets `guest_id = NULL` on linked `EventGuest` records while freezing snapshot history, and returns mutation envelope `deleted.guests`.
    - `POST /api/guests/groups/bulk-delete/`: Atomic bulk delete of guest groups, preserving directory contacts.
  - **Staff Management (`accounts/staff_views.py`):**
    - `POST /api/accounts/staff/bulk-delete/`: Enforces staff deletion protections by checking `last_login`, `assigned_events`, and `CheckInLog` activity. Partitions IDs into `deletable_ids` and `protected_ids`. Deletes unconstrained staff and their public `UserDirectory` records in a single query, records tombstones in `ChangeLog` via `record_changes_bulk`, and returns structured `failed` items (`code="staff_has_history"`).
  - **Venues Management (`events/views.py`):**
    - `POST /api/events/venues/bulk-delete/`: Partitions requested venues. Protects venues linked to events (`venue_in_use`), deletes unconstrained venues in a single query, and returns mutation envelope with `deleted.venues`.
    - `POST /api/events/venues/bulk-archive/`: Updates `is_active` across all requested venue IDs in a single SQL query and returns `changes.venues`.
  - **Events Management (`events/views.py`):**
    - `POST /api/events/events/bulk-delete/`: Protects events with 1 or more guests (`event_has_guests`), deletes unconstrained events, and returns `deleted.events`.
    - `POST /api/events/events/bulk-cancel/`: Bulk updates status to `cancelled`, sets timestamp and optional `cancel_reason`, and returns `changes.events`.
  - **Tasks Management (`events/views.py`):**
    - `POST /api/events/tasks/bulk-update-status/`: Updates status (`open`/`overdue`/`done` and `is_completed`) in a single query and returns `changes.tasks`.
    - `POST /api/events/tasks/bulk-delete/`: Bulk deletes tasks in a single query and returns `deleted.tasks`.
- **Flutter Mobile Architecture (`mobile/events/lib/src/`):**
  - **Network Constants (`core/network/api_constants.dart`):** Registered all 9 bulk endpoints.
  - **Data Models (`features/staff/data/models/staff_member_model.dart`):** Created `BulkDeleteStaffResult` and `BulkDeleteFailedItem`.
  - **Repositories:**
    - `DirectoryGuestRepository`: Added `bulkDeleteGuests(List<int> ids)` and `bulkDeleteGroups(List<int> ids)`.
    - `StaffRepository`: Added `bulkDeleteStaff(List<int> staffIds)`.
    - `VenuesRepository`: Added `bulkDeleteVenues(List<int> ids)` and `bulkSetArchiveVenues(List<int> ids, bool isActive)`.
    - `EventsRepository`: Added `bulkDeleteEvents(List<int> ids)` and `bulkCancelEvents(List<int> ids, [String? reason])`.
  - **Providers Refactoring (Zero Sequential Loops & Zero Redundant GETs):**
    - `DirectoryGuestsProvider`: Refactored `deleteSelected()` to call `bulkDeleteGuests(idsToDelete)` instead of a `for` loop. Removed redundant `fetchGroups()` GET call (relying on Drift reactive stream).
    - `StaffProvider`: Refactored `deleteSelected()` to call `bulkDeleteStaff(idsToDelete)` instead of a `for` loop.
    - `VenuesProvider`: Refactored `deleteSelected()` and `setArchiveSelected(bool isActive)` to call `bulkDeleteVenues` and `bulkSetArchiveVenues` instead of `for` loops.
    - `GuestsProvider`: Removed redundant `loadGuests(refresh: true)` on non-null database.
- **Reusable Agent Skill & Rules:**
  - Created `.agents/skills/bulk-operations/SKILL.md` defining when to use bulk endpoints, DRF patterns, Drift & Outbox integration, atomicity rules, deletion protections, testing standards, and anti-patterns.
  - Created `.agents/rules/bulk-operations.md` and `.cursor/rules/bulk-operations.mdc`.
  - Updated `AGENTS.md` and `.agents/AGENTS.md` (registered `bulk-operations` as skill #14).
  - Updated `.agents/workflows/api-integration.md` and `.agents/workflows/new-feature.md` with bulk operation directives.
- **Automated Test Verification:**
  - `mobile/events/test/core/sync/bulk_operations_network_test.dart`: Verifies directory guests deletion, staff deletion, and venues deletion/archival dispatch **EXACTLY 1 bulk HTTP request** and **0 GET requests** (100% green).
  - `backend/app/accounts/tests_staff.py`: Added `test_bulk_delete_staff_protects_history_and_deletes_unconstrained`.
  - `backend/app/events/tests.py`: Added `BulkOperationsAPITestCase` covering Venues, Events, Tasks, Guests, and Groups bulk actions.

## Event Creation Wizard & End-to-End Infrastructure (Completed)
- **Feature Scope:**
  - Built full 5-step draft-first Event Creation Wizard across Flutter mobile and Django backend.
  - Reused generic `WizardStepScaffold` with step counter, progress bar, Facebook dark/light tokens (`context.colors`), and "Save draft & exit".
  - Created draft persistence with periodic Celery cleanup for drafts older than 30 days (`delete_stale_draft_events`).
  - Added venue scheduling with half-open interval overlap checks and `409 Conflict` (`venue_conflict`) reporting next available slots.
  - Purged all references to Riyadh and migrated default map coordinates to Tripoli, Libya (`LatLng(32.8872, 13.1913)`, zoom `11.0`).
  - Implemented staff role presets (`gate_scanner`, `reception`, `usher`, `supervisor`), granular capability catalog (`scan_tickets`, `manual_checkin`, `view_guests`, `view_phone_numbers`, `edit_rsvp`, `seat_guests`, `complete_tasks`), `EventStaff` through-model, auto-suggestions API, and DRF capability permissions (`HasEventCapability`).
  - Implemented Tables & Seating module with Table CRUD, batch generator, deterministic auto-seating (balanced/sequential, group clustering, spare seats, dry-run diff preview), atomic guest move (`POST /api/events/guests/move/`), guest seat locking (`POST /api/events/guests/{id}/toggle-lock/`), and mobile UI (`SeatingBoardView` with horizontal lazy cards at 60fps and `SeatingOverviewView` with compact grid).
  - Implemented Review & Publish step with audit warnings checklist, publication flow, and digital invitations placeholder (`InvitationPlaceholderCard`).
- **Backend Architecture & Endpoints:**
  - Migrations: `accounts.0006_user_default_role`, `events.0016_eventguest_seat_locked_table_name_table_pos_x_and_more` (with `SeparateDatabaseAndState` for M2M through-model transition), and linear `tenants.0009_add_btree_gist_extension`.
  - Availability & Conflict: `GET /api/events/venues/availability/`, `GET /api/events/venues/{id}/schedule/`, `POST /api/events/events/{id}/publish/`.
  - Staff: `GET /api/events/events/{id}/staff-suggestions/`, `PUT /api/events/events/{id}/staff/`.
  - Seating: `POST /api/events/events/{id}/generate-tables/`, `POST /api/events/events/{id}/copy-tables/`, `POST /api/events/events/{id}/auto-seat/`, `POST /api/events/events/{id}/clear-seating/`, `POST /api/events/guests/move/`, `POST /api/events/guests/{id}/toggle-lock/`.
  - Backend Unit Tests: 22/22 tests passing in Docker (`events.tests_scheduling` 8/8, `events.tests_staff_capabilities` 8/8, `events.tests_seating` 6/6).
- **Mobile Architecture & Screens (`mobile/events/lib/src/`):**
  - Navigation & Routes: `/events/new` -> `EventWizardScreen()`, `/events/:id/setup` -> `EventWizardScreen(eventId: id)`.
  - Stepper Shell: `EventWizardScreen` managing 5 steps with confirmation on exit.
  - Step 1: `Step1DetailsView` with `DurationPickerChips` (2h, 3h, 4h default, 6h, 8h, Custom), venue dropdown, debounced availability check, and `VenueConflictBanner`.
  - Step 2: `Step2TeamView` with `StaffSuggestionCard` (role selector, gate dropdown, granular capability chips, double-booking conflict warning), "Accept all suggestions", and `StaffPickerSheet` add shortcut.
  - Step 3: `Step3GuestsView` with invited count, total people with companions, venue capacity warning card, and integration with `SelectGuestsSheet` and `AddGuestsSheet`.
  - Step 4: `Step4SeatingView` with `TableGeneratorSheet`, `AutoSeatDialog` (with dry-run preview), `GuestDragChip` (with `LongPressDraggable` and lock toggle), `TableCard` (with `DragTarget` and `RepaintBoundary`), `SeatingBoardView`, and `SeatingOverviewView`.
  - Step 5: `Step5ReviewView` with section summary cards (jump-to-step links), audit checklist, `InvitationPlaceholderCard`, conflict handler, and celebration dialog.
  - Dashboard & Event List: "Drafts" filter chip in `events_view.dart`, `Draft · Step X of 5` badge on `EventCard`, tapping drafts resumes wizard setup, and "Continue setup" card on `DashboardView`.
  - Tab 3 in `EventDetailsScreen`: Added "Seating" tab alongside "Overview" and "Guests".
  - Model & Provider Alignment: Extended `StaffMemberModel` with `defaultRole` and `phone` getter alias; added `venues` getter on `VenuesProvider`; hardened `events_repository.dart` with null-aware element `'plan_version': ?planVersion`.
  - Android Build Configuration: Restored standard Flutter Gradle configuration in `android/build.gradle.kts`, eliminating phased action exceptions in IDE Java tooling.
  - Syntax & Diagnostic Hardening: Resolved stray token in `event_details_screen.dart` and restored closing bracket in `guest_drag_chip.dart`. Full analysis clean (0 errors).
  - **Full Arabic Localization, Guest Groups Integration & Event Navigation Hardening (Completed):**
    - **Full Arabic & RTL Wizard Localization:** Completely localized all wizard steps and supporting widgets (`WizardStepScaffold`, `EventWizardScreen`, `Step1DetailsView`, `Step2TeamView`, `Step3GuestsView`, `Step4SeatingView`, `Step5ReviewView`, `DurationPickerChips`, `VenueConflictBanner`, `StaffSuggestionCard`, `TableGeneratorSheet`, `AutoSeatDialog`, `SeatingBoardView`, `SeatingOverviewView`, `TableCard`, `GuestDragChip`, `InvitationPlaceholderCard`) into native Arabic, adhering to RTL layout direction without hardcoded English strings.
    - **Guest Groups Addition in Wizard Step 3:** Added direct "إضافة مجموعة" (Add Group) action in `Step3GuestsView`, allowing organizers to select existing guest groups (`GuestGroupModel`) created in the Guests tab via `SelectGuestsSheet(initialTab: 1)`, dispatching `addGuestsToEvent(eventId, groupIds: [...])`.
    - **Removal of "Paste List" Option:** Completely removed the "Paste List" tab, text controllers, and parsing logic from `AddGuestsSheet`, retaining only clean Manual Quick Add and Native Phone Contacts / VCF import.
    - **Event Details Back Navigation Resolution:** Promoted `NavigationProvider` to root `MultiProvider` as a singleton; registered `/events` route in `AppRouter`; hardened `EventDetailsScreen` with `PopScope` and `_handleBack()` fallback navigating to Events tab (`context.read<NavigationProvider>().setIndex(1)` -> `context.go(RouteNames.authGate)`).
    - **Interactive Map & List Venue Selection, Single Guest Button & Navigation Stack Hardening (Completed):**
      - **Venue Selection via Vector Map & List (`VenuePickerScreen`):**
        - Created `VenuePickerScreen` (`mobile/events/lib/src/features/venues/presentation/screens/venue_picker_screen.dart`): Reuses OpenFreeMap vector map (`AppMapView`) and `MapVenuesLayerController` displaying all active tenant venues on the vector map with selection rings, pin textures, and name labels, paired with a draggable bottom sheet list (`DraggableScrollableSheet`) with instant search.
        - Two-way selection synchronization: Tapping a map pin focuses the venue in the list; tapping a venue in the list animates the map camera directly to the venue.
        - Selection confirmation bar floats above the sheet with venue capacity and a "تأكيد الاختيار" ("Confirm Selection") action returning `VenueModel`. Also includes `+ قاعة جديدة` ("+ New Venue") shortcut in the AppBar to `VenueFormScreen`.
        - Refactored `Step1DetailsView` (`mobile/events/lib/src/features/events/presentation/wizard/steps/step_1_details.dart`): Replaced plain dropdown with an interactive Venue Selection Card showing selected venue name, city, address, capacity, conflict status, and "تغيير من الخريطة" ("Change on Map") / "إلغاء التحديد" ("Clear") buttons.
      - **Single Unified Guest Addition Action (`Step3GuestsView`):**
        - Consolidated the 3 cramped buttons (`من الدليل`, `إضافة مجموعة`, `ضيف جديد`) in `step_3_guests.dart` into a single prominent, full-width button: **`إضافة وتحديد المدعوين للفعالية`** (`Add & Select Event Guests`) with icon `Icons.person_add_alt_1_rounded`.
        - Tapping opens `SelectGuestsSheet`, providing a single unified entry point to Directory Guests, user-created Groups, past event imports, and quick-add single guests.
      - **Navigation Stack & Back Button Repair (`Step5ReviewView` & `EventWizardScreen`):**
        - Replaced `context.pushEventDetails(event.id)` in `step_5_review.dart` with `context.pushReplacement('/events/${event.id}')`. This completely removes `EventWizardScreen` from the navigation stack so pressing Back from `EventDetailsScreen` cleanly returns to the Events list tab.
        - Aligned "العودة للفعاليات" ("Back to Events") to pop `EventWizardScreen` cleanly to `AuthGate` with `NavigationProvider.setIndex(1)`.
        - Aligned `_safeExitToEvents()` across all wizard steps in `event_wizard_screen.dart`.
      - **Static Analysis & Health:** 0 errors across all Dart files (`lib/`) via `analyze_files`. Fully resolved diagnostic imports (`NavigationProvider`, `RouteNames`), tokenized `colors.danger`, aligned `_layerController.attach(..., isDark: isDark, onVenueSelectedCallback: ...)`, and pruned unused declarations.
      - **Home Screen Two-Step Back Navigation & Accidental Exit Prevention (`HomeScreen`):**
        - Wrapped `HomeScreen` with `PopScope(canPop: false)`.
        - Step 1: If the user is on any secondary tab (Events, Guests, Tasks, More - index != 0), pressing the system Back button navigates back to the first tab (Home/Dashboard, index 0).
        - Step 2: If the user is on the first tab (Home/Dashboard, index == 0), the first back press displays a 2-second toast (`"اضغط مرة أخرى للخروج من التطبيق"` / `"Press back again to exit"`). Pressing Back again within 2 seconds cleanly exits the application via `SystemNavigator.pop()`. Prevents accidental application dismissal while navigating main screens.
    - **GuestFlow Brand App Icon Generation & Universal Platform Replacement (Completed):**
      - **Brand Visual Emblem:** Generated high-fidelity custom icon featuring a glowing 3D glassmorphic VIP event pass sweeping into an electric violet (`#6C4CE8` - `#8B6BF7`) and champagne-gold (`#F59E0B`) fluid ribbon wave with a glowing star accent on a midnight canvas (`#070814`).
      - **Master In-App Asset:** Generated `mobile/events/assets/icons/app_icon.png` (1024 × 1024 px lossless PNG).
      - **AppLogo Widget Enhancement:** Added `showBrandIcon: true` to `AppLogo` (`lib/src/core/widgets/app_logo.dart`) rendering squircle-clipped brand icon image alongside typography. Added widget tests in `test/src/core/widgets/app_logo_test.dart` (100% pass).
      - **Android Platform Launcher Icons:**
        - Generated pixel-perfect legacy mipmaps in `android/app/src/main/res/` (`mdpi` 48px, `hdpi` 72px, `xhdpi` 96px, `xxhdpi` 144px, `xxxhdpi` 192px).
        - Implemented Android 8.0+ Adaptive Icons (API 26+): Added `values/colors.xml` (`ic_launcher_background` `#070814`), `mipmap-anydpi-v26/ic_launcher.xml`, and density foreground assets (`ic_launcher_foreground.png` from 108px up to 432px).
      - **iOS App Store & Device Assets:** Generated all 15 required resampled PNG variants in `ios/Runner/Assets.xcassets/AppIcon.appiconset/` conforming strictly to `Contents.json` (1024px App Store master, iPhone & iPad spotlight, settings, and home screen sizes).
      - **Web & PWA Icons:** Updated `web/favicon.png` (32px), `web/icons/Icon-192.png`, `Icon-512.png`, `Icon-maskable-192.png`, `Icon-maskable-512.png`, and updated `web/manifest.json` and `web/index.html` with brand theme color (`#6C4CE8`) and background color (`#070814`).
      - **Verification:** 100% verified dimensions across all generated assets; `flutter analyze` clean (0 issues); widget tests passing.

    - **Events Calendar Mode, Month & Day Views, Venue Lanes & Wizard Slot Selection (Completed):**
      - **Architectural Design & Zero-Dependency Execution:**
        - Built 100% using native Flutter widgets (`CustomPainter`, `SingleChildScrollView`, `Stack`, `GridView`), completely eliminating external calendar dependencies (`table_calendar`).
        - Followed strict Local-First Drift architecture: watches `watchEventsInRange(from, to, venueIds, statuses)`. Dates within the standard bootstrap window (Past 90d to Future 365d) incur zero network requests.
        - Outside-Range Cache & `LoadedRangesTable`: Dates outside the bootstrap window are fetched exactly once via `fetchAndCacheRange`, upserted to Drift, and recorded in Drift schema v4 `LoadedRangesTable` so subsequent visits are instant offline reads.
      - **Pure Dart Domain Layout Math (`features/events/calendar/domain/`):**
        - `WorkspaceTimezone`: Generates localized month grids (35 or 42 cells), supports Middle Eastern Saturday or International Monday start of week, and handles midnight-crossing events by splitting them across calendar day boundaries (`sliceEventByDays`).
        - `CalendarSlotMath`: Bidirectional conversions between `TimeOfDay` and vertical pixel offsets (`timeToOffsetY`, `offsetYToTime`) snapped to 15-minute intervals. Implements sweep-line interval partitioning for overlapping events within the same venue lane (`calculateLaneEventLayout`), allocating visual columns dynamically without card clipping. Detects slot conflicts against existing venue bookings in local memory (`findSlotConflict`).
        - Unit test suite: `test/features/events/calendar/calendar_domain_test.dart` (7/7 tests passing).
      - **Design Tokens & 8 Deterministic Venue Colors (`AppColors`):**
        - Added 8 WCAG 2.1 AA compliant venue color pairs across Light and Dark themes (`venueColorsLight` and `venueColorsDark`).
        - Deterministic mapping: `context.venueColor(venueId)` maps `(venueId.abs() % 8)` to consistent, distinct palette colors.
      - **UI & Presentation (`features/events/calendar/presentation/`):**
        - `DashboardCalendarCard` & Auto-Scroll Status Carousel: Replaced static 2-column grid in `DashboardView` with a horizontal `PageView` carousel (Page 0: 2-column metrics grid, Page 1: `DashboardCalendarCard`). Added auto-scroll timer (every 5 seconds) with smart pause on user touch/drag, plus sleek capsule page indicator dots. Tapping "View Calendar" switches to the Events tab and activates Calendar mode. Decoupled from calendar navigation via `EventsCalendarProvider.eventsInCurrentMonth` and `upcomingEventsInCurrentMonth`: navigating or selecting different months in the Events Calendar never alters the dashboard card, which always reflects the real-time present month (`DateTime.now()`).
        - `CalendarHeader` Selected Month Status Bar: Added a compact, horizontal scrollable status chip strip below the venue filter dropdown when in Month view (`_buildMonthStatusBar`). Displays live metrics for the month actively viewed/selected by the user: total events badge (`monthStatusEvents`), upcoming count (`monthStatusUpcoming`), and active booked venues count (`monthStatusVenues`), fully responsive in both Light and Dark themes.
        - `EventsView` Stacked Mode Toggle FAB: Moved mode switch out of the AppBar to a mini circular floating action button (`_buildModeToggleFab`) stacked directly above the "Create New Event" FAB (`AlwaysRightFloatFabLocation`). Cleaned AppBar title to show simple header and search. Mode toggle FAB dynamically flips between `Icons.calendar_month_rounded` (in List mode) and `Icons.view_list_rounded` (in Calendar mode), synced with `EventsCalendarProvider.isCalendarModeActive`. Wrapped in `IntrinsicWidth` with `Alignment.centerRight` on both buttons ensuring they stay strictly flush at the physical right end in both Arabic (RTL) and English (LTR). Implemented `operator ==` and `hashCode` on `AlwaysRightFloatFabLocation` and used `context.select` for `isCalendarModeActive`, completely eliminating any FAB disappearing/reappearing effect during month dragging.
        - `CalendarMonthGrid` Horizontal Swipe Navigation: Replaced static month grid with `PageView.builder` (indexed relative to base date), allowing smooth physical finger swiping left and right between months with full RTL support in addition to the header arrow buttons. Debounced Drift fetcher ensures zero redundant requests during rapid swiping.
        - `CalendarMonthView`: Header with month/year selector, `<` `>` arrows, "Today" jump button, 7-column weekday matrix, micro-dots for events (with `+N` overflow indicator), and `CalendarDayAgenda` below the grid displaying selected day's events. Removed redundant "Create new event" button inside the agenda box; it now cleanly lists existing events or shows a modern empty state directing the user to the floating action button (`tapFabToCreateEventOnDay`).
        - Prefilled Selected Date in Event Creation Wizard: Tapping the "Create New Event" FAB on the Calendar page reads `EventsCalendarProvider.selectedDate` (and `selectedVenueId` filter) and passes them via router parameters (`context.pushNewEvent(initialDate: ..., fromCalendar: true)`), prefilling Step 1 of the wizard with the exact calendar date selected.
        - `CalendarDayView`: Swipeable horizontal week strip, sticky 48px venue headers, sticky 52px vertical 24-hour time axis (`TimeAxis`), synchronized 2D scrolling, and red current-time indicator line.
        - Ghost Slot Creation: Tapping an empty lane slot creates a `GhostSlotBlock` snapped to 15-min intervals with instant conflict detection. Slides up `SlotActionBar` above `ShellInsets` with quick duration chips (`30m`, `1h`, `2h`, `3h`, `4h`) and "Create Event" CTA.
        - Prefilled Wizard Integration: Tapping "Create Event" launches `EventWizardScreen` with prefilled `initialVenueId`, `initialDate`, `initialStartTime`, `initialDuration`, and `fromCalendar: true`.
        - Single Venue Mode & Reuse: Reused `CalendarDayTimeline` in `VenueScheduleDialog.show(context, venue)`, accessible from `VenueDetailsSheet` with a "Timeline" button.
      - **Full Bilingual Localization (Arabic & English):**
        - Added 21 localization keys in `app_en.arb`, `app_ar.arb`, `app_localizations.dart`, `app_localizations_en.dart`, and `app_localizations_ar.dart` (including `calendarOverviewTitle`, `viewFullCalendar`, `eventsCountThisMonth`, `noUpcomingEventsScheduled`, `monthStatusEvents`, `monthStatusUpcoming`, `monthStatusVenues` with full ICU plural rules).
      - **Verification:**
        - Unit & widget test suite in `test/features/events/calendar/` (19/19 tests pass, including `dashboard_and_swipe_test.dart` verifying dashboard month decoupling and calendar header selected month status).
        - Dashboard tests in `test/features/home/` (11/11 tests pass).
        - Regression tests in `test/src/features/events/` (9/9 tests pass).
        - `flutter analyze lib/` clean with 0 warnings and 0 errors.

    - **Google OAuth 2.0 Sign-In Architecture (Organizers Only - Completed):**
      - **Backend Architecture (`backend/app/accounts`):**
        - Added `google-auth==2.38.0` to `backend/requirements.txt`.
        - Configured `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` via `python-decouple` in `backend/.env` and `settings.py`.
        - Created `GoogleAuthService` (`accounts/google_auth_service.py`): verifies Google ID token signature, audience, and expiry using Python's built-in `urllib` (zero third-party dependency runtime, works immediately without Docker container rebuild) with fallback support for `google-auth`.

        - Implemented `GoogleLoginView` (`accounts/google_views.py`) mounted at `POST /api/public/accounts/google-login/`.
        - Role Restriction: strictly restricted to Organizers/Owners. Staff accounts attempting Google Sign-In receive `403 Forbidden` (`code: 'organizer_only'`).
        - Instant Provisioning: If an Organizer does not exist, atomically provisions `Client`, tenant schema, `User` (`role='organizer'`), and `UserDirectory` entry in public schema. Returns standard Unified JWT with `is_new_user: true`.
        - Automated Test Suite: `accounts/tests_google_auth.py` covering token verification, staff rejection, existing organizer login, and auto-provisioning.
      - **Mobile Architecture (`mobile/events`):**
        - Added `google_sign_in: ^6.2.2` to `pubspec.yaml`.
        - Configured iOS URL scheme in `ios/Runner/Info.plist` with `REVERSED_CLIENT_ID` (`com.googleusercontent.apps.1095246344379-4scrsev9kd4afjo3dfhd6poeeopmskq9`).
        - Registered `publicGoogleLogin`, `googleWebClientId`, and `googleIosClientId` in `ApiConstants` (`api_constants.dart`).
        - Added `googleLogin(String idToken)` to `AuthRepository` with error handling for organizer-only 403 response.
        - Extended `LoginProvider` with `signInWithGoogle()`: initializes `GoogleSignIn` with `serverClientId` and `clientId` (iOS), invokes native dialog, exchanges token, wipes prior tenant cache upon tenant switch, and saves tokens in `SecureStorageService`.
        - Upgraded `GoogleSignInButton` (`google_sign_in_button.dart`): wires up tap handler, shows inline loading indicator while authenticating, and surfaces error toasts via `AppToast.error`.
        - Added test suite: `mobile/events/test/features/auth/google_sign_in_test.dart`.
        - Verification: `analyze_files` clean across `lib/` and `test/` (0 errors, 0 warnings).

    - **Unified Event Creation Stepper Pages Routing Across All App Shortcuts & Entry Points (Completed):**
      - **Complete Unification to 5-Step Wizard (`EventWizardScreen`):** Systematically ensured 100% of event creation entry points, shortcuts, empty state buttons, headers, and quick-actions throughout the app strictly route to the unified 5-step `EventWizardScreen` stepper flow (`/events/new` via `context.pushNewEvent(...)`).
      - **Dashboard View (`dashboard_view.dart`):**
        - Top Bar / Event selector trigger: Replaced `CreateEventDialog.show(context)` with `context.pushNewEvent()`, and wired `onCreateEvent: () => context.pushNewEvent()` into `EventSelectorDialog.show`.
        - Hero Banner `+` action button: Replaced `CreateEventDialog.show(context)` with `context.pushNewEvent()`.
        - Tile 1 empty state ("Active Event & Venue" when 0 events exist): Replaced `CreateEventDialog.show(context)` with `context.pushNewEvent()`.
        - Quick Actions chip (`l10n.createEvent` / "إنشاء فعالية"): Replaced `CreateEventDialog.show(context)` with `context.pushNewEvent()`.
        - Removed legacy `create_event_dialog.dart` imports.
      - **Event Selector Dialog (`event_selector_dialog.dart`):**
        - Replaced `CreateEventDialog.show(context)` with `context.pushNewEvent()`.
      - **Venue Details Sheet (`venue_details_sheet.dart`):**
        - In "Create Event Here" shortcut button: Replaced `CreateEventDialog.show(context, initialVenue: widget.venue)` with `context.pushNewEvent(initialVenueId: widget.venue.id)`, pre-populating Step 1 with the venue.
      - **Legacy Modal Forwarding Fallback (`create_event_dialog.dart`):**
        - Refactored `CreateEventDialog.show(context, {VenueModel? initialVenue})` to directly forward to `context.pushNewEvent(initialVenueId: initialVenue?.id)` as an infallible fallback.
      - **Events Calendar Mode & Views Integration:**
        - `calendar_day_agenda.dart`: In the empty day state (`events.isEmpty`), added an action button for `isOwner` calling `onScheduleEvent ?? context.pushNewEvent(initialDate: provider.selectedDate, fromCalendar: true)`.
        - `calendar_header.dart`: Wired `onOpenCreateEvent` button (`+` icon next to "Today" button) to calendar header.
        - `calendar_day_view.dart` & `calendar_month_view.dart`: Passed down `onOpenCreateEvent`.
        - `events_calendar_view.dart`: Wired `onOpenCreateEvent: isOwner ? () => _openCreateEvent(context) : null` to both `CalendarDayView` and `CalendarMonthView`.
      - **Static Analysis & Health:** 0 analyzer errors across the entire codebase (`lib/`).

    - **Guest Import Directory Scoping & Event Selection Isolation (Completed):**
      - **Problem Resolved:** Resolved critical bug where importing contacts from phone contacts or VCF during event creation (Step 3 `Step3GuestsView`) automatically bound all imported contacts as invited `EventGuest` records to the active event, ignoring the user's explicit selection of only 3 contacts.
      - **Directory Scoping for Contact Imports (`ContactImportSheet`):**
        - Refactored `_confirmImport()` in `lib/src/features/contacts_import/presentation/widgets/contact_import_sheet.dart`: when `target == ImportTarget.guests`, the imported batch is **always** saved strictly to the tenant's permanent directory via `DirectoryGuestRepository.bulkCreate(guests: payload)`.
        - Completely eliminated calling `GuestRepository.bulkCreateGuests(eventId: ...)` during contact imports, guaranteeing phone address book imports never auto-invite contacts to an active event.
        - Updated `ContactImportProvider.initLocalRecords()` to evaluate duplicates strictly against directory contacts (`getDirectoryGuests()`).
      - **Add Guests Sheet Scoping (`AddGuestsSheet`):**
        - In `lib/src/features/guests/presentation/widgets/add_guests_sheet.dart`, configured `ContactImportSheet.showPhoneContacts` and `ContactImportSheet.showVcf` to strictly pass `eventId: null`.
      - **Event Selection Sheet Alignment & Empty State (`SelectGuestsSheet`):**
        - In `lib/src/features/events/presentation/widgets/select_guests_sheet.dart`, updated "New Contact" (`جهة جديدة`) to call `AddGuestsSheet.show(context, eventId: null)`. On completion, it refreshes `DirectoryGuestsProvider` and local directory records without prematurely dispatching `onGuestsAdded` to the event.
        - When `sourceGuests.isEmpty` in the Directory tab, renders `AppEmptyState` with "+ إضافة أو استيراد جهات اتصال" ("+ Add or Import Contacts") CTA, providing seamless onboarding for organizers with 0 contacts.
        - Guarantees that only contacts explicitly checked by the user (`_selectedGuestIds`) are submitted via `GuestRepository.addGuestsToEvent(eventId: widget.eventId, guestIds: ...)`.
      - **Automated Verification:**
        - Created dedicated regression widget test suite `test/features/events/guest_import_and_selection_test.dart` verifying 0-contact empty state with CTA, and verifying selecting 3 out of 5 contacts submits only the 3 selected IDs.
        - 12/12 automated unit and widget tests passing across `guest_import_and_selection_test`, `contact_import_sheet_test`, `select_guests_sheet_test`, `add_guests_sheet_test`, and `add_guests_sheet_keyboard_test`.
        - Static analysis clean: 0 errors across `lib/` and `test/` (resolved `IconButton.styleFrom` constraints parameter in `calendar_header.dart`, exposed `eventId` in `ContactImportProvider`, and pruned unused `guest_repository.dart` import).

    - **FCM Push Notification & In-App Inbox Module (Completed):**
      - **Core Architecture:** Push notifications serve strictly as a wake-up signal; PostgreSQL and Drift SQLite remain the single source of truth; in-app inbox delivered via existing sync engine (`SyncRegistry`, `ChangeLog`, Drift SQLite). Zero PII in push payloads (IDs and type only).
      - **Backend Hexagonal Provider (`backend/app/notifications`):**
        - Registered `notifications` in `TENANT_APPS`.
        - Models: `Device` (idempotent `register_or_reassign` supporting user token switching), `Notification` (inbox with type + params), `NotificationPreference` (category preferences).
        - Registry (`types.py`): Defined categories (`events`, `guests`, `gate`, `system`), priority (`critical`, `normal`, `low`), and specs (`staff_assigned`, `event_updated` [silent data-only], `event_cancelled`, `rsvp_digest`).
        - Providers: `NotificationProvider` interface, `FCMNotificationProvider` (lazy HTTP v1 via `firebase-admin` service account, chunked multicast up to 500 tokens, auto-prunes invalid tokens), and `NoopNotificationProvider` (offline/test mode).
        - Single entry point: `services.notify(type, recipients, params, event)` with 5-minute dedupe and tenant validation.
        - Celery tasks on dedicated queue `'notifications'`: `deliver_notifications_task`, `rsvp_digest_periodic_task`, and `cleanup_old_notifications_task`.
        - Endpoints: `POST /api/notifications/devices/`, `POST /api/notifications/devices/unregister/`, `POST /api/notifications/mark-read/`, `POST /api/notifications/mark-all-read/`, `GET|PATCH /api/notifications/preferences/`, and `POST /api/notifications/test-send/` (for Postman testing).
      - **Sync Integration:** Registered `Notification` in `SyncRegistry.ENTITIES`, strictly scoped to `recipient = request.user` in both `BootstrapSyncView` and `ChangesSyncView`.
      - **Mobile Core & Drift SQLite Schema v5:**
        - Added `NotificationsTable` to Drift SQLite with schema migration to v5.
        - Implemented reactive SQLite query streams (`watchNotifications`, `watchUnreadNotificationCount`, `markNotificationsReadLocal`, `markAllNotificationsReadLocal`).
        - `NotificationService`: Implemented lazy safe startup (never blocks offline startup), Android notification channel, local foreground notification presentation, and GoRouter deep-linking on tap.
        - Lifecycle Wiring: Fixed token registration/unregistration. Resolved `_secureStorage.getAccessToken()` by adding `readAccessToken()` compatibility; wired `registerDeviceToken()` on `AuthProvider.setAuthenticated` and `checkAuthStatus()`; wired `unregisterDeviceToken()` in `AuthProvider.logout` hook before credentials clearance; added in-flight mutex guard (`_isRegistering`) and `_lastRegisteredToken` idempotency deduplication to ensure exactly 1 single device registration request is sent on launch/login.
        - Gradle & Android Config: Enabled `isCoreLibraryDesugaringEnabled = true` with `desugar_jdk_libs:2.1.4`, `multiDexEnabled = true`, and bumped Google Services plugin to `4.4.2` to ensure full AGP 8.11+ compatibility.
        - UI Components: Added `NotificationsScreen` (`/notifications`) with YouTube filter chips and day grouping; unread notifications bell icon with badge in `DashboardView` AppBar; embedded `NotificationPreferencesSection` in `SettingsScreen`.
        - Bilingual Localization: Added full English and Arabic ARB entries for notification titles, templates, and preference categories.
      - **Super Admin FCM Push Testbench & Console UI (`web/admin` & Backend API - Completed):**
        - **Backend Administrative FCM Endpoints (`backend/app/tenants/`):**
          - `GET /api/public/admin/communication/fcm/recipients/`: `AdminFCMRecipientsView` queries `UserDirectory` in the public schema, safely enters `schema_context(u.tenant.schema_name)` for each user, and queries `Device` rows to retrieve registered platform (`android`/`ios`/`web`), locale, token previews, and last active timestamps. Supports search and role filters.
          - `POST /api/public/admin/communication/fcm/send/`: `AdminFCMSendTestView` validates `user_directory_id`, enters target tenant schema, writes an in-app `Notification` inbox record via `notifications.services.notify(...)`, and immediately executes multicast delivery via `get_notification_provider()`. Returns detailed execution metrics (latency, tokens reached, pruned invalid tokens, in-app ID) and logs immutable admin audit log `fcm.test_send`.
          - Added `system_alert` notification specification in `backend/app/notifications/types.py` for platform broadcast notifications.
        - **Admin Console Frontend (`web/admin/app/(dashboard)/communication/notifications/page.tsx`):**
          - Built comprehensive, intuitive testbench UI following Facebook dark mode design tokens (`bg-charcoal-850`, `border-charcoal-700`, `text-charcoal-100`).
          - Real-time telemetry KPI bar: Active provider status (`FCM HTTP v1`), reachable mobile users, total registered devices, and current session dispatches.
          - Interactive Recipient Selector: Live search by username, email, phone, or workspace, role filter chips (`All`, `Organizers`, `Staff`, `Devices Only`), user cards with role badges, and live connectivity indicators (`🟢 1 Android` or `⚪ In-App Only`).
          - Scenario / Template Selector: Quick-select cards for `staff_assigned`, `event_updated` (silent data-only sync wake-up), `event_cancelled`, `rsvp_digest`, and `system_alert`, with auto-populated parameters and bilingual toggle (`العربية` / `English`).
          - Live Smartphone Mockup: High-fidelity mobile screen preview with dynamic text interpolation, notch, status bar, and Heads-up notification card with RTL/LTR directional rendering.
          - 1-Click Action & Real-Time Feedback Card: Gradient action button with loading state, latency indicator, targeted/success counts, in-app notification row ID, and expandable raw JSON inspector.
          - Session Dispatches History: Real-time table logging all test pushes sent during the session.
          - Navigation & Types: Added "Push Notifications (FCM)" to `AdminSidebar.tsx` with `Bell` icon and defined TypeScript interfaces in `web/admin/lib/types.ts`.
      - **FCM Delivery & In-App Synchronization Hardening (Completed):**
        - **Deduplication Bypass (`backend/app/notifications/services.py`):** Added `skip_dedupe: bool = False` and `enqueue_delivery: bool = True` to `notify()`. In `AdminFCMSendTestView` and `TestSendNotificationView`, passed `skip_dedupe=True` and `enqueue_delivery=False` so consecutive test dispatches bypass deduplication and Celery duplicate delivery race conditions.
        - **FCM Multicast & Android Channel Explicit Routing (`backend/app/notifications/providers/fcm.py`):**
          - Standardized `messaging.AndroidNotification` parameters with `channel_id='guestflow_high_importance'`, `priority='max'`, `default_sound=True`, `default_vibrate_timings=True`, and `visibility='public'`.
          - Removed `INVALID_ARGUMENT` from token deletion criteria in `fcm.py` so valid device tokens are never purged erroneously from the database.
          - Ensured test dispatches (`is_test=True`) and custom titles/bodies always generate top-level `messaging.Notification` alerts even for data-only templates (`event_updated`), guaranteeing visible alerts.
          - Disabled `collapse_key` for test dispatches so FCM servers do not collapse consecutive test messages.
          - Updated `SyncNotificationSerializer` to serialize `recipient` so `recipientId` is preserved in Drift SQLite.
        - **Mobile Foreground Delivery & Universal Push Wake-up Sync (`mobile/events`):**
          - In `NotificationService.initialize()`: Registered `_initFCMListeners()` and `setForegroundNotificationPresentationOptions()` immediately before running `unawaited(_requestNotificationPermissions())`, preventing permission prompts or delays from blocking FCM listener attachment.
          - In `_showLocalNotification`: Masked local notification ID with `(id.abs()) & 0x7FFFFFFF` to strictly enforce a 31-bit positive integer, preventing Android Kotlin/Java 64-bit `Long` to `Integer` `ClassCastException`. Added comprehensive try/catch and diagnostic logging.
          - Added `playSound: true` to `guestflow_high_importance` Android notification channel.
          - In `NotificationService._dispatchMessage`: Dispatches push wake-ups exclusively through `LiveUpdateService.instance.dispatch(liveUpdateEvent)`, which executes a single coalesced delta sync (`syncDelta(force: true)`) before broadcasting targeted scopes to active screens, eliminating duplicate/staggered sync queries.
          - In `NotificationService._requestNotificationPermissions`: Added `AndroidFlutterLocalNotificationsPlugin.requestNotificationsPermission()` for explicit Android 13+ runtime permissions.
          - Converted `NotificationsScreen` to `StatefulWidget` and added `refresh()` on mount so opening the screen pulls any pending notifications.
          - Updated `NotificationTile` to support `system_alert`, `custom_title`, and `custom_body`.
        - **Device Token Registration Single-Flight Mutex (`mobile/events`):** Eliminated duplicate 2x registration calls to `POST /api/notifications/devices/` by removing redundant trigger in `NotificationService.initialize()`, locking `_activeRegistrationFlight` synchronously via `Completer` before any async call, and coalescing concurrent callers into a single flight.
      - **One-Device-Per-User Mobile Topology & Celery Transaction Hardening (Completed):**
        - **Strict 1-Device Topology (`backend/app/notifications/models.py`):** `Device.register_or_reassign` enforces strictly one active device per user within the tenant. When a user logs in on a shared physical phone, any existing device row matching the token is reassigned to the new user and deactivated for prior users; simultaneously, any other tokens previously held by the logging-in user are pruned.
        - **Zero-Trace Mobile Logout Hook (`mobile/events`):** On logout in `AuthProvider.logout()`, `NotificationService.unregisterDeviceToken()` calls `POST /api/notifications/devices/unregister/` to deactivate the device row on PostgreSQL before wiping auth credentials; followed immediately by `AppDatabase.clearUserData()` which wipes all Drift tables (`notifications`, `events`, `event_guests`, etc.).
        - **PostgreSQL Transaction Race Condition Fix (`backend/app/notifications/services.py`):** Wrapped `deliver_notifications_task.delay(notification.id)` inside `transaction.on_commit(...)` ensuring Celery workers never execute prior to PostgreSQL committing the `Notification` row.
        - **Provider Hardening (`backend/app/notifications/providers/`):**
          - `NoopNotificationProvider`: Logs a prominent `WARNING` at startup to prevent silent fallback in development/production.
          - `FCMNotificationProvider`: Added `firebase_admin.get_app('guestflow')` reuse check, logs each token delivery outcome at `INFO`, retains tokens on transient errors (only pruning on `UNREGISTERED` or invalid token).
          - Injects `refresh` scopes in push `data` payload with all string values (zero PII).
        - **Backend Diagnostics Management Command (`notifications_doctor.py`):**
          - Command: `python manage.py notifications_doctor [--tenant <schema>] [--user <id>] [--skip-send]`
          - Validates 5 critical pipeline hops: (1) Active notification provider, (2) Firebase service account credentials & matching project ID (`guestflow-d72b5`), (3) RabbitMQ broker reachability & Celery notification worker presence, (4) User device count (verifying 1:1 topology) and token presence, (5) Live test push delivery. Exits non-zero on any failed check.
        - **Mobile Live Update Service (`mobile/events/lib/src/core/live_update/`):**
          - Built `LiveUpdateService` and `LiveUpdateEvent` mapping push payloads to granular UI refresh scopes (`notifications`, `events`, `event:<id>`, `event_guests:<id>`, `tables:<id>`, `tasks`, `staff`, `venues`, `dashboard`).
          - Enforces single-flight delta sync (`syncDelta(force: true)`) with a 300ms deduplication window, eliminating redundant HTTP calls.
          - Multi-tenant guard: Rejects push wake-ups if tenant slug does not match active authenticated session.
          - Offline Scope Buffering: Buffers incoming scopes while offline and automatically flushes them upon reconnect via `ConnectivityMonitor`.
          - `LiveUpdateListener`: Declarative Flutter widget subscribing to matching scopes with automatic stream cleanup. Wired into `EventDetailsScreen` with subtle `AppToast.info` on live data update.
        - **Debug Notification Diagnostics UI (`SyncOfflineStatusSheet`):**
          - Added debug-only "Notification Diagnostics" section to `SyncOfflineStatusSheet` in `mobile/events/lib/src/features/settings/presentation/widgets/sync_offline_status_sheet.dart`.
          - Displays 1-device active status, masked FCM token preview, last HTTP registration status code & timestamp, last push notification type & timestamp, last LiveUpdate scopes dispatched, and live Drift unread notification count.
        - **Automated Verification & Zero Errors:**
          - Unit test suite: `test/core/live_update/live_update_service_test.dart` (5/5 tests passing).
          - Backend test suite: `OneDeviceTopologyTestCase` and `LiveUpdateScopesAndDoctorTestCase` in `backend/app/notifications/tests.py`.
          - Dart static analysis: 0 errors across the workspace via `dart-mcp-server:analyze_files`.

















