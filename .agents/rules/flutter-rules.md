# GuestFlow Mobile — Flutter Rules

## Flutter Version

Use the Flutter version defined by the project configuration.

Do not upgrade Flutter solely for convenience.

---

# Dart

Use modern Dart features supported by the project's SDK.

Prefer:

- final
- const
- immutable models
- pattern matching where appropriate
- null safety
- sealed classes where useful

Avoid unnecessary complexity.

---

# Widgets

Prefer small composable widgets.

Avoid screens larger than necessary.

If a widget becomes difficult to understand, extract components.

### Widget Reuse Protocol (MANDATORY)
- **NEVER create a new widget if a matching or reusable widget already exists in `lib/src/core/widgets/`.**
- Always check `lib/src/core/widgets/` first before implementing new buttons, cards, containers, input fields, toggles, or dialog frames.
- Reuse `ElevatedFieldCard`, `AppButton`, `RoleGate`, `AppToast`, `AppTextField`, `AppProgressBar`, etc.


---

# Build Methods

Do not perform:

- API calls
- database writes
- expensive computation
- business logic

inside build().

---

# Async Operations

Always represent:

- loading
- success
- error

states explicitly.

---

# Errors

Never silently swallow exceptions.

Map technical errors to meaningful application states.

The UI should show user-friendly messages.

---

# Lists

For large guest lists:

- Use lazy builders.
- Avoid unnecessary rebuilds.
- Avoid loading the entire list into expensive widgets.

---

# Forms

Use consistent validation.

Validation should be:

- reusable
- localized
- testable

---

# Assets

Keep assets organized:

assets/
├── images/
├── icons/
├── audio/
└── fonts/

Do not add unused assets.

---

# Packages

Before adding a package:

1. Check whether Flutter already provides the capability.
2. Check whether an approved package already exists.
3. Consider package maturity.
4. Consider maintenance.
5. Consider platform compatibility.
6. Consider offline behavior.
7. Document the reason when the package is important.

Do not add packages casually.

---

# Map & Venues Layer Protocol

- **Single Source of Truth for Status:** Venue event state comes directly from the backend's `events_summary` and `event_state` (`live`, `upcoming`, `none`), NEVER computed or derived on-the-fly in Flutter widgets.
- **Unified Map Overlays:** All map layers, cluster properties, pins, glow effects, and labels MUST go through `MapVenuesLayerController`. Never implement a secondary map controller or duplicate layer logic.
- **RTL & Density Safety:** Runtime pin bitmaps must be generated via `MapPinBitmapGenerator` to guarantee high DPI crispness across all screen densities and zero missing asset exceptions.

---

# External Launcher Protocol (MANDATORY)

- **Centralized Service:** All external launches (WhatsApp, Google Maps, Apple Maps, Waze, phone dialer, email, web links) MUST go through `ExternalLauncher` (`lib/src/core/utils/external_launcher.dart`).
- **No Direct url_launcher Imports:** NEVER import `package:url_launcher` directly in any screen, sheet, or repository outside `external_launcher.dart`. This is enforced by `test/core/architecture/url_launcher_guardrail_test.dart`.
- **Never Gate HTTPS on canLaunchUrl:** Never call `canLaunchUrl` before launching standard HTTPS URLs on Android. Android 11+ package visibility restrictions cause `canLaunchUrl` to return `false` even when Chrome or another browser is available.
- **WhatsApp Phone Format:** WhatsApp numbers must always be formatted via `PhoneNormalizer.normalize()` — digits only in international format (e.g. `966501234567`), strictly stripping `+`, spaces, dashes, parentheses, and leading `00`.
- **Graceful Fallbacks:** Always use fallback chains: Native App scheme -> Web URL fallback -> Clipboard copy with user notification via `AppToast`. Never let `PlatformException` crash or bubble unhandled to the user.

---

# Theming, Design Tokens & AdaptiveTheme Protocol (MANDATORY)

