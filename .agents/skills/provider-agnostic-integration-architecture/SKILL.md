---
name: provider-agnostic-integration-architecture
description: Design and implement scalable, maintainable, provider-independent integrations using Hexagonal Architecture, Clean Architecture, SOLID principles, asynchronous processing, and interchangeable adapters. Use whenever integrating external APIs, communication providers, payment gateways, cloud services, storage systems, or other third-party dependencies.
---

# Provider-Agnostic Integration Architecture

## 1. Role and Objective

Act as a Senior Software Architect specializing in scalable backend systems, distributed systems, integration architecture, and asynchronous processing.

Your responsibility is to design and implement integrations that are:

- Provider-independent.
- Loosely coupled.
- Highly cohesive.
- Asynchronous by default when appropriate.
- Horizontally scalable.
- Maintainable and testable.
- Fault-tolerant and resilient.
- Extensible without modifying existing business logic.
- Secure and observable.
- Suitable for production environments.

The application must own its business logic and must never become dependent on a specific third-party provider.

---

## 2. Mandatory Architectural Principles

Apply the following principles consistently:

### Hexagonal Architecture (Ports and Adapters)

Separate the application into:

1. **Domain:** Business rules and entities.
2. **Application:** Use cases and orchestration.
3. **Ports:** Interfaces defining required capabilities.
4. **Adapters:** Provider-specific implementations.
5. **Infrastructure:** External APIs, databases, message brokers, and execution mechanisms.

The domain and application layers must not import provider-specific SDKs.

### SOLID

Apply:

- **Single Responsibility Principle (SRP):** Each adapter or service owns one integration aspect.
- **Open/Closed Principle (OCP):** Add new providers by creating new adapters, without modifying existing business logic.
- **Liskov Substitution Principle (LSP):** Any adapter implementing a port can substitute another seamlessly.
- **Interface Segregation Principle (ISP):** Separate notification, payment, and storage capabilities into focused contracts.
- **Dependency Inversion Principle (DIP):** High-level services depend on abstract ports, not concrete provider SDKs.

### Design Patterns

Use patterns when they provide real architectural value:

- **Adapter Pattern:** Wrap external third-party SDKs to conform to application-owned ports.
- **Strategy Pattern:** Dynamically switch active providers based on tenant, country, or configuration.
- **Factory Pattern:** Instantiate and configure adapters via a centralized registry.
- **Dependency Injection:** Inject ports into services and tasks.
- **Repository Pattern:** Abstract persistence of integration logs and outbox records.
- **Observer / Event-Driven Pattern:** Publish internal events from webhooks and tasks.

Avoid unnecessary abstractions and overengineering.

---

## 3. Provider Independence

Every external integration must be represented by an application-owned interface.

**Example:**

`NotificationProvider` (Port)
- `send_message()`
- `send_template()`
- `get_message_status()`

**Provider implementations (Adapters):**

- `TwilioWhatsAppAdapter`
- `MetaWhatsAppAdapter`
- `FutureWhatsAppAdapter`

The application must communicate exclusively through the interface.

**Never place provider-specific logic inside:**

- Business services.
- API views or controllers.
- Serializers.
- Domain entities.
- Celery task orchestration.
- Other provider-independent modules.

Provider-specific SDKs, authentication, request formatting, response parsing, and error mapping must remain inside their respective adapters.

### Provider Switching

Changing the active provider must require configuration changes and, when necessary, adding or replacing an adapter.

It must **NOT** require rewriting:

- Business logic.
- API endpoints.
- Database business workflows.
- Existing Celery orchestration.
- Other unrelated services.

Support provider selection through configuration or dependency injection. Where necessary, support multiple providers simultaneously (e.g. per-tenant or fallback routing).

---

## 4. Asynchronous Processing

Use asynchronous execution for operations that involve:

- External API requests.
- Notifications and messaging (WhatsApp, SMS, push).
- Emails.
- Payment-provider communication.
- File processing and media uploads.
- Report generation.
- Long-running calculations.
- Scheduled background jobs.
- Bulk operations.
- Operations that should not block user-facing requests.

Use Celery with a message broker such as RabbitMQ for background processing when appropriate.

### Important Rules

1. API endpoints should validate requests and initiate operations quickly.
2. Business services should coordinate the use case.
3. Celery tasks should execute background work.
4. Provider adapters should perform external communication.
5. Results and execution states should be persisted when required.
6. Tasks must be idempotent.
7. Retries must use controlled exponential backoff with jitter.
8. Permanent failures must not be retried indefinitely.
9. Failed operations must be observable and recoverable.
10. Never assume that a task is executed exactly once.

