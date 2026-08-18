# GuestFlow v1 — Product Requirements Document (PRD)

## Event Management & Digital Invitation SaaS Platform

**Product:** GuestFlow
**Version:** v1
**Status:** Backend-Focused Product Specification

---

# 1. Product Overview

GuestFlow v1 is a cloud-based SaaS platform designed to provide event planners, event management companies, and wedding/event venues with a complete solution for managing the event lifecycle.

The platform covers the complete workflow from event creation and guest management to digital invitations, RSVP, QR-based guest check-in, and live attendance monitoring.

The system consists of:

* Web application
* Guest RSVP web portal
* Mobile application
* Backend API
* Central database
* Background processing services

The v1 release focuses on providing a reliable and scalable backend capable of supporting multiple customers and multiple events.

---

# 2. User Roles & Permissions

## 2.1 Platform Super Admin

**Responsibility:** Platform owner and system administrator.

**Platforms:**

* Web
* Mobile, where required

**Main capabilities:**

* Manage SaaS customers
* Manage organizer accounts
* Manage subscriptions and plans
* Review subscription/payment requests
* Monitor the overall platform
* Manage platform-level configuration
* Access system-level reports and audit information

---

## 2.2 Event Organizer

**Responsibility:** Customer who manages events.

**Platforms:**

* Web
* Mobile

**Main capabilities:**

* Create and manage events
* Configure event venue information
* Manage guests
* Import guest lists
* Manage tables
* Assign guests to tables
* Send invitations
* Manage RSVP status
* View attendance statistics
* Create and manage gate staff accounts
* Assign gate staff to events

---

## 2.3 Gate Check-in Staff

**Responsibility:** Staff responsible for checking guests in at the event entrance.

**Platform:**

* Mobile application

**Main capabilities:**

* Sign in using an account created by the organizer
* Access assigned events
* Synchronize event and guest data
* Scan guest QR codes
* Validate guest tickets
* Confirm guest check-in
* Record accompanying guests
* Work offline
* Synchronize check-in records when connectivity is restored

Gate staff must not have access to organizer-level administration or unrelated events.

---

# 3. End-to-End Event Workflow

```text
[1. Create Event & Venue]
          ↓
[2. Manage Guests & Tables]
          ↓
[3. Send Invitations]
          ↓
[4. Guest RSVP]
          ↓
[5. Digital QR Invitation]
          ↓
[6. Event Check-in]
          ↓
[7. Attendance Synchronization]
          ↓
[8. Live Attendance Dashboard]
```

## Step 1 — Event Creation

The organizer creates an event and provides:

* Event name
* Description
* Event date
* Event time
* Venue name
* Venue/location information

---

## Step 2 — Guest & Table Management

The organizer can:

* Add individual guests
* Import guest lists
* Search guests
* Filter guests
* Update guest information
* Define the number of allowed companions
* Create tables
* Define table capacity
* Assign guests to tables

The backend must ensure that a guest cannot be assigned to a table belonging to another event.

---

## Step 3 — Invitation Sending

The organizer can send personalized invitations through WhatsApp.

Each invitation may contain:

* Guest name
* Event information
* RSVP URL
* Unique invitation/token
* Relevant event information

Large invitation operations must be processed asynchronously through the background task system.

---

## Step 4 — Guest RSVP

The guest opens the RSVP URL without creating an account.

The guest can:

* Accept the invitation
* Decline the invitation

When the guest accepts:

* The RSVP status is updated.
* A digital invitation/ticket becomes available.
* A unique QR code is associated with the guest.
* The assigned table is displayed.

---

## Step 5 — Digital QR Invitation

The guest receives a digital invitation containing a unique QR code.

The QR code must be securely associated with the guest/event invitation.

The backend must validate the QR token during check-in.

The system must prevent unauthorized reuse or manipulation of QR tokens.

---

# 4. Functional Requirements

## 4.1 Web Administration Dashboard

The web application will provide organizers with:

### Account Management

* Account/profile management
* Organizer information
* Gate staff management

### Event Management

* Create events
* Update events
* View events
* Manage event status
* Configure venue information

### Guest Management

* Create guests
* Import guests
* Search guests
* Filter guests
* Update guests
* Manage RSVP status
* Assign tables

### Table Management

* Create tables
* Configure table capacity
* Assign guests
* View table occupancy

### Invitation Management

* Generate invitations
* Send invitations
* Track invitation status
* Track RSVP status

### Attendance

* View total guests
* View confirmed guests
* View checked-in guests
* View remaining guests
* View table occupancy

---

# 5. Guest RSVP Portal

The guest portal must be accessible directly through an invitation URL.

The guest does not need to create an account.

The portal must provide:

* Event information
* Guest identification
* RSVP acceptance
* RSVP decline
* Digital invitation
* QR code
* Assigned table information

The invitation URL must use a secure, non-guessable token.

---

# 6. Mobile Check-in Application

The mobile application will be built using Flutter.

## 6.1 Authentication

The application must provide authentication for:

* Event Organizers
* Gate Check-in Staff

After authentication, the backend determines the user's role and authorized resources.

Gate staff must only access events assigned to them.

---

## 6.2 QR Check-in

The scanner must:

1. Read the QR code.
2. Identify the invitation/ticket.
3. Validate the token.
4. Verify the event.
5. Verify ticket status.
6. Verify whether the guest has already checked in.
7. Return the guest information.
8. Record the check-in.

The response should include relevant information such as:

* Guest name
* Table number
* Allowed companions
* Previously checked-in companions
* Ticket/check-in status

---

# 7. Duplicate Check-in Prevention

The backend must prevent the same ticket from being successfully checked in multiple times.

This is a critical business rule.

The check-in operation must be designed to remain safe under concurrent requests.

