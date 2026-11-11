# SOLID Principles Rule

When building, refactoring, and maintaining applications across mobile (Flutter), backend (Django), and web, adhere strictly to the **SOLID principles**:

## 1. S — Single-Responsibility Principle (SRP)
- **Definition:** A class, module, or function should have only one reason to change, meaning it should perform only a single job or purpose.
- **Application:**
  - **Flutter/Mobile:** Separate UI presentation widgets from business logic (Bloc/Cubit/Notifier), repository calls, and data mapping. A widget should render state, not fetch data or validate auth tokens.
  - **Backend/Django:** Keep views/viewsets focused on HTTP request/response orchestration; extract business rules into service layers/selectors and validation into serializers.
  - **Models & Entities:** Domain entities should represent data models, not handle database queries, external network calls, or serialization formatting.

## 2. O — Open/Closed Principle (OCP)
- **Definition:** Software entities should be open for extension, but closed for modification. You can add new functionality without altering existing tested code.
- **Application:**
  - Use abstract classes, interfaces, strategy patterns, and polymorphism rather than modifying existing core classes with sprawling `if/else` or `switch` chains.
  - Add new features or behaviors via inheritance, composition, or middleware/plugins instead of mutating core established workflows.

## 3. L — Liskov Substitution Principle (LSP)
- **Definition:** Objects of a superclass should be replaceable with objects of its subclasses without breaking the correctness or behavior of the program.
- **Application:**
  - Derived classes and interface implementations must adhere to the contract of the base abstraction without throwing unexpected `NotImplementedError`, modifying pre-conditions, or weakening post-conditions.
  - For example, mock repositories or alternative storage drivers (e.g., SQLite vs Hive vs Remote) must seamlessly substitute one another without caller-side type checking or workarounds.

## 4. I — Interface Segregation Principle (ISP)
- **Definition:** Clients should not be forced to depend on methods or interfaces they do not use; multiple small, specific interfaces are better than one large, general-purpose interface.
- **Application:**
  - Break monolithic service contracts into targeted interfaces (e.g., `UserReader`, `UserWriter`, `AuthSessionManager` instead of a 30-method `IUserService`).
  - Consumers depend only on the narrow subset of operations they actually need.

## 5. D — Dependency Inversion Principle (DIP)
- **Definition:** High-level modules should not depend on low-level modules; both should depend on abstractions (such as interfaces) rather than concrete implementations.
- **Application:**
  - High-level business logic (Blocs, Use Cases, Django Services) must depend on abstract repository/gateway interfaces, never on concrete HTTP clients, database drivers, or third-party SDKs directly.
  - Inject dependencies via constructors or dependency injection containers (e.g., `get_it`, Provider, Django service containers).
