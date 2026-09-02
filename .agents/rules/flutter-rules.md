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
