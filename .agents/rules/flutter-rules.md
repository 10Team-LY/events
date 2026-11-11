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