For example, two gate devices attempting to check in the same guest at almost the same time must not create two successful check-ins.

This must be enforced at the backend/database level and not only by the mobile application.

---

# 8. Offline-First Check-in

Gate staff must be able to continue checking guests in when internet connectivity is unavailable.

The mobile application will maintain local event/guest data using SQLite.

Offline check-in records must later synchronize with the backend.

The synchronization mechanism must handle:

* Offline check-ins
* Retry after connection failure
* Duplicate synchronization attempts
* Conflicting check-ins
* Server acknowledgement
* Failed synchronization
* Synchronization status

The backend must treat synchronization requests as idempotent whenever possible.

---

# 9. Live Attendance Dashboard

The platform should provide attendance statistics including:

* Total invited guests
* Confirmed guests
* Declined guests
* Checked-in guests
* Remaining guests
* Companion counts
* Table occupancy
* Attendance percentage

The backend should provide APIs suitable for near-real-time dashboard updates.

---

# 10. SaaS Subscription & Billing

GuestFlow is a SaaS platform.

Organizers can select subscription plans.

Initial subscription periods:

* Weekly
* Monthly
* 6 Months
* Yearly

The platform must support manual payment verification through uploaded bank-transfer receipts.

The subscription workflow is:

```text
Organizer selects plan
        ↓
Payment information submitted
        ↓
Payment receipt uploaded
        ↓
Platform Admin reviews payment
        ↓
Payment approved/rejected
        ↓
Subscription activated
```

The backend must maintain the subscription state and payment verification history.

---

# 11. Backend Technology Stack

## Backend

* Python
* Django
* Django REST Framework

## Database

* PostgreSQL

## Authentication

* JWT-based authentication

## Background Processing

* Celery
* RabbitMQ

Background processing will be used for operations such as:

* WhatsApp invitation sending
* Bulk operations
* Notifications
* Future asynchronous workloads

## Mobile Local Database

* SQLite

## Web Frontend

* Next.js
* Tailwind CSS

## Mobile

* Flutter
* Android
* iOS

## Infrastructure

* Docker
* Docker Compose

---

# 12. Backend Core Domains

The backend should be organized around clear business domains.

Initial domains include:

* Authentication
* Users
* Roles & Permissions
* Organizations / Tenants
* Subscriptions
* Payments
* Events
* Venues
* Tables
* Guests
* Invitations
* RSVP
* QR Tickets
* Check-in
* Gate Staff
* Notifications
* Background Tasks
* Audit Logs
* Synchronization

---

# 13. Backend Data Integrity Requirements

The backend must enforce important business rules at the server/database level.

Examples:

* A guest belongs to an event.
* A table belongs to an event.
* A guest can only be assigned to a table from the same event.
* A gate staff member can only access assigned events.
* A check-in belongs to a valid guest and event.
* A QR ticket must be associated with the correct invitation/event.
* A ticket cannot be successfully checked in twice.
* Tenant-owned data must not be accessible by another tenant.
* Important state transitions must be validated by the backend.

---

# 14. Security Requirements

The backend must provide:

* Secure authentication
* Role-based authorization
* Tenant isolation
* Object-level access control
* Secure invitation tokens
* Secure QR tokens
* Input validation
* Rate limiting where appropriate
* Secure file uploads
* Secure password handling
* Protection of secrets
* Appropriate API error handling
* Audit logging for sensitive operations

The frontend must never be considered a security boundary.

All authorization decisions must be enforced by the backend.

---

# 15. API Requirements

The backend will expose REST APIs for:

* Authentication
* Users
* Organizations
* Subscriptions
* Payments
* Events
* Guests
* Tables
* Invitations
* RSVP
* Check-in
* Synchronization
* Dashboard statistics

The API must use explicit versioning, for example:

```text
/api/v1/
```

API documentation must remain synchronized with the actual implementation.

The project should maintain:

```text
docs/openapi.yaml
docs/API_DOCUMENTATION.md
docs/API_CHANGELOG.md
```

Any API change must update the API documentation in the same development change.

---

# 16. Non-Functional Requirements

The backend should be designed for:

### Reliability

The system must remain reliable during high-traffic event periods.

### Scalability

The architecture should allow additional application servers and workers to be added as usage increases.

### Performance

Common API operations should remain responsive under normal expected load.

### Security

Tenant data and user data must be isolated and protected.

### Maintainability

The backend should use modular Django applications, clear business logic, automated tests, and consistent API conventions.

### Observability

The backend should provide sufficient logging and monitoring to diagnose:

* API errors
* authentication failures
* background task failures
* synchronization failures
* check-in failures
* external service failures

---

# 17. Backend Development Definition of Done

A backend feature is considered complete only when:

1. Database models are implemented.
2. Migrations are created and tested.
3. Business rules are implemented.
4. Authentication/authorization is implemented.
5. APIs are implemented.
6. Validation is implemented.
7. Automated tests are added.
8. OpenAPI documentation is updated.
9. `API_DOCUMENTATION.md` is updated.
10. Relevant background tasks are implemented.
11. Logging/observability is considered.
12. Tenant isolation is verified where applicable.
13. No known critical security issue remains.

---

# 18. Project Source of Truth

The project documentation should be organized as follows:

```text
docs/
├── PRODUCT_OVERVIEW.md
├── PRD.md
├── BACKEND_ARCHITECTURE.md
├── API_DOCUMENTATION.md
├── openapi.yaml
└── API_CHANGELOG.md
```

### Product Overview

Defines what GuestFlow is.

### PRD

Defines what the product must do.

### Backend Architecture

Defines how the backend is designed and implemented.

### OpenAPI

Defines the machine-readable API contract.

### API Documentation

Provides human-readable API documentation.

### API Changelog

Records API contract changes.