- **AdaptiveTheme Architecture:** `AdaptiveTheme` (`package:adaptive_theme`) is the sole theme provider for the entire application, serving `AppTheme.buildLightTheme()` and `AppTheme.buildDarkTheme()`.
- **Zero `isDark` Conditionals:** NEVER use `Theme.of(context).brightness == Brightness.dark` or `isDark ? ... : ...` in widgets, build methods, dialogs, or sheets. This is an anti-pattern that harms rendering performance, forces per-widget recalculations, and duplicates color decisions.
- **Universal Token Access via `context.colors`:** Always resolve tokens via `context.colors` (`colors.surface`, `colors.background`, `colors.textPrimary`, `colors.textSecondary`, `colors.accent`, `colors.border`, etc.). Flutter automatically updates tokens upon theme switching through inherited widget propagation.
- **No Hardcoded Colors:** Never write `Color(0x...)`, `Colors.white`, or `Colors.black` outside `lib/src/core/theme/`.
- **Read-Only & Disabled Fields:** Must be styled with `colors.surfaceSunken` and meet WCAG 4.5:1 text contrast (`colors.textSecondary`). In edit mode, immutable fields like phone numbers must use `readOnly: true` with helpful explanatory text.
- **Sheet & Dialog Surfaces:** Sheets and dialogs must inherit `colors.surface` with `colors.border` outlines. Never wrap custom overlay widgets (like toasts) in `AlertDialog` to avoid leaking dialog borders.
- **Theme Switching Encapsulation:** Theme mode toggling (Light / Dark / System) must strictly go through `ThemeModeController`.

---

# Offline-First & Action-Time Connectivity Gate Protocol (MANDATORY)

- **Zero Network Blocking on Startup:** Cold boot and app initialization must never block or fail due to absent connectivity. Authentication restores sessions offline from `SecureStorageService` and local Drift user profile in $< 10$ms. Never call `/api/accounts/me/` or token refresh synchronously before displaying the initial frame.
- **Classified Token Refresh (`AuthInterceptor`):**
  - Errors during refresh are classified into `TokenRefreshResult.success`, `TokenRefreshResult.unauthorized`, and `TokenRefreshResult.networkError`.
  - Offline network drops, DNS failures, timeouts, and captive portals return `TokenRefreshResult.networkError`, strictly preserving stored credentials and keeping the offline session alive.
  - Only true 401/403 `invalid_grant` or token revocation wipes local credentials and triggers logout.
- **Action-Time Connectivity Gate (`ConnectivityGate`):**
  - Every action must be assigned an `ActionPolicy` in `lib/src/core/network/connectivity/action_policy.dart`:
    - `offlineCapable`: local write + Drift outbox, optimistic UI update. Executes immediately with zero network latency, zero blocking.
    - `onlineOnly`: requires active server reachability. Guarded via `ConnectivityGate.ensureActionAllowed(context, action: action)`.
  - When offline, `onlineOnly` actions MUST NOT silently fail or disable buttons without explanation. Tapping presents `_OfflineActionNoticeSheet` with a single-flight reachability check button ("Check Connection") that triggers `ConnectivityMonitor.checkReachability()`. Zero continuous polling.
  - Use `OnlineOnlyButton` for online-required actions to show a subtle cloud-off badge when offline while retaining tap feedback.
- **Zero-Polling Event-Driven Monitor (`ConnectivityMonitor`):**
  - Listens to one network interface stream. Debounces interface switches (300ms).
  - Transitions to offline immediately on interface loss without HTTP requests.
  - Verifies reachability via `BackendHealthChecker` against `GET /api/health/ready/`, verifying HTTP 200, valid JSON, and `{"status": "ok"}` content (detects captive portals returning HTML).
  - Zero periodic polling when online. Limited exponential backoff (5s, 10s, 20s, 30s max) with ±15% random jitter when network interface is active but server is unreachable.
  - Application lifecycle-aware: pauses retries when app is hidden or backgrounded.
- **Reactive Drift Local-First Reads:**
  - All screens and providers must observe Drift SQLite streams (`watchEvents()`, `watchVenues()`, `watchDirectoryGuests()`, `watchSyncMetadata()`).
  - Cached screens display `SyncFreshnessSubtitle` showing relative update time ("Updated 5m ago") derived from SQLite metadata.



