# Workflow — API Integration

1. Read `doc/API_DOCUMENTS.md`.
2. Confirm endpoint and HTTP method.
3. Confirm request schema.
4. Confirm response schema.
5. Create/update API model.
6. Create remote datasource.
7. Update repository.
8. Add use case if needed.
9. Connect state/controller.
10. Map API errors.
11. Add tests.
12. Do not invent undocumented endpoints.
13. For third-party external integrations (WhatsApp, SMS, Email, Payment, Storage, Maps), ALWAYS follow `.agents/skills/provider-agnostic-integration-architecture/SKILL.md` (Hexagonal Architecture, abstract Ports, interchangeable Adapters, asynchronous Celery queues, Transactional Outbox, and webhook isolation).
