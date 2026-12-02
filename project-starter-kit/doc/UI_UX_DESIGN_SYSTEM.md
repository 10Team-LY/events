# Full UI & UX Design System Specification

This document captures the complete UI & UX design system, tokens, navigation patterns, component standards, and behavioral rules used in the GuestFlow / MARASEM platform (Flutter Mobile + Next.js Web), packaged for creating new projects with the exact same look, feel, and UX quality.

---

## 1. Product Personality & UX Priorities

### Brand Feel
Every screen must feel:
- **Premium**, **Elegant**, **Modern**, **Professional**
- **Fast**, **Trustworthy**, **Simple**
- Never generic CRUD-app appearance.

### Role-Based UX Priorities
1. **Operational / Field User (e.g., Gate Staff):**
   - Priority order: **Speed → Visibility → Simplicity → Reliability → Error prevention**.
   - Primary action (e.g., QR Scanner) must be reachable in minimal taps (`Open → Scan → Result`).
   - Offline operation must never block the critical workflow.
2. **Manager / Organizer User:**
   - Priority order: **Overview → Productivity → Discoverability → Data clarity → Consistency**.
   - Focus on dashboard KPIs, structured lists, wizards, attention alerts, and batch operations.

---

## 2. Color System & Design Tokens

The visual language pairs **Facebook-style clean light/charcoal dark neutrals** with a **violet brand accent**.

### Mobile Tokens (`AppColors` `ThemeExtension`)
Implemented in `mobile/lib/src/core/theme/app_colors.dart` and accessed everywhere via **`context.colors.*`**:

| Token Category | Token Name | Light Mode | Dark Mode (Charcoal) | Purpose |
|---|---|---|---|---|
| **Surfaces** | `background` | `#F0F2F5` | `#18191A` | Root scaffold / page canvas |
| | `surface` | `#FFFFFF` | `#242526` | Primary cards, AppBars, sheets, dialogs |
| | `surfaceRaised` | `#F7F8FA` | `#3A3B3C` | Inputs, secondary containers, icon buttons |
| | `surfaceSunken` | `#E4E6EB` | `#1E1F22` | Read-only/disabled inputs, snackbars |
| | `scrim` | `#4D000000` | `#80000000` | Modal overlays & ambient shadows |
| | `navGlass` | `#CCFFFFFF` | `#BF242526` | Frosted bottom navigation pill |
| | `navGlassBorder` | `#4DE4E6EB` | `#4D3E4042` | Frosted nav pill hairline border |
| **Borders** | `border` | `#E4E6EB` | `#3E4042` | Card & input 1px outlines |
| | `borderStrong` | `#CED0D4` | `#5A5D62` | Drag handles, active outlines |
| | `divider` | `#E4E6EB` | `#3E4042` | Horizontal/vertical dividers |
| **Text** | `textPrimary` | `#050505` | `#E4E6EB` | Headlines, titles, body copy |
| | `textSecondary` | `#65676B` | `#B0B3B8` | Subtitles, hints, captions (WCAG AA ≥ 4.5:1) |
| | `textDisabled` | `#9E9E9E` | `#65676B` | Disabled control labels |
| | `textOnAccent` | `#FFFFFF` | `#FFFFFF` | Text & icons on primary/danger buttons |
| **Brand** | `accent` | `#6C4CE8` | `#8B6BF7` | Primary CTAs, active tabs, focus rings |
| | `accentHover` | `#5838D6` | `#9C80F9` | Pressed/hover brand state |
| | `accentContainer` | `#1F6C4CE8` | `#268B6BF7` | Soft brand badges & header banners |
| **Semantic** | `success` / `Container` | `#31A24C` / 12% | `#45BD62` / 15% | Validations, live status, confirmed |
| | `warning` / `Container` | `#E0A100` / 12% | `#F7B928` / 15% | Offline notices, attention alerts |
| | `danger` / `Container` | `#D93025` / 10% | `#FF5252` / 15% | Errors, destructive actions, declined |
| | `info` / `Container` | `#0284C7` / 10% | `#38BDF8` / 15% | Informational banners & badges |
| **Skeleton** | `skeletonBase` | `#E4E6EB` | `#2A2B2D` | Shimmer base |
| | `skeletonHighlight` | `#F0F2F5` | `#3A3B3C` | Shimmer highlight |

