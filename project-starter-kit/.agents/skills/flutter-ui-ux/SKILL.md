---
name: flutter-ui-ux
description: "Premium event-management UI/UX for Organizer and Gate Staff: design system usage, AdaptiveTheme tokens, screen states, responsive layout, RTL. Use when building or reviewing screens and widgets."
---

# Skill: Flutter UI/UX

## Purpose

Create the GuestFlow mobile experience with a premium event-management UX.

---

## Design Principles

GuestFlow should communicate:

- Trust
- Elegance
- Speed
- Simplicity

---

## Widget Reuse Protocol (MANDATORY)

Before creating any UI widget, card, button, dialog frame, or control:
1. **Always inspect `lib/src/core/widgets/` first.**
2. **Reuse existing widgets** (`ElevatedFieldCard`, `AppButton`, `RoleGate`, `AppToast`, `AppTextField`, `AppProgressBar`, `AppSegmentedControl`, `AppPullToRefresh`, `AppEmptyState`, etc.).
3. **Do not create duplicate widgets** with minor cosmetic differences; extend or configure existing widgets instead.
4. Adhere to the Facebook Dark Mode theme tokens (`#18191A`, `#242526`, `#3A3B3C`, `#3E4042`, `#8B6BF7`).
5. **Pull-to-Refresh Standard (Facebook Style):** Never use static refresh buttons in AppBars. Always wrap screens in `AppPullToRefresh` to provide natural drag-down-to-refresh with haptic feedback.
6. **Zero-State Onboarding Standard:** Never show dead-end empty states. Always use `AppEmptyState` with an actionable Call-To-Action button (e.g. "Create First Event") that opens the creation flow directly. Ensure pull-to-refresh remains functional even on empty states.

---

## AdaptiveTheme & Design Token Architecture (MANDATORY)

### 1. Zero `isDark` Conditionals in Widgets
- **NEVER use `final isDark = Theme.of(context).brightness == Brightness.dark;` or `isDark ? Color(...) : Color(...)` inside build methods, screens, or reusable widgets.**
- Branching on brightness in widgets is a severe performance and maintainability anti-pattern:
  - It triggers unnecessary recalculations and rebuild overhead in list views.
  - It scatters hardcoded hex colors across files instead of centralizing them in theme tokens.
  - It bypasses Flutter's Material 3 theme resolution.

### 2. Universal `context.colors` Consumption
- The entire application is powered by `adaptive_theme` (configured via `AppTheme.buildLightTheme()` and `AppTheme.buildDarkTheme()`).
- All colors MUST be consumed through `context.colors.*` (`AppColorsExtension`):
  - Surfaces: `context.colors.surface`, `context.colors.surfaceRaised`, `context.colors.surfaceSunken`, `context.colors.background`
  - Text: `context.colors.textPrimary`, `context.colors.textSecondary`, `context.colors.textDisabled`, `context.colors.textOnAccent`
  - Borders: `context.colors.border`, `context.colors.borderStrong`
  - Accents & Status: `context.colors.accent`, `context.colors.accentContainer`, `context.colors.success`, `context.colors.warning`, `context.colors.danger`, `context.colors.venueAccent`
- When the user toggles dark mode, `AdaptiveTheme` smoothly swaps the root `ThemeData`, and Flutter's inherited widget mechanism automatically delivers the updated tokens to all child widgets with zero per-widget conditional logic.

### 3. Centralized Theme Switching
- All theme switching (Light / Dark / System) MUST go through `ThemeModeController` (`lib/src/core/theme/theme_mode_controller.dart`), which cleanly interfaces with `AdaptiveTheme.of(context)`. Never import `package:adaptive_theme` directly into feature screens.




---

## Organizer UX

Focus on:

- Dashboard overview
- Events
- Guests
- Tables
- Invitations
- Attendance

---

## Gate Staff UX

Focus on:

- Event readiness
- Scanner
- Fast validation
- Clear result
- Offline status
- Synchronization

---

## Scanner Result

Provide distinct states:

VALID
ALREADY_USED
INVALID
WRONG_EVENT
OFFLINE_SUCCESS
SYNC_PENDING

---

## UX States

Every data-driven screen should consider:

Loading
Success
Empty
Error
Offline

---

## Responsive Layout

Do not rely on fixed dimensions.

Use:

- LayoutBuilder
- MediaQuery where appropriate
- Flexible
- Expanded
- Slivers where useful

---

## RTL vs LTR UX/UI Standards (MANDATORY)

All UI must fully support Arabic (RTL) and English (LTR) seamlessly.

### 1. Header & Back Navigation Button Placement
- **In RTL (Arabic):** The natural eye starting point is the **top-right corner**. Back navigation buttons MUST always be placed at the **top-right** (standard `AppBar.leading` in RTL).
- **In LTR (English):** The natural eye starting point is the **top-left corner**. Back navigation buttons MUST always be placed at the **top-left** (standard `AppBar.leading` in LTR).

### 2. Back Navigation Chevron Direction
- **In RTL (Arabic):** Navigating "back" conceptually returns backwards toward the right. Therefore, the back chevron MUST point to the **RIGHT** (`>` via `Icons.arrow_forward_ios_rounded`). Never point left (`<`) for back navigation in Arabic.
- **In LTR (English):** Navigating "back" conceptually returns backwards toward the left. Therefore, the back chevron MUST point to the **LEFT** (`<` via `Icons.arrow_back_ios_new_rounded`).
- **Trailing List Tile Forward Arrows:** Conversely, forward drill-down chevrons (such as in settings or menu tiles) point in the reading direction: to the **left** (`Icons.chevron_left_rounded`) in RTL, and to the **right** (`Icons.chevron_right_rounded`) in LTR.

### 3. Universal Back Button Reuse (`AppBackButton`)
- **Always use `AppBackButton`** across all screens in the application.
- Never write ad-hoc `IconButton(icon: Icon(Icons.arrow_back))` or manually disable RTL flipping with flags like `flipInRtl: false`.
- `AppBackButton` encapsulates:
  - Theme-adaptive 38px circular container (`#26262B` in dark mode, `#F1F3F5` in light mode).
  - Centered 16px chevron pointing `>` in RTL and `<` in LTR.
  - Safe `Navigator.canPop()` guard and localized accessibility tooltip.

### 4. Floating Action Button (FAB) Placement Standard
- For primary tabs (`DashboardView`, `EventsView`, `GuestsView`), the FAB must be positioned with consistent elevation right above the bottom navigation bar.
- Use `floatingActionButtonLocation: const AlwaysRightFloatFabLocation(offsetY: 70)`.
- Never use arbitrary `bottomInset + 88.0` in Stack bodies that cause the button to float excessively high up in the middle of the screen.
- Set list bottom padding to `120` so list items can cleanly scroll completely above the navbar and FAB.
