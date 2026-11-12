# Provider-Agnostic Integration Architecture Rule

When integrating any external API, communication provider (WhatsApp, SMS, Email), payment gateway, cloud service, or third-party storage across backend (Django / Celery) or mobile (Flutter), **ALWAYS adhere to the Provider-Agnostic Integration Architecture**:

## 1. Core Mandates
1. **Application-Owned Ports (Interfaces):**
   - The application domain and business services must define their own abstract contracts (Ports) and DTOs.
   - Domain logic and business services must NEVER import or depend on provider-specific SDKs, classes, or data structures.
2. **Interchangeable Adapters:**
   - All third-party communication, SDK calls, authentication, payload mapping, and error translation must reside strictly inside provider adapters implementing the port.
   - Switching or adding a provider must be accomplished via configuration / factory selection without rewriting business logic, API endpoints, or database models.
3. **Asynchronous Execution by Default:**
   - External communication, notification dispatch, and third-party API calls must execute asynchronously in background Celery tasks with dedicated queues (`notifications`, `whatsapp`, `payments`, etc.).
   - Tasks must be idempotent and use exponential backoff with jitter. Never block user-facing HTTP requests.
4. **Reliability & Outbox Pattern:**
   - For critical state changes, use the Transactional Outbox Pattern to guarantee consistency between database updates and task publication.
   - Distinguish transient errors (network timeouts, 502/503/429) from permanent errors (400, 401, 404, 422). Do not retry permanent errors indefinitely.
5. **Webhook Isolation:**
   - Provider webhooks must be verified cryptographically, parsed into standardized internal event DTOs by the provider adapter, and processed asynchronously.
   - Provider-specific payloads must never leak into domain models or business services.
6. **Strict Tenant Isolation:**
   - Every operational integration record, Celery task, and outbox item must enforce tenant scoping.
7. **Security & Zero Hardcoded Secrets:**
   - Never hardcode API keys, secrets, or tokens in source code. Use environment variables / secrets managers.