Also includes an **8-color deterministic palette** (`AppColors.venueColorsLight` / `AppColors.venueColorsDark` via `context.venueColor(id)`) for category/entity color-coding.

### Web Tokens (Tailwind CSS + CSS Variables)
Configured in `web/tailwind.config.ts` and `web/app/globals.css`:
- `charcoal`: `50` (`#F7F8F9`), `100` (`#E4E6EB`), `200` (`#B0B3B8`), `300` (`#8A8D91`), `700` (`#3E4042`), `800` (`#3A3B3C`), `850` (`#242526`), `900` (`#18191A`), `950` (`#0D0E0F`).
- `brand`: `50` (`#F5F3FF`) through `500` (`#8B6BF7`) to `900` (`#4C1D95`).
- Light mode root CSS vars: `--background: #F0F2F5`, `--foreground: #1C1E21`, `--card: #FFFFFF`, `--border: #E4E6EB`.
- Dark mode (`.dark` class): `--background: #18191A`, `--foreground: #E4E6EB`, `--card: #242526`, `--border: #3E4042`, `--input: #3A3B3C`.

### Mandatory Theming Rules
1. **Zero `isDark` Conditionals in Widgets:** NEVER write `Theme.of(context).brightness == Brightness.dark` or `isDark ? ... : ...` inside widget `build()` methods. Always consume `context.colors.*`.
2. **No Hardcoded Colors:** Never write `Color(0x...)`, `Colors.white`, or `Colors.black` outside `core/theme/`.
3. **Centralized Theme Switching:** All Light / Dark / System mode changes go through `ThemeModeController` (`adaptive_theme` wrapper). Never import `package:adaptive_theme` inside feature screens.
4. **Read-Only & Disabled Fields:** Styled with `colors.surfaceSunken` and `colors.textSecondary` (preserving ≥ 4.5:1 WCAG AA contrast).

---

## 3. Typography, Spacing & Radius

### Typography (`AppTypography` — Font: `Inter`)
| Style | Size | Line Height | Weight |
|---|---|---|---|
| `headlineLg` | `32` | `40` (1.25) | `w700` |
| `headlineLgMobile` | `26` | `32` (1.23) | `w700` |
| `headlineMd` | `24` | `32` (1.33) | `w600` |
| `headlineSm` | `20` | `28` (1.40) | `w600` |
| `bodyLg` | `18` | `28` (1.55) | `w400` |
| `bodyMd` | `16` | `24` (1.50) | `w400` |
| `bodySm` | `14` | `20` (1.43) | `w400` |
| `labelMd` | `14` | `20` (1.43) | `w600` |
| `labelSm` | `12` | `16` (1.33) | `w500` |

### Spacing (`AppSpacing`)
- `unit`: `4.0`
- `sm`: `8.0`
- `gutter` / `md`: `16.0`
- `mobileHorizontalMargin`: `20.0`
- `lg`: `24.0`
- `tabletHorizontalMargin`: `32.0`

### Radius (`AppRadius`)
- `sm`: `8.0`
- `defaultRadius`: `16.0` (cards, inputs, FABs, buttons base)
- `md`: `24.0` (bottom sheets, floating nav pill)
- `lg`: `32.0`
- `xl`: `48.0`
- `full`: `9999.0` (pills, segmented controls)
- Modals / Auth Cards: `20.0`

---

## 4. RTL vs LTR UX Standards (Arabic & English First-Class)

