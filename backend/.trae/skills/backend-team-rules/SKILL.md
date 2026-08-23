---
name: "backend-team-rules"
description: "Defines engineering principles and team rules for the Event Planner & Check-in SaaS backend. Invoke when starting any backend work, setting up new features, or needing architectural guidance."
---

# Backend Team Rules

## Mission
Build the backend for the Event Planner & Check-in SaaS as a production-grade, secure, maintainable Django/DRF platform.

## Source of Truth
Before implementing backend behavior, inspect:
1. `Final PRD v2.0`
2. `Backend Build Roadmap v1.0`
3. Current source code
4. Current API/OpenAPI documentation

Do not invent product behavior when the source documents define it.

## Core Stack
- Python
- Django
- Django REST Framework
- PostgreSQL
- JWT authentication
- Celery
- RabbitMQ
- Docker / Docker Compose

## Required Engineering Principles
- Keep business logic maintainable and testable.
- Prefer explicit service/domain functions for complex business rules.
- Use database constraints and transactions where correctness matters.
- Enforce authentication and authorization on every protected endpoint.
- Never trust client-provided tenant/user ownership identifiers.
- Validate all external input.
- Avoid N+1 queries.
- Use pagination for collection endpoints.
- Use consistent error responses.
- Add tests for important business rules and API behavior.
- Never commit secrets.
- Keep environment-specific configuration outside source control.

## SaaS Requirements
Design for:
- multiple organizations/tenants
- tenant isolation
- role-based permissions
- subscription/plan expansion
- auditability
- background processing
- future horizontal scaling

## Event Check-in Requirements
The backend must support:
- events
- guests
- tables
- QR tokens
- RSVP
- check-in records
- gate staff
- synchronization from offline mobile clients
- duplicate check-in prevention
- live attendance statistics

## Change Rule
Every backend change must consider:
- database model impact
- API impact
- permission impact
- background task impact
- mobile/frontend impact
- documentation impact
- test impact
