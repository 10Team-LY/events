---
name: solid-principles
description: Apply SOLID design principles (Single Responsibility, Open/Closed, Liskov Substitution, Interface Segregation, and Dependency Inversion) to mobile (Flutter), backend (Django REST), and web architecture and code.
---

# SOLID Principles in GuestFlow

When designing, implementing, reviewing, or refactoring code across the codebase, apply the following 5 SOLID principles:

## 1. S — Single-Responsibility Principle (SRP)
> *A class, module, or function should have only one reason to change, meaning it should perform only a single job or purpose.*

### Checklist:
- **Widgets:** Only concern themselves with layout, visual appearance, and user gesture dispatching. Never embed raw network calls, SQL queries, or complex business algorithms inside `build()`.
- **State Management (Bloc/Cubit/Notifier):** Coordinate state transitions and invoke use cases / services. Don't parse HTTP responses or manage SQLite tables directly.
- **Repositories & Data Sources:** Data sources strictly handle raw API / DB calls. Repositories handle data coordination and caching.
- **Backend (Django):** Keep views thin (handling HTTP status codes, request parsing, response formatting). Place domain business logic in services/selectors and data validation in serializers.

---

## 2. O — Open/Closed Principle (OCP)
> *Software entities should be open for extension, but closed for modification: you can add new functionality without altering existing tested code.*

### Checklist:
- Prefer composition, polymorphism, and strategy patterns over growing `switch` or `if-else` chains when supporting new variants, event types, or check-in methods.
- Define abstract base classes or interfaces for extensible features (e.g., `CheckInValidator`, `PaymentProvider`, `SyncStrategy`).
- Implement new behaviors by adding new classes that implement existing interfaces rather than modifying established core logic.

---

## 3. L — Liskov Substitution Principle (LSP)
> *Objects of a superclass should be replaceable with objects of its subclasses without breaking the correctness or behavior of the program.*

### Checklist:
- Subtypes must preserve all behavior, invariants, and guarantees promised by the base class / interface contract.
- Never override a method to do nothing, throw an unsupported exception, or radically alter expected return types or validation pre-conditions.
- Ensure test doubles (mocks/fakes) and local offline stores behave consistently with their remote production counterparts.

---

## 4. I — Interface Segregation Principle (ISP)
> *Clients should not be forced to depend on methods or interfaces they do not use; multiple small, specific interfaces are better than one large, general-purpose interface.*

### Checklist:
- Favor small, focused interfaces over large "god" interfaces.
- Separate read operations from write operations if callers only need one (e.g., `EventReader` vs `EventWriter` or `GuestCheckInService` vs `GuestAdminService`).
- Prevent widgets and services from taking dependencies on giant service classes when they only call a single helper method.

---

## 5. D — Dependency Inversion Principle (DIP)
> *High-level modules should not depend on low-level modules; both should depend on abstractions (such as interfaces) rather than concrete implementations.*

### Checklist:
- High-level business logic must depend on abstract contracts (interfaces/abstract classes), not concrete implementation classes (e.g., depend on `AuthRepository`, not `FirebaseAuthRepository` or `DjangoAuthClient`).
- Use dependency injection (via `get_it`, `Provider`, or constructor injection) to supply low-level implementations to high-level callers.
- Decouple third-party packages and external APIs behind adapters so third-party changes do not cascade into business domain logic.