1. **Directionality Wrapper:** Wrap root app in `AppDirectionality` (`ar` → `TextDirection.rtl`, else `TextDirection.ltr`).
2. **Back Navigation (`AppBackButton`):**
   - **Placement:** Top-right in RTL (`AppBar.leading`), top-left in LTR.
   - **Chevron Direction:** Points **right** (`Icons.arrow_forward_ios_rounded`) in RTL; points **left** (`Icons.arrow_back_ios_new_rounded`) in LTR.
   - **Sizing:** `40dp` circular visual surface inside a minimum `48dp × 48dp` touch target.
   - **Rule:** Always use `AppBackButton`; never build ad-hoc `IconButton(icon: Icon(Icons.arrow_back))`.
3. **Forward Drill-Down Chevrons:** Point in the reading direction (`Icons.chevron_left_rounded` in RTL, `Icons.chevron_right_rounded` in LTR).
4. **Phone & Numeric Inputs:** Always force `Directionality(textDirection: TextDirection.ltr)` on phone number inputs and dial codes inside RTL layouts (`AppPhoneField`).
5. **Segmented Control (`AppSegmentedControl`):** Automatically mirrors animated sliding thumb offset in RTL.

---

## 5. Navigation, Shell & Layout Architecture

### Primary Shell (`HomeScreen` + `CustomBottomNavBar`)
- **Zero-Latency Tab Switching:** Uses `IndexedStack` so tab scroll positions and state stay alive.
- **Double-Press Back to Exit:** Pressing back on non-home tab returns to index `0`; pressing back on index `0` shows `"Press back again to exit"` toast with a 2-second window.
- **Frosted Glass Bottom Bar:**
  - `68dp` height (scales gracefully up to `1.35x` for large accessibility fonts).
  - `16dp` horizontal margin, `8dp` bottom margin, `24dp` corner radius.
  - `20dp` top gradient scrim (`background` 0% → 70%) so scrolled content melts into the bar.
  - `BackdropFilter(sigmaX: 24, sigmaY: 24)` inside `RepaintBoundary`.
  - Falls back to high-contrast solid surface when `MediaQuery.highContrastOf(context)` is true.
  - Extends `colors.navGlass` behind system bottom safe area.

### Safe Scroll Clearance (`ShellInsets`)
- Provide `ShellInsets(data: ShellInsetsData(...))` around the shell `Scaffold(extendBody: true)`.
- Every scrollable tab body appends `SliverShellBottomInset()` (for `CustomScrollView`) or `ShellScrollPadding()` (for `ListView`/`SingleChildScrollView`), ensuring the last item sits `16dp` clear above the nav bar and FAB.

### Floating Action Button Standard
- Use `AlwaysRightFloatFabLocation.of(context)` so the primary FAB always stays on the physical right side above the bottom nav bar (never floating mid-screen).
- Use `AppFloatingActionButton` (`52dp` height, `16dp` radius) which automatically scales to `0.0` (180ms) when the virtual keyboard opens and hides (`isVisible: false`) on empty states to avoid duplicating the empty-state CTA.

### Secondary Screens & Wizards
- **Secondary ("More") Destinations (`MoreTabScaffold`):** `AppBar` with `AppBackButton`, centered title, optional `accentContainer` info subtitle banner, and `250ms` `easeOutCubic` fade + `12dp` upward slide entrance.
- **Multi-Step Wizards (`WizardStepScaffold`):** Centered `AppLogo`, `"Step X of N"`, segmented `AppProgressBar`, max-width `520dp` elevated surface card (`20px` radius), primary `AppButton`, optional `"Skip for now"` and `"Save draft and exit"` actions.
- **Route Transitions (`AppPageTransition`):** Crisp `150ms` fade transitions via GoRouter.

---

## 6. Core Component Catalog

