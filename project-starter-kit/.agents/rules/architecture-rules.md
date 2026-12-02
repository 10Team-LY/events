# GuestFlow Mobile — Architecture Rules

## Architecture

GuestFlow Mobile uses a feature-first architecture with Clean Architecture
principles.

Recommended structure:

lib/
├── app/
├── core/
└── features/

---

# Feature Structure

Each significant feature should follow:

features/
└── feature_name/
    ├── data/
    │   ├── datasources/
    │   ├── models/
    │   └── repositories/
    │
    ├── domain/
    │   ├── entities/
    │   ├── repositories/
    │   └── usecases/
    │
    └── presentation/
        ├── controllers/
        ├── providers/
        ├── screens/
        └── widgets/

Not every feature requires every directory.

Do not create empty architectural layers just for appearance.

---

# Dependency Direction

Preferred dependency direction:

Presentation
    ↓
Application / Use Cases
    ↓
Domain
    ↑
Data

The domain layer must not depend on Flutter UI,
Dio, SQLite, or other infrastructure implementation details.

---

# Repository Pattern

UI must not directly access:

- Dio
- SQLite
- SharedPreferences
- Secure Storage

Use abstractions.

Example:

UI
↓
Controller
↓
Use Case
↓
Repository
↓
Data Source

---

# Models

Separate API/database models from domain entities when necessary.

Do not expose infrastructure-specific models throughout the entire application.

---

# Business Logic

Business rules belong in:

- Domain
- Application
- Repository/use-case layers

Business logic must not be embedded inside:

- build()
- onPressed()
- onTap()
- scanner callbacks
- page widgets

---

# Navigation

Use GoRouter.

Navigation decisions based on:

- Authentication state
- User role
- Event authorization

must be centralized.

Do not duplicate role-routing logic across multiple screens.

---

# State

Use Riverpod.

Prefer:

- Provider
- FutureProvider
- StreamProvider
- Notifier
- AsyncNotifier

Choose the simplest appropriate provider.

Do not introduce state management libraries outside the approved architecture.

---

# Reuse

Before creating a widget:

1. Check whether an existing reusable component exists.
2. Check the design system.
3. Reuse before duplicating.

---

# Refactoring

Do not refactor unrelated code while implementing a feature.

Large refactors require a clear architectural reason.