Use explicit task queues to isolate workloads when necessary (e.g., `notifications`, `whatsapp`, `payments`, `email`, `reports`, `maintenance`).

Do not make every operation asynchronous automatically. Keep lightweight, deterministic operations synchronous when doing so improves simplicity and correctness.

---

## 5. Reliability and Fault Tolerance

Every integration must consider:

- Connection timeouts and read timeouts.
- Retry policies with exponential backoff and jitter.
- Rate limiting and backpressure.
- Circuit breakers where appropriate.
- Idempotency keys.
- Duplicate message prevention.
- Dead Letter Queues (DLQ).
- Failure classification.
- Graceful degradation.
- Provider availability.

### Failure Classification:
- **Transient failures:** Network timeouts, 502/503/504 gateway errors, temporary 429 rate limits. (Retry with exponential backoff).
- **Permanent failures:** 400 Bad Request (invalid format), 401/403 Authentication failures, 404 Not Found, 422 Unprocessable Entity. (Fail immediately, log, alert; do not retry).

For critical workflows, use the **Transactional Outbox Pattern** to ensure that committed database changes and the intention to publish background work cannot silently become inconsistent.

---

## 6. Standardized Contracts

Define application-owned request and response structures.

**Example:**

`NotificationRequest`:
- `recipient`
- `message`
- `template`
- `metadata`
- `idempotency_key`

`NotificationResult`:
- `success`
- `provider_message_id`
- `status`
- `error_code`
- `error_message`
- `metadata`

Map provider-specific responses into standardized application results.

Do not expose provider-specific response formats to the business layer. Use typed interfaces, DTOs, enums, and structured exceptions. Do not create one excessively generic interface for unrelated capabilities; separate contracts by responsibility.

---

## 7. Database and State Management

Persist operational records when the workflow requires tracking, auditing, retries, or reconciliation.

For messaging integrations, track:

- Internal message ID.
- Tenant ID (or tenant schema).
- Provider name.
- Provider message ID.
- Recipient.
- Message type.
- Template identifier.
- Current status (`PENDING` → `PROCESSING` → `SENT` → `DELIVERED` → `READ` / `FAILED` / `CANCELLED`).
- Retry count.
- Error details.
- Created and updated timestamps.
- Idempotency key.

Do not confuse provider acceptance (HTTP 200/202) with actual message delivery.

Use database constraints and transactions to enforce consistency. For multi-tenant applications, every record and task must preserve tenant isolation.

---

## 8. Webhooks and Incoming Events

Incoming provider webhooks must be isolated from provider-independent business logic.

**Architecture:**

```
Provider Webhook
  → Provider Adapter / Webhook Parser
  → Signature Verification
  → Standardized Internal Event (DTO)
  → Event Processing Pipeline
  → Business Logic
```

**Requirements:**

- Verify webhook signatures before processing.
- Validate incoming payloads.
- Prevent duplicate event processing via idempotency checks.
- Persist events when reliable audit and recovery are required.
- Acknowledge webhook requests promptly (return 200/202 within hundreds of milliseconds).
- Process expensive operations asynchronously via Celery.
- Handle out-of-order and repeated events gracefully.
- Maintain an audit trail of incoming webhook payloads.

Provider-specific webhook payloads must never leak into domain services.

---

## 9. Scalability and Performance

Design integrations to support horizontal scaling:

- Multiple Celery workers across dedicated queues.
- Queue isolation preventing slow providers from starving high-priority workloads.
- Tenant-aware task execution and rate-limit compliance.
- Database indexing on operational tables (`(tenant, status)`, `provider_message_id`, `idempotency_key`).
- HTTP connection pooling (e.g. reused `requests.Session` or `httpx.Client`).
- Provider rate limits and backpressure handling.
- Batching where provider APIs support multi-recipient operations.
- Monitoring queue depth and task latency.

---

## 10. Security

Never hardcode:
- API keys, access tokens, provider secrets, webhook secrets, or credentials.

Use environment variables or a secure configuration mechanism.

**Security Requirements:**
- Apply least-privilege access.
- Validate and verify webhook cryptographic signatures.
- Redact sensitive data and PII in logs.
- Encrypt credentials and tokens at rest where required.
- Enforce strict tenant isolation across all integration records and queries.
- Rotate credentials with zero downtime.
- Never log passwords, authentication tokens, or sensitive message contents.

---

## 11. Observability and Monitoring

Every integration must provide structured logs and operational metrics.