| Component | File | Key UX Behavior |
|---|---|---|
| `ElevatedFieldCard` | `elevated_card.dart` | Surface card with 1px `colors.border`, 16px radius, soft double-layer shadow, internal `Material(transparency)` for `ListTile`/`InkWell`. |
| `AppButton` | `app_button.dart` | `54dp` height, 3 variants (`primary`, `secondary`, `destructive`), ambient glow shadow on primary/destructive, built-in loading spinner. |
| `AppTextField` | `app_text_field.dart` | `surfaceRaised` interactive fill, `surfaceSunken` read-only fill, `16px` radius, `LegacyMaterialBridge` wrapped. |
| `AppPasswordField` | `app_password_field.dart` | Visibility toggle, `AppTextField` styling. |
| `AppPhoneField` | `app_phone_field.dart` | Flag + country dial-code picker sheet, auto-extracts pasted `+`/`00` numbers, emits normalized E.164. |
| `AppOtpField` | `app_otp_field.dart` | 6-digit `Pinput` with tokenized focus/error borders. |
| `AppFilterChip` / `AppFilterBar` | `app_filter_chip.dart` | YouTube-inspired high-contrast monochrome pills (`#0F0F0F`/`#F1F1F1` active inversion), horizontal bouncing scroll bar. |
| `AppSegmentedControl` | `app_segmented_control.dart` | `44dp` pill track with `250ms` RTL-aware sliding thumb. |
| `AppPullToRefresh` | `app_pull_to_refresh.dart` | Facebook-style top-to-bottom drag refresh (`HapticFeedback.lightImpact()`), `wrapWithScrollable: true` for empty states. **Never put static refresh buttons in AppBars.** |
| `AppEmptyState` | `app_empty_state.dart` | Glowing circular icon badge, headline, constrained description, primary CTA `AppButton`, optional secondary action. Adapts automatically to compact heights (`< 250px`). |
| `AppKeyboardAwareSheet` | `app_keyboard_aware_sheet.dart` | 3-tier bottom sheet (drag handle + fixed header, scrollable viewport, pinned footer above keyboard via `AnimatedPadding`). |
| `AppConfirmationDialog` | `app_confirmation_dialog.dart` | Max-width `400dp`, `20px` radius, optional circular icon badge, scrollable body, cancel/confirm row. |
| `AppToast` | `app_toast.dart` | Mounts directly on `OverlayEntry` (no `AlertDialog` border leaks), top slide-in (`250ms`), swipe-up-to-dismiss, 4 semantic variants + offline/timeout helpers. |
| `AppSplashView` | `app_splash_view.dart` | Unified cold-boot splash (`#18191A` background, `84dp` rounded app icon, title, `#8B6BF7` spinner) eliminating multi-screen spinner flicker. |
| `GlobalConnectivityBanner` | `reference/global_connectivity_banner.dart` | Solid opaque status-bar-integrated strip (Amber offline, Royal Blue reconnecting, Emerald back-online auto-dismiss 3s) + `SemanticsService` announcement. |
| `AppStackedBar` | `app_stacked_bar.dart` | Proportional horizontal bar (confirmed / declined / pending) with dot legend. |
| `RoleGate` | `role_gate.dart` | Declarative UI visibility gate by `requireOwner`, `requiredRole`, or `requiredPermission` (UI convenience only — backend enforces true authorization). |

---

## 7. Required Screen States & Feedback Rules

Every data-driven screen MUST explicitly handle:
1. **Loading** (Skeleton or unified `AppSplashView` on boot)
2. **Success** (Reactive local-first stream updates)
3. **Empty** (`AppEmptyState` with CTA + `AppPullToRefresh`)
4. **Error** (User-friendly localized message + retry)
5. **Offline** (`GlobalConnectivityBanner` + `SyncFreshnessSubtitle` + offline-capable vs online-only action gate)
6. **Syncing** (Pending upload badge / indicator)

### Feedback Rules
- Use `HapticFeedback.lightImpact()` on pull-to-refresh and sheet actions, `selectionClick()` on toggles, and distinct visual/haptic/audio feedback for critical scan states (`VALID`, `ALREADY_USED`, `INVALID`, `WRONG_EVENT`, `OFFLINE_SUCCESS`, `SYNC_PENDING`).
- Never silently fail an online-only action when offline — explain clearly with a reachability check action.
