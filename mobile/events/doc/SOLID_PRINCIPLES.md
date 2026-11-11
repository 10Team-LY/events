# SOLID Design Principles in GuestFlow

This document establishes the SOLID design principles required across the GuestFlow platform (Flutter Mobile, Django Backend, and Web Frontend).

---

## 1. S — Single-Responsibility Principle (SRP)
> **Definition:** A class, module, or function should have only one reason to change, meaning it should perform only a single job or purpose.

### Implementation Standards
- **Flutter Mobile:**
  - **UI / Presentation:** Flutter widgets must focus exclusively on rendering UI and dispatching user interactions. Avoid placing business logic, network requests, or database queries inside widgets or `State.initState()`/`build()`.
  - **State Management:** Blocs, Cubits, and ValueNotifiers handle UI state transitions and delegate data fetching/mutations to Use Cases or Repositories.
  - **Data Layer:** Keep DataSources responsible strictly for raw I/O (REST API, SQLite, Hive, SecureStorage). Repositories handle coordination and caching.
- **Django Backend:**
  - **Views & ViewSets:** Views handle HTTP request validation, status codes, and serialization orchestration.
  - **Services / Business Layer:** Complex domain business rules (e.g. ticket validation, QR token invalidation, role checks) live in dedicated service functions or service classes, not inside `views.py`.
  - **Serializers:** Handle data formatting, input parsing, and field-level validation.

---

## 2. O — Open/Closed Principle (OCP)
> **Definition:** Software entities should be open for extension, but closed for modification. You can add new functionality without altering existing tested code.

### Implementation Standards
- Avoid massive `switch` statements or conditional branching chains when introducing new payment gateways, notification channels, or ticket types.
- Define abstract base classes or interfaces (e.g., `NotificationSender`, `CheckInStrategy`, `ExportFormatProvider`).
- Add new features by creating new concrete classes implementing the existing interface rather than modifying tested core classes.

---

## 3. L — Liskov Substitution Principle (LSP)
> **Definition:** Objects of a superclass should be replaceable with objects of its subclasses without breaking the correctness or behavior of the program.

### Implementation Standards
- Any subclass or implementation of an interface must fulfill the full behavioral contract of the base class.
- Subclasses must not throw unexpected `UnimplementedError` / `NotImplementedError` for methods declared in the interface.
- Mock repositories, local offline cache repositories, and remote network repositories must be completely interchangeable without caller-side conditional type checks (`is RemoteRepo`).

---

## 4. I — Interface Segregation Principle (ISP)
> **Definition:** Clients should not be forced to depend on methods or interfaces they do not use; multiple small, specific interfaces are better than one large, general-purpose interface.

### Implementation Standards
- Avoid "fat" or "god" interfaces with dozens of unrelated methods.
- Deconstruct wide service contracts into cohesive, client-specific interfaces (e.g., separate `GuestReader` from `GuestWriter`, or `AuthTokenProvider` from `UserProfileManager`).
- Consumers should only depend on the interface methods they actually require.

---

## 5. D — Dependency Inversion Principle (DIP)
> **Definition:** High-level modules should not depend on low-level modules; both should depend on abstractions (such as interfaces) rather than concrete implementations.

### Implementation Standards
- High-level business logic (Blocs, Use Cases, Application Services) must depend on abstract interfaces (e.g., `EventRepository`, `ApiClient`), never directly on concrete third-party libraries (e.g., `Dio`, `http`, `SharedPreferences`, `sqflite`).
- Inject all dependencies using constructor injection and service locators / dependency injection containers (e.g., `get_it`, `Provider`).
- Low-level adapters implement the high-level abstract interfaces.