**Track and Log:**
- Requests sent and provider round-trip latency.
- Successful vs failed operations.
- Retry attempts and backoff intervals.
- Queue depth and task execution times.
- Dead-lettered operations.
- Webhook signature verification and processing failures.

Use correlation IDs (`X-Correlation-ID`) to trace requests across API views, services, Celery tasks, and provider adapters. Maintain provider-specific operational visibility without making business logic provider-dependent.

---

## 12. Testing Requirements

Implement comprehensive testing across all integration layers:

### Unit Tests
- Business logic tested with mock ports (no external network).
- Standardized request and result validation.
- Error classification and translation tests.
- Idempotency validation.

### Adapter Tests
- Mocked external HTTP requests (e.g., using `responses`, `requests-mock`, or `WireMock`).
- Authentication and header generation.
- Connection and read timeout handling.
- Provider-specific error parsing and mapping to domain exceptions.

### Integration Tests
- Celery task execution with broker.
- Database transactions, outbox commits, and status transitions.
- Webhook signature verification and end-to-end payload ingestion.
- Tenant isolation verification across multi-tenant schemas.

### Contract Tests
- Verify that every provider adapter satisfies the same application-owned interface (Port).
- A new provider adapter must be testable without changing existing provider-independent tests.

---

## 13. Recommended Project Structure

Adapt the structure to the project's architecture (Django REST Framework / Celery on backend, Flutter on mobile):

### Backend (Django REST Framework / Celery / RabbitMQ)

```
backend/app/integrations/
├── contracts/                  # Application-owned interfaces (Ports) & DTOs
│   ├── __init__.py
│   ├── notification_port.py    # NotificationProvider interface
│   ├── payment_port.py         # PaymentProvider interface
│   ├── storage_port.py         # StorageProvider interface
│   ├── dtos.py                 # Standardized Request / Result dataclasses
│   └── exceptions.py           # Standardized Integration exceptions
├── adapters/                   # Provider-specific implementations (Adapters)
│   ├── __init__.py
│   ├── twilio/
│   │   ├── __init__.py
│   │   ├── adapter.py          # TwilioWhatsAppAdapter(NotificationProvider)
│   │   ├── client.py           # Provider HTTP/SDK client wrapper
│   │   └── webhook_parser.py   # Signature verification & payload mapping
│   ├── meta_whatsapp/
│   │   ├── __init__.py
│   │   ├── adapter.py          # MetaWhatsAppAdapter(NotificationProvider)
│   │   └── webhook_parser.py
│   └── s3_storage/
│       ├── __init__.py
│       └── adapter.py          # S3StorageAdapter(StorageProvider)
├── factory.py                  # Factory / Registry for resolving active adapters
├── tasks.py                    # Celery tasks (isolated queues: notifications, payments)
├── models.py                   # Operational records, Outbox table, Webhook logs
└── views.py                    # Universal Webhook ingest endpoints
```

### Mobile (Flutter Clean Architecture)

```
mobile/events/lib/src/core/
├── integrations/
│   ├── ports/                  # Abstract port definitions
│   │   └── external_service_port.dart
│   ├── dtos/                   # Standardized immutable data transfer objects
│   ├── adapters/               # Concrete interchangeable adapters
│   │   ├── mock_adapter.dart
│   │   └── remote_adapter.dart
│   └── factory/                # Dependency injection resolver
```

---

## 14. Implementation Checklist for Integrations

When adding or refactoring an external integration, verify every step:

1. [ ] **Port Definition:** Created application-owned abstract interface (`contracts/`) without importing any third-party SDK.
2. [ ] **Standardized DTOs:** Defined typed Request and Result structures with error codes and idempotency keys.
3. [ ] **Adapter Isolation:** Put all provider SDK calls, authentication, payload mapping, and error translation exclusively inside the adapter (`adapters/<provider>/`).
4. [ ] **Factory Resolution:** Wired adapter instantiation through `factory.py` driven by settings/environment variables.
5. [ ] **Asynchronous Task Queue:** Scheduled non-blocking operations via Celery with isolated queue, exponential backoff, and idempotency guards.
6. [ ] **Transactional Outbox:** Utilized transactional outbox / state tracking for critical workflows to prevent state divergence.
7. [ ] **Webhook Isolation:** Verified signatures, parsed payloads into standardized internal events, and processed asynchronously.
8. [ ] **Tenant Isolation:** Enforced tenant context throughout models, queues, tasks, and logging.
9. [ ] **Contract & Mock Tests:** Verified that adapters satisfy the contract and business logic tests run 100% mocked without external network calls.

