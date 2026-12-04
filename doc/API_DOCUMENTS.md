# GuestFlow API Documentation

This document serves as the single source of truth for all REST API endpoints provided by the GuestFlow Backend.

---

## Base URLs & Authentication

- **Base URL:** `http://<host>:8000/`
- **Auth Header:** `Authorization: Bearer <access_token>` (JWT via SimpleJWT)
- **Tenant Header (Optional):** `X-Tenant-ID: <slug | schema_name>` (Use to bypass domain-based routing for testing or mobile apps)
- **Content-Type:** `application/json`

---

## 1. Authentication & Accounts API (`/api/accounts/`)

### 1.1 Login (Token Obtain)
- **Endpoints:**
  - `POST /api/public/accounts/login/` (Unified endpoint for Admin/Organizer/Staff - no `X-Tenant-ID` required)
- **Auth:** Public (`AllowAny`)
- **Description:** Authenticates user and returns JWT token pair along with basic user profile, normalized role, tenant slug, and allowed granular permissions.
- **Request Body:**
  ```json
  {
    "username": "organizer_user",
    "password": "secure_password"
  }
  ```
- **Response (200 OK) — Owner:**
  ```json
  {
    "access": "<jwt_access_token>",
    "refresh": "<jwt_refresh_token>",
    "role": "owner",
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
    "permissions": [
      "dashboard.read",
      "events.read",
      "events.write",
      "guests.read",
      "guests.write",
      "guests.export",
      "tasks.read",
      "tasks.write",
      "staff.read",
      "staff.manage",
      "analytics.read",
      "settings.read",
      "settings.write"
    ],
    "user_id": 1,
    "username": "organizer_user",
    "schema_name": "acme_corp"
  }
  ```
- **Response (200 OK) — Staff:**
  ```json
  {
    "access": "<jwt_access_token>",
    "refresh": "<jwt_refresh_token>",
    "role": "staff",
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
    "permissions": [
      "dashboard.read",
      "events.read",
      "guests.read",
      "guests.write",
      "tasks.read"
    ],
    "user_id": 42,
    "username": "sarah_staff",
    "schema_name": "acme_corp"
  }
  ```

---

### 1.1b Google OAuth 2.0 Sign-In (Organizers Only)
- **Endpoint:** `POST /api/public/accounts/google-login/`
- **Auth:** Public (`AllowAny`)
- **Description:** Authenticates an Organizer using a Google OAuth 2.0 ID Token. If the user does not exist, an Organizer workspace/tenant is automatically provisioned and activated. Strictly restricted to Organizers/Owners (Staff accounts are rejected with 403 Forbidden).
- **Request Body:**
  ```json
  {
    "id_token": "<google_oauth2_id_token>"
  }
  ```
- **Response (200 OK) — Existing or Newly Provisioned Organizer:**
  ```json
  {
    "access": "<jwt_access_token>",
    "refresh": "<jwt_refresh_token>",
    "role": "owner",
    "permissions": [
      "dashboard.read",
      "events.read",
      "events.write",
      "guests.read",
      "guests.write",
      "guests.export",
      "tasks.read",
      "tasks.write",
      "staff.read",
      "staff.manage",
      "analytics.read",
      "settings.read",
      "settings.write"
    ],
    "user_id": 1,
    "username": "organizer@gmail.com",
    "full_name": "Mahmoud Abu Qamar",
    "schema_name": "mahmoud_abu_qamar_12345678",
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
    "tenant_name": "مساحة عمل Mahmoud Abu Qamar",
    "must_change_password": false,
    "is_new_user": false
  }
  ```
- **Error Responses:**
  - `400 Bad Request`: Missing or invalid `id_token`.
  - `401 Unauthorized`: Google token verification failed or expired.
  - `403 Forbidden`: User account exists but has `staff` role (`{"detail": "تسجيل الدخول عبر Google متاح للمنظمين فقط. يرجى تسجيل الدخول برقم الهاتف وكلمة المرور.", "code": "organizer_only"}`).

---

### 1.2 Token Refresh

- **Endpoints:**
  - `POST /api/public/accounts/login/refresh/` (Platform Admin Only)
  - `POST /api/accounts/login/refresh/` (Organizer/Staff - requires `X-Tenant-ID` header or tenant domain)
- **Auth:** Public (`AllowAny`)
- **Request Body:**
  ```json
  {
    "refresh": "<jwt_refresh_token>"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "access": "<new_jwt_access_token>"
  }
  ```

---

### 1.3 User Profile & Permissions (`me`)
- **Endpoints:**
  - `GET /api/accounts/me/` (Tenant-scoped route)
  - `GET /api/public/accounts/me/` (Public domain route with tenant-scoped Bearer token)
  - `GET /api/accounts/users/me/` (Legacy route alias)
- **Auth:** Bearer `<access_token>` (tenant-scoped)
- **Description:** Provides refreshed permission, role, and tenant data when tokens are refreshed or when permissions change during an active session.
- **Response (200 OK):**
  ```json
  {
    "id": 42,
    "username": "sarah_staff",
    "email": "sarah@acme.com",
    "role": "staff",
    "default_role": "supervisor",
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
    "permissions": [
      "dashboard.read",
      "events.read",
      "events.write",
      "guests.read",
      "guests.write",
      "tasks.read",
      "tasks.write"
    ],
    "first_name": "Sarah",
    "last_name": "Connor",
    "phone_number": "+1234567890",
    "assignments": [
      {
        "id": 10,
        "event_id": 5,
        "event_title": "Grand Gala 2026",
        "role": "supervisor",
        "capabilities": [
          "create_events",
          "edit_own_events",
          "manage_event_guests",
          "manage_event_staff",
          "manage_event_tables",
          "manage_event_tasks",
          "view_event_reports",
          "scan_tickets",
          "manual_checkin",
          "view_guests",
          "view_phone_numbers",
          "edit_rsvp",
          "seat_guests",
          "complete_tasks"
        ],
        "gate_name": "Gate A",
        "shift_start": "2026-10-25T18:00:00Z",
        "shift_end": "2026-10-25T23:00:00Z",
        "instructions": "Lead gate operations and coordinate ushering"
      }
    ]
  }
  ```

---

### 1.4 Standard Permission Identifiers Reference

| Identifier | Scope | Owner | Staff Default |
|---|---|---|---|
| `dashboard.read` | View home metrics | Yes | Yes |
| `events.read` | View events list | Yes | Yes |
| `events.write` | Create / edit / delete events | Yes | No |
| `guests.read` | View guest list | Yes | Yes |
| `guests.write` | Check-in guests / modify details | Yes | Yes |
| `guests.export` | Export guest roster as CSV | Yes | No |
| `tasks.read` | View assigned duties | Yes | Yes |
| `tasks.write` | Create & assign tasks | Yes | No |
| `staff.read` | View staff roster | Yes | No |
| `staff.manage` | Invite / remove / assign staff roles | Yes | No |
| `analytics.read` | View event revenue & attendance stats | Yes | No |
| `settings.read` | View workspace settings | Yes | No |
| `settings.write` | Modify workspace configuration | Yes | No |

---

### 1.4 Users CRUD (`/api/accounts/users/`)
- **Endpoints:**
  - `GET /api/accounts/users/` (List users)
  - `POST /api/accounts/users/` (Create user - Organizer creating Staff account)
  - `GET /api/accounts/users/{id}/` (Retrieve user)
  - `PUT/PATCH /api/accounts/users/{id}/` (Update user)
  - `DELETE /api/accounts/users/{id}/` (Delete user)
- **Permissions:**
  - **Admin:** Can manage/view all users in schema.
  - **Organizer:** Can list/retrieve self and Staff accounts they created. Can create `role="staff"` accounts.
  - **Staff:** Can only view/manage own profile.
- **Create Staff Request Body (`POST /api/accounts/users/`):**
  ```json
  {
    "username": "gate_staff_1",
    "email": "staff1@example.com",
    "first_name": "Alex",
    "last_name": "Smith",
    "phone_number": "+1987654321",
    "role": "staff",
    "password": "staff_secure_password"
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "id": 2,
    "username": "gate_staff_1",
    "email": "staff1@example.com",
    "first_name": "Alex",
    "last_name": "Smith",
    "phone_number": "+1987654321",
    "role": "staff",
    "created_by": 1,
    "date_joined": "2026-08-18T13:00:00Z",
    "is_active": true
  }
  ```

---

## 2. Events & Gate Check-in API (`/api/events/`)

### 2.0 Venue (Hall) Management (`/api/events/venues/`)
- **Endpoints:**
  - `GET /api/events/venues/` (List venues; supports `?is_active=true|false`, `?city=<name>`, `?search=<text>`, and pagination)
  - `POST /api/events/venues/` (Create venue - Organizer/Owner)
  - `GET /api/events/venues/{id}/` (Retrieve venue)
  - `PUT/PATCH /api/events/venues/{id}/` (Update venue - Organizer/Owner)
  - `DELETE /api/events/venues/{id}/` (Delete venue - Organizer/Owner; blocked with `409 Conflict` (`venue_in_use`) if linked to any events)
  - `POST /api/events/venues/bulk-delete/` (Bulk delete venues - deletes unconstrained venues, returns `venue_in_use` error codes for venues linked to events)
  - `POST /api/events/venues/bulk-archive/` (Bulk update `is_active` status across multiple venues in a single query)
- **Permissions:**
  - **Organizer / Owner / Admin:** Full CRUD across all venues within the current tenant.
  - **Staff:** Read-only (`GET` only), strictly scoped to venues of events they are assigned to.
- **Create Venue Request Body (`POST /api/events/venues/`):**
  ```json
  {
    "name": "Grand Palace Ballroom",
    "description": "Luxury ballroom for conferences and gala dinners.",
    "address": "123 Royal Ave",
    "city": "Riyadh",
    "latitude": "24.713600",
    "longitude": "46.675300",
    "maps_url": "https://maps.google.com/?q=24.7136,46.6753",
    "capacity": 500,
    "contact_phone": "+966512345678",
    "is_active": true
  }
  ```
- **Response (201 Created / 200 OK):**
  ```json
  {
    "id": 1,
    "name": "Grand Palace Ballroom",
    "description": "Luxury ballroom for conferences and gala dinners.",
    "address": "123 Royal Ave",
    "city": "Riyadh",
    "latitude": "24.713600",
    "longitude": "46.675300",
    "maps_url": "https://maps.google.com/?q=24.7136,46.6753",
    "capacity": 500,
    "contact_phone": "+966512345678",
    "is_active": true,
    "events_count": 2,
    "has_location": true,
    "event_state": "live",
    "events_summary": {
      "upcoming_count": 1,
      "live_count": 1,
      "total_count": 2,
      "next_event_at": "2026-11-10T18:00:00Z"
    },
    "created_at": "2026-10-25T15:00:00Z",
    "updated_at": "2026-10-25T15:00:00Z"
  }
  ```

---

- **Delete Venue Conflict Response (409 Conflict):**
  - If a venue has 1 or more associated events, deletion is rejected to protect data integrity.
  ```json
  {
    "code": "venue_in_use",
    "detail": "Cannot delete venue because it is linked to 3 event(s). Archive it instead.",
    "events_count": 3
  }
  ```

---

#### 2.0.0.1 Bulk Delete Venues (`POST /api/events/venues/bulk-delete/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Deletes multiple venues in a single transaction. Validates IDs via `validate_bulk_ids` ($\le 500$). Venues linked to events are protected and returned in the `failed` array with code `venue_in_use`. Returns a mutation envelope with `deleted.venues`.
- **Request Body:**
  ```json
  {
    "ids": [1, 2, 3]
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "deleted_count": 2,
      "deleted_ids": [1, 2],
      "failed_count": 1,
      "failed": [
        {
          "id": 3,
          "reason": "Cannot delete venue linked to events.",
          "code": "venue_in_use"
        }
      ]
    },
    "deleted": {
      "venues": [1, 2]
    }
  }
  ```

#### 2.0.0.2 Bulk Archive Venues (`POST /api/events/venues/bulk-archive/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Toggles `is_active` status across multiple venues in a single database update query.
- **Request Body:**
  ```json
  {
    "ids": [1, 2],
    "is_active": false
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "updated_count": 2,
      "is_active": false
    },
    "changes": {
      "venues": [
        { "id": 1, "is_active": false },
        { "id": 2, "is_active": false }
      ]
    }
  }
  ```

---

### 2.0.1 Venues GeoJSON Map Layer (`GET /api/events/venues/map/`)
- **Auth:** Authenticated
- **Permissions:** 
  - Organizer / Owner: All active venues within current tenant.
  - Staff: Only active venues for their assigned events.
- **Query Parameters:**
  - `bbox` *(optional)*: Bounding box filter `min_lng,min_lat,max_lng,max_lat`.
- **Response (200 OK):**
  ```json
  {
    "type": "FeatureCollection",
    "features": [
      {
        "type": "Feature",
        "id": 1,
        "geometry": {
          "type": "Point",
          "coordinates": [46.675300, 24.713600]
        },
        "properties": {
          "id": 1,
          "name": "Grand Palace Ballroom",
          "city": "Riyadh",
          "address": "123 Royal Ave",
          "capacity": 500,
          "is_active": true,
          "event_state": "live",
          "events_summary": {
            "upcoming_count": 1,
            "live_count": 1,
            "total_count": 2,
            "next_event_at": "2026-11-10T18:00:00Z"
          }
        }
      }
    ]
  }
  ```

### 2.0.2 Geo Places Search Proxy (`GET /api/geo/search/`)
- **Auth:** Authenticated (Owner / Organizer / Admin only)
- **Rate Limit:** 30 requests/minute per user.
- **Description:** Proxies place search requests to Photon (OpenStreetMap data) with 24-hour caching and graceful degradation (never throws 500).
- **Query Parameters:**
  - `q` *(required)*: Search term (min 3 characters).
  - `lat`, `lng` *(optional)*: Coordinates to bias search results toward.
  - `limit` *(optional)*: Number of results (default 5, max 8).
- **Response (200 OK):**
  ```json
  {
    "results": [
      {
        "label": "King Fahd Road, Riyadh, Saudi Arabia",
        "name": "King Fahd Road",
        "lat": 24.7136,
        "lng": 46.6753,
        "type": "highway",
        "source": "photon"
      }
    ],
    "degraded": false
  }
  ```

---

### 2.0.3 Aggregated Event Dashboard (`GET /api/events/dashboard/`)
- **Endpoint:** `GET /api/events/dashboard/`
- **Auth:** Authenticated
- **Permissions:** 
  - **Organizer / Owner / Admin:** Full hub summary (including `hub_summary.venues`), attendee metrics, needs-attention alerts, and tasks across current tenant.
  - **Staff:** Limited to assigned events, shift info, and assigned tasks (`hub_summary.venues` omitted).
- **Purpose:** Request minimization & single-trip aggregation. Bundles hub tile KPIs, attendee stats, and operational alerts into a single network payload to eliminate dashboard round-trips.
- **Response (200 OK):**
  ```json
  {
    "hub_summary": {
      "events": {
        "upcoming_count": 3,
        "next_event": {
          "id": 12,
          "title": "Annual Gala Dinner 2026",
          "starts_at": "2026-11-02T18:00:00Z",
          "days_until": 2,
          "status_label": "In 2 days",
          "is_today": false
        }
      },
      "venues": {
        "total_active": 5,
        "without_location": 1
      }
    },
    "attendee_counts": {
      "total_invited": 250,
      "confirmed": 180,
      "attended": 140,
      "declined": 20,
      "no_show": 10
    },
    "percentages": {
      "attendance_rate": 77.8,
      "confirmed_rate": 72.0
    },
    "needs_attention": [],
    "my_tasks": [],
    "my_shift": null
  }
  ```

---

### 2.1 Events Management (`/api/events/events/`)
- **Endpoints:**
  - `GET /api/events/events/` (List organizer's events; staff see only assigned events)
  - `POST /api/events/events/` (Create event)
  - `GET /api/events/events/{id}/` (Retrieve event with stats, guest summary, and nested venue)
  - `PUT/PATCH /api/events/events/{id}/` (Update event)
  - `DELETE /api/events/events/{id}/` (Delete event - protected if guests exist)
  - `POST /api/events/events/{id}/cancel/` (Cancel event with optional reason)
  - `POST /api/events/events/{id}/duplicate/` (Duplicate event structure without guests)
  - `POST /api/events/events/bulk-delete/` (Bulk delete events - deletes empty events, protects events with guests)
  - `POST /api/events/events/bulk-cancel/` (Bulk cancel events with optional cancellation reason)
- **Permissions:** Organizer (Full CRUD), Staff (Read-Only for assigned events).
- **Query Parameters (`GET /api/events/events/`):**
  - `venue` *(optional)*: Filter events by Venue ID.
  - `status` *(optional)*: Filter events by status (`upcoming`, `live`, `finished`, `cancelled`). Upcoming events default to soonest first; finished events default to most recent first.
  - `search` *(optional)*: Search events by title or venue name (Arabic-normalized).
  - `is_active` *(optional)*: Boolean filter (`true`/`false`).
  - `ordering` *(optional)*: Field to order by (`date`, `-date`, `created_at`, `-created_at`, `title`). Default: `date`.
  - `page`, `page_size` *(optional)*: Standard pagination parameters.
- **Create Event Request Body (`POST /api/events/events/`):**
  ```json
  {
    "title": "Annual Gala Dinner 2026",
    "description": "Exclusive celebration and awards gala.",
    "date": "2026-10-15T19:00:00Z",
    "ends_at": "2026-10-15T23:00:00Z",
    "venue": 1,
    "venue_name": "Grand Palace Ballroom",
    "venue_address": "123 Royal Ave, Metropolis",
    "status": "upcoming",
    "expected_guests": 150,
    "is_active": true
  }
  ```
- **Response (201 Created / 200 OK):**
  ```json
  {
    "id": 1,
    "organizer": 1,
    "title": "Annual Gala Dinner 2026",
    "description": "Exclusive celebration and awards gala.",
    "date": "2026-10-15T19:00:00Z",
    "ends_at": "2026-10-15T23:00:00Z",
    "venue": {
      "id": 1,
      "name": "Grand Palace Ballroom",
      "address": "123 Royal Ave",
      "city": "Riyadh",
      "latitude": "24.713600",
      "longitude": "46.675300",
      "maps_url": "https://maps.google.com/?q=24.7136,46.6753",
      "gates": ["Gate 1 - VIP", "Gate 2 - Main"]
    },
    "venue_name": "Grand Palace Ballroom",
    "venue_address": "123 Royal Ave, Metropolis",
    "status": "upcoming",
    "expected_guests": 150,
    "is_active": true,
    "events_count": 2,
    "has_location": true,
    "event_state": "live",
    "events_summary": {
      "upcoming_count": 1,
      "live_count": 1,
      "total_count": 2,
      "next_event_at": "2026-11-10T18:00:00Z"
    },
    "created_at": "2026-08-18T14:00:00Z",
    "details_changed_after_invite": false,
    "cancelled_at": null,
    "cancel_reason": null,
    "guest_summary": {
      "total_guests": 12,
      "confirmed": 8,
      "declined": 2,
      "pending": 2,
      "checked_in": 5,
      "expected_guests": 150
    },
    "guest_count": 12,
    "confirmed_count": 8,
    "checked_in_count": 5
  }
  ```

---

- **Delete Event Conflict Response (409 Conflict):**
  - If an event has 1 or more guests, hard deletion is rejected to protect guest records. Organizers must cancel the event instead.
  ```json
  {
    "code": "event_has_guests",
    "detail": "Cannot delete event because it has 12 guest(s). Cancel the event instead.",
    "guests_count": 12
  }
  ```

---

### 2.1.1 Cancel Event (`POST /api/events/events/{id}/cancel/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Marks the event status as `cancelled`, records `cancelled_at` timestamp and an optional `cancel_reason`. Retains all guest, companion, and invitation records.
- **Request Body (optional):**
  ```json
  {
    "reason": "Severe weather conditions"
  }
  ```
- **Response (200 OK):**
  Returns the updated event object with `status: "cancelled"`, `cancelled_at`, and `cancel_reason`.

---

### 2.1.2 Duplicate Event (`POST /api/events/events/{id}/duplicate/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Clones an existing event's metadata (title suffixed with ` (copy)`, venue, description, expected_guests) without duplicating guests, tables, or check-in logs. The cloned event starts with `status: "upcoming"`, `date: null`, and `expected_guests: 0`.
- **Response (201 Created):**
  Returns the newly created duplicate event object.

---

### 2.1.3 Bulk Delete Events (`POST /api/events/events/bulk-delete/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Deletes multiple events in a single transaction. Validates IDs via `validate_bulk_ids` ($\le 500$). Events with 1 or more guests are protected from deletion and reported in `failed` with code `event_has_guests`.
- **Request Body:**
  ```json
  {
    "ids": [10, 11]
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "deleted_count": 1,
      "deleted_ids": [10],
      "failed_count": 1,
      "failed": [
        {
          "id": 11,
          "reason": "Cannot delete event with registered guests. Cancel it instead.",
          "code": "event_has_guests"
        }
      ]
    },
    "deleted": {
      "events": [10]
    }
  }
  ```

---

### 2.1.4 Bulk Cancel Events (`POST /api/events/events/bulk-cancel/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Cancels multiple events simultaneously, recording timestamp and optional cancellation reason. Retains all guest invitations and attendance snapshots.
- **Request Body:**
  ```json
  {
    "ids": [11, 12],
    "reason": "Postponed until further notice"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "cancelled_count": 2,
      "reason": "Postponed until further notice"
    },
    "changes": {
      "events": [
        { "id": 11, "status": "cancelled", "cancel_reason": "Postponed until further notice" },
        { "id": 12, "status": "cancelled", "cancel_reason": "Postponed until further notice" }
      ]
    }
  }
  ```

---

### 2.1.5 Event Staff Assignment Workflow API

Provides Local-First, mutation envelope-compliant endpoints for the staff assignment and response workflow (notify -> default accept -> decline with reason -> organizer visibility -> replace / reverse).

#### 2.1.5.1 Mark Assignment Seen (`POST /api/events/events/{id}/my-assignment/seen/`)
- **Endpoint:** `POST /api/events/events/{id}/my-assignment/seen/`
- **Auth:** Authenticated Staff assigned to event
- **Description:** Idempotently records that the staff member has opened/seen their assignment on the Today page. Sets `seen_at` if currently `null`.
- **Response (200 OK):**
  ```json
  {
    "data": {
      "seen_at": "2026-11-24T12:00:00Z"
    },
    "changes": {
      "event_staff": [
        {
          "id": 15,
          "event": 1,
          "staff": 4,
          "response_status": "accepted",
          "seen_at": "2026-11-24T12:00:00Z"
        }
      ]
    }
  }
  ```

#### 2.1.5.2 Staff Decline Assignment (`POST /api/events/events/{id}/my-assignment/decline/`)
- **Endpoint:** `POST /api/events/events/{id}/my-assignment/decline/`
- **Auth:** Authenticated Staff assigned to event
- **Description:** Declines the event assignment with a required reason code and optional note. Blocks decline if event is `live`, `finished`, or `cancelled` (400). Computes `< 24h` threshold to flag urgent notifications to the organizer and event supervisors. Emits a mutation envelope instructing Drift to delete the event from local storage (`deleted.events`).
- **Request Body:**
  ```json
  {
    "reason_code": "sick",
    "note": "Sudden illness, unable to stand at the gate"
  }
  ```
  *Allowed reason codes:* `sick`, `conflict`, `transport`, `family`, `other`.
- **Response (200 OK):**
  ```json
  {
    "data": {
      "detail": "Assignment declined successfully",
      "response_status": "declined",
      "is_urgent": true
    },
    "deleted": {
      "events": [1]
    },
    "changes": {
      "event_staff": [
        {
          "id": 15,
          "event": 1,
          "staff": 4,
          "response_status": "declined",
          "decline_reason_code": "sick",
          "declined_at": "2026-11-24T12:05:00Z"
        }
      ]
    }
  }
  ```
- **Error Responses:**
  - `400 Bad Request`: `{"code": "decline_blocked_live", "detail": "Cannot decline assignment for an event that is live, finished, or cancelled. Please contact your organizer directly."}`
  - `400 Bad Request`: `{"code": "invalid_reason_code", "detail": "Valid decline reason code is required."}`
  - `404 Not Found`: Staff is not assigned to this event.

#### 2.1.5.3 Reverse Decline (`POST /api/events/events/{id}/my-assignment/accept/`)
- **Endpoint:** `POST /api/events/events/{id}/my-assignment/accept/`
- **Auth:** Authenticated Staff assigned to event
- **Description:** Allows a previously declined staff member to reverse their decline ("I can work again") provided they have not yet been replaced (`replaced_by == null`).
- **Response (200 OK):**
  ```json
  {
    "data": {
      "detail": "Assignment accepted",
      "response_status": "accepted"
    },
    "changes": {
      "event_staff": [
        {
          "id": 15,
          "event": 1,
          "staff": 4,
          "response_status": "accepted",
          "responded_at": "2026-11-24T12:30:00Z"
        }
      ]
    }
  }
  ```
- **Error Response (409 Conflict):**
  `{"code": "assignment_already_replaced", "detail": "You have already been replaced by another staff member for this event."}`

#### 2.1.5.4 Bulk Staff Re-notify / Re-add (`POST /api/events/events/{id}/staff/renotify/`)
- **Endpoint:** `POST /api/events/events/{id}/staff/renotify/`
- **Auth:** Organizer / Owner / Supervisor
- **Description:** Resends high-priority `event_assigned` push and in-app notifications to selected staff (`staff_ids`). When `"readd": true` is passed (or an assignment is currently `declined`), it also resets `response_status` back to `accepted`, clears decline fields, bypasses the 5-minute notification throttle, and records `events`, `event_staff`, `venues`, `tables`, `event_guests`, and `tasks` in `ChangeLog` so the staff app restores the event on the next delta sync.
- **Request Body:**
  ```json
  {
    "staff_ids": [4, 7],
    "readd": true
  }
  ```
- **Response (200 OK):** Standard mutation envelope containing re-notify counts, `changes.event_staff` (updated `notified_at`), and backward-compatible top-level keys (`renotified_count`, `renotified_staff_ids`, `skipped_rate_limited`):
  ```json
  {
    "renotified_count": 2,
    "renotified_staff_ids": [4, 7],
    "skipped_rate_limited": [],
    "data": {
      "renotified_count": 2,
      "renotified_staff_ids": [4, 7],
      "skipped_rate_limited": []
    },
    "changes": { "event_staff": [...] },
    "deleted": {},
    "cursor": 1058
  }
  ```
- **Error Response (429 Too Many Requests):**
  `{"code": "renotify_rate_limited", "detail": "Staff were recently notified. Please wait before re-notifying again."}`

---

### 2.2 Table Management (`/api/events/tables/`)
- **Endpoints:**
  - `GET /api/events/tables/?event={event_id}` (List tables, optionally filtered by event)
  - `POST /api/events/tables/` (Create table)
  - `GET /api/events/tables/{id}/` (Retrieve table)
  - `PUT/PATCH /api/events/tables/{id}/` (Update table)
  - `DELETE /api/events/tables/{id}/` (Delete table - protected with 409 if guests assigned)
- **Request Body (`POST /api/events/tables/`):**
  ```json
  {
    "event": 1,
    "table_number": "VIP-1",
    "capacity": 8
  }
  ```
- **Response (200 / 201):**
  ```json
  {
    "id": 1,
    "event": 1,
    "table_number": "VIP-1",
    "capacity": 8,
    "seated_count": 0,
    "is_full": false
  }
  ```

---

### 2.2.1 Batch Table Generation (`POST /api/events/events/{id}/generate-tables/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Generates multiple tables with sequential numbering and prefix in one atomic call. Skips existing table numbers to avoid duplication.
- **Request Body:**
  ```json
  {
    "prefix": "Table",
    "count": 10,
    "capacity": 8,
    "start_from": 1
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "created_count": 10,
    "tables": [
      { "id": 10, "table_number": "Table 1", "capacity": 8, "seated_count": 0, "is_full": false },
      { "id": 11, "table_number": "Table 2", "capacity": 8, "seated_count": 0, "is_full": false }
    ]
  }
  ```

---

### 2.3 Guest Management (`/api/events/guests/` & `/api/guests/`)
- **Endpoints:**
  - `GET /api/events/guests/` (List guests with advanced filters, facet counts, and people totals)
  - `POST /api/events/guests/` (Create guest - enforces atomic table capacity validation)
  - `GET /api/events/guests/{id}/` (Retrieve guest - masks phone for gate staff)
  - `PUT/PATCH /api/events/guests/{id}/` (Update guest)
  - `DELETE /api/events/guests/{id}/` (Delete guest)
  - `POST /api/guests/bulk-create/` (Bulk create guests with duplicate phone detection)
  - `POST /api/guests/bulk-action/` (Atomic bulk actions: delete, assign_table, set_rsvp)
  - `POST /api/guests/copy-from-event/` (Copy guests from another event skipping duplicate phones)
  - `GET /api/guests/export/` (Stream CSV export protected against formula injection)
- **Query Parameters (`GET /api/events/guests/`):**
  - `event` *(optional)*: Filter by event ID.
  - `rsvp_status` *(optional)*: Filter by RSVP status (`all`, `accepted`, `declined`, `pending`).
  - `invite_status` *(optional)*: Filter by WhatsApp/invite status (`sent`, `delivered`, `read`, `failed`, `not_sent`).
  - `table` *(optional)*: Filter by table ID (`null` / empty for unassigned).
  - `has_companions` *(optional)*: `true` / `false`.
  - `is_checked_in` *(optional)*: `true` / `false`.
  - `needs_fixing` *(optional)*: Filter guests with invalid/incomplete phone numbers.
  - `search` *(optional)*: Search by guest name or phone with Arabic normalization.
  - `ordering` *(optional)*: Sort field (`name`, `-name`, `created_at`, `-created_at`, `rsvp_status`, `table__table_number`). Default: `-created_at`.
  - `page`, `page_size` *(optional)*: Pagination.
- **Response (200 OK):**
  ```json
  {
    "count": 42,
    "next": "http://.../?page=2",
    "previous": null,
    "facets": {
      "all": 42,
      "accepted": 28,
      "declined": 4,
      "pending": 10,
      "checked_in": 15,
      "unassigned_table": 12,
      "unassigned_confirmed": 6,
      "no_reply_3d": 5,
      "failed_invites": 1,
      "needs_fixing": 0
    },
    "people_totals": {
      "invited_people": 58,
      "confirmed_people": 39
    },
    "results": [
      {
        "id": 1,
        "event": 1,
        "table": 1,
        "table_name": "VIP-1",
        "name": "Sarah Connor",
        "phone": "+966512345678",
        "allowed_companions": 1,
        "actual_companions": 1,
        "total_party_size": 2,
        "qr_token": "aBcD1234EfGh5678",
        "is_confirmed": true,
        "is_checked_in": false,
        "rsvp_status": "accepted",
        "whatsapp_status": "delivered",
        "rsvp_responded_at": "2026-08-19T10:00:00Z",
        "confirmed_at": "2026-08-19T10:00:00Z",
        "created_at": "2026-08-18T14:30:00Z"
      }
    ]
  }
  ```
- **Create Guest Request Body (`POST /api/events/guests/`):**
  ```json
  {
    "event": 1,
    "table": 1,
    "name": "Sarah Connor",
    "phone": "+1234567890",
    "allowed_companions": 1
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "id": 1,
    "event": 1,
    "table": 1,
    "name": "Sarah Connor",
    "phone": "+1234567890",
    "allowed_companions": 1,
    "qr_token": "aBcD1234EfGh5678",
    "is_confirmed": false,
    "is_checked_in": false,
    "rsvp_status": "pending",
    "whatsapp_status": "not_sent",
    "rsvp_responded_at": null,
    "confirmed_at": null,
    "created_at": "2026-08-18T14:30:00Z"
  }
  ```

---

- **Manual RSVP Override Request Body (`PATCH /api/events/guests/{id}/`):**
  - Allows organizer to update a guest's RSVP status manually (e.g., when RSVP is confirmed via phone call). Synchronizes `is_confirmed` and stamps `rsvp_responded_at`.
  ```json
  {
    "rsvp_status": "accepted"
  }
  ```

---

### 2.3.1 Bulk Guest Creation (`POST /api/guests/bulk-create/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Imports or bulk creates guests for an event. Performs domestic phone normalization (E.164) and deduplication within the event in a single atomic transaction.
- **Request Body:**
  ```json
  {
    "event": 1,
    "guests": [
      {
        "name": "Sarah Connor",
        "phone": "+966512345678",
        "allowed_companions": 1
      },
      {
        "name": "John Connor",
        "phone": "+966598765432",
        "allowed_companions": 0
      }
    ]
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "created_count": 2,
    "duplicates_count": 0,
    "errors_count": 0,
    "results": [
      {
        "id": 101,
        "name": "Sarah Connor",
        "phone": "+966512345678",
        "status": "created"
      },
      {
        "id": 102,
        "name": "John Connor",
        "phone": "+966598765432",
        "status": "created"
      }
    ]
  }
  ```

---

### 2.3.2 Bulk Guest Actions (`POST /api/guests/bulk-action/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Performs atomic bulk actions on selected guests (`delete`, `set_rsvp`, `assign_table`). When assigning a table, acquires `select_for_update` lock on the table and validates total party size capacity to strictly prevent overbooking.
- **Request Body (Delete):**
  ```json
  {
    "action": "delete",
    "guest_ids": [101, 102]
  }
  ```
- **Request Body (Set RSVP):**
  ```json
  {
    "action": "set_rsvp",
    "guest_ids": [101, 102],
    "rsvp_status": "accepted"
  }
  ```
- **Request Body (Assign Table):**
  ```json
  {
    "action": "assign_table",
    "guest_ids": [101, 102],
    "table_id": 5
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "action": "assign_table",
    "affected_count": 2
  }
  ```
- **Response (400 Bad Request — Capacity Exceeded):**
  ```json
  {
    "error": "Table Table 1 capacity exceeded. Requested 4 seats, but only 2 seats remaining."
  }
  ```

---

### 2.3.3 Copy Guests From Event (`POST /api/guests/copy-from-event/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Description:** Copies guests from a source event into a target event. Automatically resets RSVP to `pending`, clears table assignment, assigns new secure `qr_token`, and skips duplicate phones that already exist in the target event.
- **Request Body:**
  ```json
  {
    "source_event": 1,
    "target_event": 2,
    "guest_ids": [101, 102, 103],
    "include_companions": true
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "copied_count": 2,
    "skipped_duplicates": 1
  }
  ```

---

### 2.3.4 Export Guests to CSV (`GET /api/guests/export/`)
- **Auth:** Authenticated (Owner / Organizer only; Staff denied 403)
- **Rate Limit:** 5 requests / minute
- **Description:** Streams a CSV export of filtered guests. Includes UTF-8 BOM (`\ufeff`) for seamless Excel Arabic opening. Sanitizes potentially hazardous formula prefix characters (`=`, `+`, `-`, `@`, `\t`, `\r`) by prefixing an apostrophe to prevent CSV injection.
- **Query Parameters:** Supports identical query filters as `GET /api/events/guests/` (`event`, `rsvp_status`, `invite_status`, `table`, `has_companions`, `is_checked_in`, `needs_fixing`, `search`).
- **Response (200 OK):**
  - `Content-Type: text/csv; charset=utf-8`
  - `Content-Disposition: attachment; filename="guests_export_20261106_030000.csv"`

---

### 2.4 Public RSVP Flow (No Auth)

#### 2.4.1 View RSVP Details
- **Endpoint:** `GET /api/events/rsvp/{qr_token}/`
- **Auth:** Public (`AllowAny`)
- **Description:** Used by the Next.js public invitation webpage to display guest and event info.
- **Response (200 OK):**
  ```json
  {
    "name": "Sarah Connor",
    "allowed_companions": 1,
    "is_confirmed": false,
    "qr_token": "aBcD1234EfGh5678",
    "event_title": "Annual Gala Dinner 2026",
    "event_date": "2026-10-15T19:00:00Z",
    "venue_name": "Grand Palace Ballroom",
    "table_number": "VIP-1"
  }
  ```

#### 2.4.2 Confirm Attendance
- **Endpoint:** `POST /api/events/rsvp/{qr_token}/confirm/`
- **Auth:** Public (`AllowAny`)
- **Description:** Invoked when guest clicks "Confirm RSVP" on the invitation page. Runs inside `transaction.atomic()` with `select_for_update()`, increments `guest.version`, and atomically writes an `event_guests` upsert + cascaded parent `events` `ChangeLog` record so organizer sync clients receive updated `guest_summary` counts.
- **Response (200 OK):**
  ```json
  {
    "name": "Sarah Connor",
    "allowed_companions": 1,
    "is_confirmed": true,
    "qr_token": "aBcD1234EfGh5678",
    "event_title": "Annual Gala Dinner 2026",
    "event_date": "2026-10-15T19:00:00Z",
    "venue_name": "Grand Palace Ballroom",
    "table_number": "VIP-1"
  }
  ```

---

### 2.5 Gate Check-in (`/api/events/check-in/` & `/api/events/check-in/sync/`)
- **Endpoint:** `POST /api/events/check-in/`
- **Auth:** Authenticated (Gate Staff or Organizer)
- **Description:** Unified QR check-in entrypoint routing by payload prefix:
  - Per-guest UUID QR (`qr_token`) checks in a `Guest` with anti-double-scan `select_for_update()` locking.
  - Event Pass QR (`GFP1:<uuid>` in `qr_token`, or raw UUID in `pass_token`) atomically increments `EventPass.entered_count` via `F('entered_count') + party_size` (`1 <= party_size <= 50`, `source`: `'scan'` | `'manual'`), honoring `Idempotency-Key`. Online mode rejects revoked (`403`, `flags: ['revoked']`) or rotated (`409`, `flags: ['rotated']`) tokens, and allows soft-quota/outside-window entries with `flags` (`'over_quota'`, `'outside_window'`).
- **Offline Batch Endpoint:** `POST /api/events/check-in/sync/`
  - Accepts mixed `scans` items: guest QR items and `{ "type": "pass_entry", "pass_token": "<uuid>", "party_size": 1..50, "source": "scan|manual", "gate_name": "...", "scanned_at": "...", "idempotency_key": "<uuid>" }`. Offline pass entries are never rejected (flags report anomalies); returns `results` plus `changes` envelope (`event_passes`, `checkin_logs`, `events`).
- **Request Body:**
  ```json
  {
    "qr_token": "aBcD1234EfGh5678",
    "companions_count": 1
  }
  ```
- **Responses:**
  - **200 OK (Success):**
    ```json
    {
      "detail": "Checked in successfully.",
      "guest": {
        "id": 1,
        "event": 1,
        "table": 1,
        "name": "Sarah Connor",
        "phone": "+1234567890",
        "allowed_companions": 1,
        "qr_token": "aBcD1234EfGh5678",
        "is_confirmed": true,
        "is_checked_in": true,
        "confirmed_at": "2026-08-18T14:35:00Z",
        "created_at": "2026-08-18T14:30:00Z"
      },
      "checkin_log": {
        "id": 1,
        "guest": 1,
        "guest_name": "Sarah Connor",
        "staff": 2,
        "staff_username": "gate_staff_1",
        "companions_count": 1,
        "timestamp": "2026-08-18T15:00:00Z"
      }
    }
    ```
  - **400 Bad Request:** Exceeds allowed companions (`{"detail": "Only 1 companions allowed."}`)
  - **403 Forbidden:** Unauthorized staff or different organizer's event.
  - **404 Not Found:** Invalid QR code (`{"detail": "Invalid QR code."}`)
  - **409 Conflict:** Ticket already scanned (`{"detail": "Ticket already used.", "guest": {...}}`)

---

### 2.6 Live Check-In Logs Feed (`/api/events/checkin-logs/`)
- **Endpoints:**
  - `GET /api/events/checkin-logs/?event={event_id}` (List check-in logs)
  - `GET /api/events/checkin-logs/{id}/` (Retrieve specific log)
- **Permissions:** Organizer / Staff (Read-Only)
- **Response (200 OK):**
  ```json
  [
    {
      "id": 1,
      "guest": 1,
      "guest_name": "Sarah Connor",
      "staff": 2,
      "staff_username": "gate_staff_1",
      "companions_count": 1,
      "timestamp": "2026-08-18T15:00:00Z"
    }
  ]
  ```

---

### 2.7 Home & Dashboard Aggregated Feed (`/api/events/dashboard/`)
- **Endpoint:** `GET /api/events/dashboard/?event={event_id}`
- **Auth:** Authenticated (Gate Staff or Organizer)
- **Description:** Single high-performance aggregated endpoint powering the mobile Home Dashboard. Automatically selects the active event if `event_id` is omitted. Respects role scoping (Staff only receives assigned events and their own shift/tasks; Owners receive full workspace metrics).
- **Query Parameters:**
  - `event` (optional): ID of event to retrieve metrics for. Defaults to the nearest active/live event.
- **Response (200 OK):**
  ```json
  {
    "selected_event": {
      "id": 1,
      "title": "Annual Tech Gala 2026",
      "description": "Exclusive celebration and awards gala.",
      "date": "2026-10-25T19:00:00Z",
      "venue_name": "Grand Palace Ballroom",
      "venue_address": "123 Royal Ave, Metropolis",
      "status": "live",
      "lifecycle_phase": "during",
      "is_assigned": true
    },
    "available_events": [
      {
        "id": 1,
        "title": "Annual Tech Gala 2026",
        "date": "2026-10-25T19:00:00Z",
        "status": "live"
      }
    ],
    "event_summary": {
      "total_invited": 250,
      "confirmed": 180,
      "awaiting_response": 60,
      "declined": 10,
      "checked_in": 115,
      "remaining_checkins": 65,
      "checkin_percentage": 63.8,
      "companions_checked_in": 32
    },
    "needs_attention": {
      "total_attention_count": 2,
      "failed_invitations_count": 1,
      "pending_responses_count": 1,
      "overdue_tasks_count": 0,
      "items": [
        {
          "id": "failed-inv-101",
          "type": "failed_invitation",
          "title": "WhatsApp invite failed to deliver",
          "subtitle": "Phone: +1234567890 (Sarah Connor)",
          "action_type": "retry_invitation",
          "entity_id": 101
        },
        {
          "id": "pending-rsvp-105",
          "type": "pending_rsvp",
          "title": "RSVP unanswered for 5 days",
          "subtitle": "VIP Table 1 - John Doe",
          "action_type": "send_reminder",
          "entity_id": 105
        }
      ]
    },
    "my_tasks_and_shift": {
      "role": "staff",
      "shift": {
        "gate_name": "Gate A - VIP Entrance",
        "start_time": "2026-10-25T18:00:00Z",
        "end_time": "2026-10-25T23:00:00Z",
        "instructions": "Scan QR codes, verify companion count, direct VIPs to Table VIP-1."
      },
      "tasks_summary": {
        "total_tasks": 3,
        "completed_tasks": 2,
        "pending_tasks": 1
      },
      "tasks": [
        {
          "id": 12,
          "title": "Set up Gate A Scanner Stanchion",
          "due_date": "2026-10-25T17:30:00Z",
          "is_completed": true,
          "assigned_to_name": "Sarah Staff",
          "assigned_to_id": 42
        },
        {
          "id": 14,
          "title": "Verify VIP Welcome Gift Bags",
          "due_date": "2026-10-25T18:30:00Z",
          "is_completed": false,
          "assigned_to_name": "Sarah Staff",
          "assigned_to_id": 42
        }
      ]
    },
    "quick_actions": [
      {
        "code": "add_guest",
        "label": "Add Guest",
        "icon": "person_add_rounded",
        "enabled": true
      },
      {
        "code": "send_invitations",
        "label": "Send Invitations",
        "icon": "send_rounded",
        "enabled": true
      },
      {
        "code": "create_task",
        "label": "Create Task",
        "icon": "add_task_rounded",
        "enabled": true
      },
      {
        "code": "invite_staff",
        "label": "Invite Staff",
        "icon": "group_add_rounded",
        "enabled": false
      }
    ],
    "scanner_status": {
      "is_scanner_ready": true,
      "last_sync_timestamp": "2026-10-25T18:45:00Z",
      "cached_guest_count": 250
    }
  }
  ```

---

### 2.8 Event Staff Assignment (`/api/events/events/{id}/assign-staff/`)
- **Endpoints:**
  - `POST /api/events/events/{id}/assign-staff/` (Owner only)
  - `GET /api/events/events/{id}/staff/` (List assigned staff)
- **Request Body (`POST /api/events/events/{id}/assign-staff/`):**
  ```json
  {
    "staff_ids": [42, 45]
  }
  ```
- **Response (200 OK):** Standard mutation envelope containing updated `data`, `changes` (`events`, `staff`, `event_staff`), `deleted` (`event_staff` IDs for removed assignments), and `cursor`:
  ```json
  {
    "data": { "detail": "Staff assigned successfully.", "event_id": 1, "assigned_staff_ids": [42, 45] },
    "changes": { "events": [...], "staff": [...], "event_staff": [...] },
    "deleted": { "event_staff": [] },
    "cursor": 1057
  }
  ```

---

### 2.9 Tasks & Shifts API (`/api/events/tasks/`)
- **Endpoints:**
  - `GET /api/events/tasks/?event={event_id}` (List tasks)
  - `POST /api/events/tasks/` (Create task - Owner/Manager)
  - `PATCH /api/events/tasks/{id}/` (Toggle completed or reassign)
  - `POST /api/events/tasks/bulk-update-status/` (Bulk update completion status for multiple tasks)
  - `POST /api/events/tasks/bulk-delete/` (Bulk delete multiple tasks)
  - `GET /api/events/shifts/my-shift/?event={event_id}` (Get user shift instructions)
- **Create Task Request Body:**
  ```json
  {
    "event": 1,
    "title": "Prepare VIP Gift Bags",
    "description": "Ensure 50 VIP gift bags are positioned at Gate A.",
    "assigned_to": 42,
    "due_date": "2026-10-25T17:00:00Z",
    "priority": "high"
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "id": 15,
    "event": 1,
    "title": "Prepare VIP Gift Bags",
    "description": "Ensure 50 VIP gift bags are positioned at Gate A.",
    "assigned_to": 42,
    "assigned_to_name": "Sarah Staff",
    "due_date": "2026-10-25T17:00:00Z",
    "is_completed": false,
    "priority": "high",
    "created_at": "2026-10-24T12:00:00Z"
  }
  ```

#### 2.9.1 Bulk Update Task Status (`POST /api/events/tasks/bulk-update-status/`)
- **Auth:** Authenticated (Owner / Organizer / Assigned Staff)
- **Request Body:**
  ```json
  {
    "ids": [15, 16],
    "status": "done"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "updated_count": 2,
      "status": "done"
    },
    "changes": {
      "tasks": [
        { "id": 15, "is_completed": true },
        { "id": 16, "is_completed": true }
      ]
    }
  }
  ```

#### 2.9.2 Bulk Delete Tasks (`POST /api/events/tasks/bulk-delete/`)
- **Auth:** Authenticated (Owner / Organizer only)
- **Request Body:**
  ```json
  {
    "ids": [15, 16]
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "deleted_count": 2,
      "deleted_ids": [15, 16]
    },
    "deleted": {
      "tasks": [15, 16]
    }
  }
  ```

---

### 2.10 Offline / Bulk Gate Check-in Synchronization (`/api/events/check-in/sync/`)
- **Endpoint:** `POST /api/events/check-in/sync/`
- **Auth:** Authenticated (Gate Staff or Organizer)
- **Description:** Idempotent bulk sync endpoint for offline scanner check-ins. Accepts an array of scans performed while disconnected. Uses `idempotency_key` and database locking to prevent duplicate check-in entries across devices.
  - **Conflict Resolution (Earliest Scan Wins):** If an offline scan arrives for a guest already marked as checked-in, the server compares timestamps. If the offline `scanned_at` is earlier than the existing record, the log and attendance timestamps are updated to the earlier offline scan.
  - **Duplicate Handling:** If an incoming scan is a duplicate with an equal or later timestamp, it gracefully returns `status: "duplicate"` alongside original scan metadata (`original_staff_name`, `original_gate_name`, `original_scanned_at`) without throwing 500 errors.
- **Request Body:**
  ```json
  {
    "device_id": "pixel-7-gate-a",
    "gate_name": "Gate A",
    "sync_timestamp": "2026-10-25T19:30:00Z",
    "checkins": [
      {
        "idempotency_key": "c3e981f2-1b12-4f32-8495-234293481023",
        "qr_token": "aBcD1234EfGh5678",
        "companions_count": 1,
        "gate_name": "Gate A",
        "scanned_at": "2026-10-25T19:28:10Z"
      }
    ]
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "processed": 1,
    "succeeded": 1,
    "conflicts": 0,
    "results": [
      {
        "idempotency_key": "c3e981f2-1b12-4f32-8495-234293481023",
        "status": "success",
        "guest_id": 42,
        "guest_name": "Sarah Connor",
        "message": "Checked in successfully."
      },
      {
        "idempotency_key": "d4f092g3-2c23-5g43-9506-345304592134",
        "status": "duplicate",
        "guest_id": 43,
        "guest_name": "John Connor",
        "message": "Already checked in at Gate B by Michael Scott.",
        "original_staff_name": "Michael Scott",
        "original_gate_name": "Gate B",
        "original_scanned_at": "2026-10-25T19:20:00Z"
      }
    ]
  }
  ```

---

### 2.11 Check-In Undo (`/api/events/check-in/undo/`)
- **Endpoint:** `POST /api/events/check-in/undo/`
- **Auth:** Authenticated (Staff with capability or Organizer/Supervisor)
- **Description:** Reverts a guest's check-in status back to `is_checked_in = false`, resets companions count, and soft-deletes/archives the associated `CheckInLog`. Emits a `ChangeLog` entry for cross-device delta synchronization.
- **Rules & Gating:**
  - Regular Staff accounts (`role='staff'` without supervisor privileges) have a strict **60-second undo window** from the moment of check-in to prevent accidental or fraudulent post-entry revocations.
  - Supervisors and Organizers have unrestricted undo privileges on their supervised events.
- **Request Body:**
  ```json
  {
    "guest_id": 42,
    "qr_token": "aBcD1234EfGh5678",
    "reason": "Accidental scan at Gate A"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "status": "undone",
    "guest_id": 42,
    "message": "Check-in reverted successfully."
  }
  ```
- **Error Responses:**
  - `400 Bad Request`: When neither `guest_id` nor `qr_token` is provided.
  - `403 Forbidden`: When staff exceeds the 60-second undo window (`"Undo window expired (allowed within 60s for staff). Contact a supervisor."`) or lacks permission.
  - `404 Not Found`: When guest is not found or was not checked in.

---

## 3. Tenants (Multi-tenant SaaS)

### 3.1 Register Tenant (`/api/public/tenants/register/`)

- **Endpoint:** POST
- **Auth:** Public (`AllowAny`)
- **Description:** Creates a new tenant (company) and queues background schema provisioning.
- **Request Body:**
```json
{
  "first_name": "John",
  "last_name": "Doe",
  "contact_email": "admin@acme.com",
  "contact_phone": "+123456789",
  "organizer_username": "admin",
  "organizer_password": "securePass123"
}
```
- **Response (202 Accepted):**
```json
{
  "message": "Your account is being created — this usually takes a few seconds.",
  "slug": "123e4567-e89b-12d3-a456-426614174000",
  "schema_name": "john_doe_123e4567",
  "provisioning_status": "pending",
  "status_check_url": "/api/public/tenants/status/john_doe_123e4567/"
}
```

### 3.2 Tenant Provisioning Status (`/api/public/tenants/status/<schema_name>/`)

- **Endpoint:** GET
- **Auth:** Public (`AllowAny`)
- **Description:** Poll to get current provisioning status.
- **Response (200 OK):** Fields from `ClientSerializer` (see model). Example:
```json
{
  "id": 5,
  "slug": "123e4567-e89b-12d3-a456-426614174000",
  "schema_name": "john_doe_123e4567",
  "name": "John Doe",
  "first_name": "John",
  "last_name": "Doe",
  "contact_email": "admin@acme.com",
  "contact_phone": "+123456789",
  "paid_until": null,
  "on_trial": true,
  "is_active": false,
  "created_on": "2026-08-22",
  "provisioning_status": "ready",
  "provisioning_error": ""
}
```

### 3.3 List Tenants (`/api/public/tenants/`)

- **Endpoint:** GET
- **Auth:** Authenticated Admin (platform owner) (`IsAuthenticated` with admin role)
- **Description:** Returns all tenant records (excluding the public schema).
- **Response (200 OK):** List of tenant objects as above.

### 3.4 Tenant Detail, Update & Cascade Deletion (`/api/public/tenants/<uuid:slug>/`)

- **Endpoints:**
  - `GET /api/public/tenants/<uuid:slug>/`
  - `PATCH /api/public/tenants/<uuid:slug>/`
  - `DELETE /api/public/tenants/<uuid:slug>/`
- **Auth:** Authenticated Admin (platform owner) (`IsAuthenticated` with `IsAdmin`)
- **Description:**
  - `GET`: Retrieves tenant details by UUID slug.
  - `PATCH`: Modifies tenant flags (`is_active`, `on_trial`, `paid_until`, etc.).
  - `DELETE`: Permanently drops the PostgreSQL schema (`DROP SCHEMA "<schema_name>" CASCADE`), destroying all events, guests, tickets, venues, staff, and tasks associated with the organizer, and removes the client and UserDirectory record from the public schema. Protected from deleting the `public` schema.
- **Delete Response:** `204 No Content`

### 3.5 System Monitoring Telemetry (`/api/public/tenants/monitoring/`)

- **Endpoint:** `GET /api/public/tenants/monitoring/`
- **Auth:** Authenticated Admin (`IsAuthenticated` with `IsAdmin`)
- **Description:** Returns real-time platform health metrics including PostgreSQL database latency, active Postgres schemas count, background Celery/RabbitMQ status, and multi-tenant provisioning lifecycle statistics.
- **Response (200 OK):**
```json
{
  "status": "healthy",
  "server_time": "2026-11-13T17:23:09.776794+00:00",
  "tenants": {
    "total": 3,
    "active": 2,
    "on_trial": 3,
    "provisioning": {
      "ready": 2,
      "pending": 1,
      "provisioning": 0,
      "failed": 0
    }
  },
  "database": {
    "status": "connected",
    "latency_ms": 2.98,
    "total_schemas": 7,
    "engine": "PostgreSQL 16"
  },
  "celery": {
    "status": "online",
    "broker": "RabbitMQ 3.13"
  }
}
```


### Register Tenant (Signup Step Final)
**Endpoint:** `POST /api/public/tenants/register/`  

**Description:** Creates a new Organizer account and triggers the background task to provision their database schema. You must provide either an email or a phone number (or both). `organizer_username` is no longer required.

**Request Body:**
```json
{
  "first_name": "Mahmoud",
  "last_name": "Abu Qamar",
  "contact_email": "organizer@example.com", // Optional if phone is provided
  "contact_phone": "+1234567890",            // Optional if email is provided
  "organizer_password": "securepassword123"
}


---

## 4. Onboarding, Venue Location & Bulk Operations API

### 4.1 Onboarding Status
- **Endpoint:** `GET /api/accounts/onboarding-status/`
- **Auth:** Authenticated (`IsAuthenticated`)
- **Description:** Returns onboarding completion state and resource counts for the active tenant. For gate staff, `needs_onboarding` is always `false`.
- **Response (200 OK):**
```json
{
  "needs_onboarding": true,
  "venues_count": 0,
  "events_count": 0,
  "guests_count": 0,
  "staff_count": 0,
  "next_step": "venue"
}
```

### 4.2 Resolve Google Maps Link
- **Endpoint:** `POST /api/events/venues/resolve-map-link/`
- **Auth:** Organizer / Owner only (`IsAuthenticated`)
- **Rate Limit:** 20 requests per minute per user
- **Description:** Server-side resolver for Google Maps short (`maps.app.goo.gl`) and long links. Enforces strict SSRF protection, host allowlisting, and coordinate extraction without calling paid Google APIs.
- **Request Body:**
```json
{
  "url": "https://maps.app.goo.gl/abcdef123"
}
```
- **Response (200 OK):**
```json
{
  "latitude": 24.713600,
  "longitude": 46.675300,
  "place_id": "ChIJ12345PlaceID",
  "name": "Riyadh Grand Hall"
}
```
- **Response (422 Unprocessable Entity):**
```json
{
  "detail": "Couldn't read this link. Drop the pin on the map instead."
}
```

### 4.3 Venue Model with Location & Directions URLs
Venues created or retrieved via `/api/events/venues/` now enforce mandatory coordinates for new venues and expose computed directions links:
- `directions_url_google`: `https://www.google.com/maps/dir/?api=1&destination={lat},{lng}&destination_place_id={place_id}`
- `directions_url_apple`: `https://maps.apple.com/?daddr={lat},{lng}`
- `directions_url_waze`: `https://waze.com/ul?ll={lat},{lng}&navigate=yes`
- `view_url_google`: `https://www.google.com/maps/search/?api=1&query={lat},{lng}`

### 4.4 Bulk Create Guests
- **Endpoint:** `POST /api/guests/bulk-create/`
- **Auth:** Organizer / Owner only (`IsAuthenticated`)
- **Description:** Bulk creates guests for an event with duplicate detection on `(event, phone)` within the same transaction.
- **Request Body:**
```json
{
  "event_id": 1,
  "guests": [
    {
      "name": "Alice Smith",
      "phone": "+966512345678",
      "allowed_companions": 1
    },
    {
      "name": "Bob Jones",
      "phone": "+966598765432",
      "allowed_companions": 0
    }
  ]
}
```
- **Response (201 Created):**
```json
{
  "created_count": 2,
  "duplicates_count": 0,
  "duplicates": [],
  "errors": [],
  "guests": [...]
}
```

### 4.5 Assign Staff to Event
- **Endpoint:** `POST /api/events/events/{id}/assign-staff/`
- **Auth:** Organizer / Owner only (`IsAuthenticated`)
- **Request Body:**
```json
{
  "staff_ids": [2, 3]
}
```
- **Response (200 OK):** Serialized `Event` object with updated `assigned_staff`.


---

## 5. Global Guest Directory & Event Attendees API

### 5.1 Architecture Overview
- **Global Directory (`guests.Guest` at `/api/guests/guests/`):** Permanent contact book for the tenant. Holds canonical contact info (`name`, `phone` in E.164 format, `default_companions`, `notes`, `name_normalized` for Arabic search, `is_active`). Gate staff get **403 Forbidden**.
- **Guest Groups (`guests.GuestGroup` at `/api/guests/groups/`):** Tags/labels (e.g., VIP, Family, Press) linked via `GuestGroupMembership`. Deleting a group never deletes contacts.
- **Event Attendees (`events.EventGuest` at `/api/events/event-guests/`):** Event-scoped attendance record. Holds snapshot name/phone, `allowed_companions`, `confirmed_companions`, `rsvp_status`, `qr_token`, `table`, `is_checked_in`, `source`. If a directory guest is deleted, `EventGuest.guest` is set to NULL while snapshot records and attendance history remain preserved.

---

### 5.2 Global Guest Directory (`/api/guests/guests/`)
- **Permissions:** Owner / Organizer only (`IsAuthenticated`, Staff blocked with 403).

#### 5.2.1 List Contacts (`GET /api/guests/guests/`)
- **Query Parameters:**
  - `page`: Page number (default: 1)
  - `page_size`: Results per page (default: 50)
  - `search`: Arabic-normalized text search across name and phone.
  - `group`: Filter by `GuestGroup` ID.
  - `is_active`: Filter by boolean status (`true` / `false`).
  - `ordering`: Sort field (e.g. `name`, `-created_at`).
- **Response (200 OK):**
```json
{
  "count": 42,
  "next": null,
  "previous": null,
  "results": [
    {
      "id": 1,
      "name": "Hamza Ali",
      "phone": "+966555123456",
      "default_companions": 2,
      "notes": "VIP Guest",
      "is_active": true,
      "created_at": "2026-11-06T10:00:00Z",
      "updated_at": "2026-11-06T10:00:00Z",
      "events_count": 3,
      "groups": [
        {
          "id": 5,
          "name": "VIP",
          "color": "amber",
          "member_count": 8
        }
      ]
    }
  ]
}
```

#### 5.2.2 Create Contact (`POST /api/guests/guests/`)
- **Request Body:**
```json
{
  "name": "Hamza Ali",
  "phone": "+966555123456",
  "default_companions": 2,
  "notes": "VIP Guest",
  "group_ids": [5]
}
```
- **Response (201 Created):** Directory guest object.

#### 5.2.3 Update Contact (`PATCH /api/guests/guests/{id}/`)
- **Description:** Updates contact details. Propagates name/phone updates **only** to uninvited upcoming events (`event__status == 'upcoming'` and `whatsapp_status == 'not_sent'`). Past or invited events retain their frozen snapshot records.

#### 5.2.4 Delete Contact (`DELETE /api/guests/guests/{id}/`)
- **Description:** Removes contact from global directory. Any event attendance rows set `guest_id = NULL` with snapshots preserved.

#### 5.2.5 Bulk Delete Contacts (`POST /api/guests/guests/bulk-delete/`)
- **Auth:** Organizer / Owner only
- **Description:** Bulk deletes multiple directory guests in a single transaction. Safely severs group memberships, updates member counts/versions on touched groups, preserves event guest snapshot history (sets `guest_id = NULL`), and returns a mutation envelope with `deleted.guests`.
- **Request Body:**
```json
{
  "ids": [1, 2, 3]
}
```
- **Response (200 OK):**
```json
{
  "data": {
    "deleted_count": 3,
    "deleted_ids": [1, 2, 3]
  },
  "deleted": {
    "guests": [1, 2, 3]
  }
}
```

---

### 5.3 Guest Groups API (`/api/guests/groups/`)
- **Endpoints:**
  - `GET /api/guests/groups/`: List all groups with annotated `member_count`.
  - `POST /api/guests/groups/`: Create group (`name`, `color`, `description`).
  - `PATCH /api/guests/groups/{id}/`: Update group details.
  - `DELETE /api/guests/groups/{id}/`: Delete group (contacts are preserved).
  - `POST /api/guests/groups/bulk-delete/`: Bulk delete groups (contacts are preserved).
  - `POST /api/guests/groups/{id}/add-members/`: Add guest IDs `{"guest_ids": [1, 2, 3]}`.
  - `POST /api/guests/groups/{id}/remove-members/`: Remove guest IDs `{"guest_ids": [1, 2]}`.
  - `POST /api/guests/groups/{id}/set-members/`: Batch overwrite group members `{"guest_ids": [1, 2, 3]}`.

#### 5.3.1 Bulk Delete Groups (`POST /api/guests/groups/bulk-delete/`)
- **Auth:** Organizer / Owner only
- **Request Body:**
```json
{
  "ids": [5, 6]
}
```
- **Response (200 OK):**
```json
{
  "data": {
    "deleted_count": 2,
    "deleted_ids": [5, 6]
  },
  "deleted": {
    "guest_groups": [5, 6]
  }
}
```

---

### 5.4 Bulk Directory Import & Export

#### 5.4.1 Bulk Create Directory Guests (`POST /api/guests/bulk-create/`)
- **Request Body:**
```json
{
  "guests": [
    {"name": "Khalid", "phone": "0501112233", "default_companions": 1},
    {"name": "Sami", "phone": "+966509998877", "default_companions": 0}
  ],
  "group_ids": [5],
  "event_id": 12,
  "on_duplicate": "skip"
}
```
- **Response (200 OK / 201 Created):**
```json
{
  "created_count": 2,
  "duplicate_count": 0,
  "event_added_count": 2
}
```

#### 5.4.2 Export Directory Contacts to CSV (`GET /api/guests/export/`)
- **Auth:** Organizer / Owner only (Rate limit: 5 req/min; Staff denied 403).
- **Description:** Streams CSV with UTF-8 BOM (`\ufeff`) and formula sanitization.

---

### 5.5 Event Attendees Operations

#### 5.5.1 Add Guests to Event (`POST /api/events/events/{id}/guests/add/`)
- **Auth:** Organizer / Owner only.
- **Description:** Adds attendees to an event from directory guests, entire groups, or previous events. Duplicates already present in the target event are safely skipped.
- **Request Body:**
```json
{
  "guest_ids": [1, 2],
  "group_ids": [5],
  "source_event_id": 10,
  "only_confirmed_from_source": true
}
```
- **Response (200 OK):**
```json
{
  "added_count": 5,
  "skipped_duplicate_count": 1
}
```

#### 5.5.2 List Event Attendees (`GET /api/events/event-guests/`)
- **Query Parameters:** `event={event_id}`, `rsvp_status`, `invite_status`, `table`, `has_companions`, `is_checked_in`, `needs_fixing`, `search`.
- **Response:** Paginated list of `EventGuest` records with `facets` and `people_totals` aggregations.

---

## 6. Local-First Sync Engine API (`/api/sync/`)

### 6.1 Bootstrap Sync Snapshot (`GET /api/sync/bootstrap/`)
- **Endpoint:** `GET /api/sync/bootstrap/`
- **Auth:** Authenticated (`IsAuthenticated` via Bearer JWT token).
- **Description:** Returns the initial or re-sync snapshot strictly scoped to the authenticated user's role and tenant schema.
  - **Staff Role:** Strictly restricted to assigned events and linked venues, tables, tasks, and shifts. Directory guests and groups are excluded (`[]`, `directory_mode: "disabled"`). Phone numbers on event guests are masked (`•••••••567`).
  - **Organizer / Owner / Admin:** Returns Tier 1 (Venues, Events, Tables, Groups, Memberships, Tasks, Shifts). Evaluates active directory contacts: if $\le 3000$, returns full directory contacts with `directory_mode: "full"`, else returns `directory_mode: "paged"`. Returns Tier 3 event guests for all Live events and upcoming events within 30 days.
- **Response (200 OK):**
```json
{
  "cursor": 1042,
  "server_time": "2026-11-06T13:20:00Z",
  "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
  "directory_mode": "full",
  "directory_total": 120,
  "data": {
    "venues": [
      {
        "id": 1,
        "name": "Al-Faisaliah Ballroom",
        "description": "Luxury ballroom",
        "address": "King Fahd Rd",
        "city": "Riyadh",
        "latitude": 24.690000,
        "longitude": 46.685000,
        "maps_url": "https://maps.google.com/?q=24.69,46.685",
        "capacity": 400,
        "contact_phone": "+966512345678",
        "is_active": true,
        "version": 1,
        "updated_at": "2026-11-06T13:00:00Z"
      }
    ],
    "events": [
      {
        "id": 1,
        "organizer": 2,
        "title": "Tech Leaders Forum",
        "description": "Annual conference",
        "date": "2026-11-10T18:00:00Z",
        "ends_at": "2026-11-10T22:00:00Z",
        "expected_guests": 150,
        "details_changed_after_invite": false,
        "cancelled_at": null,
        "cancel_reason": "",
        "venue": 1,
        "venue_name": "Al-Faisaliah Ballroom",
        "venue_address": "King Fahd Rd",
        "is_active": true,
        "status": "upcoming",
        "guest_summary": {
          "total_people": 65,
          "invited_count": 65,
          "confirmed_total": 42,
          "total_guests": 50,
          "confirmed": 35,
          "declined": 5,
          "pending": 10,
          "checked_in": 0,
          "expected_guests": 150,
          "confirmed_people": 42
        },
        "version": 1,
        "updated_at": "2026-11-06T13:00:00Z"
      }
    ],
    "event_staff": [
      {
        "id": 12,
        "event": 1,
        "staff": 42,
        "staff_name": "Sarah Staff",
        "staff_phone": "+966501112233",
        "role": "gate_scanner",
        "capabilities": ["scan_tickets"],
        "gate_name": "Gate A",
        "shift_start": null,
        "shift_end": null,
        "instructions": "",
        "response_status": "accepted",
        "accepted_at": "2026-11-06T13:00:00Z",
        "responded_at": null,
        "declined_at": null,
        "decline_reason_code": null,
        "decline_note": "",
        "notified_at": null,
        "seen_at": null,
        "replaced_by": null,
        "version": 1,
        "updated_at": "2026-11-06T13:00:00Z"
      }
    ],
    "tables": [
      {
        "id": 1,
        "event": 1,
        "table_number": "VIP-1",
        "capacity": 10,
        "seated_count": 8,
        "version": 1,
        "updated_at": "2026-11-06T13:00:00Z"
      }
    ],
    "guests": [
      {
        "id": 1,
        "name": "Ahmed Al-Khatib",
        "phone": "+966501234567",
        "default_companions": 1,
        "notes": "VIP speaker",
        "is_active": true,
        "group_ids": [1],
        "version": 1,
        "updated_at": "2026-11-06T13:00:00Z"
      }
    ],
    "guest_groups": [
      {
        "id": 1,
        "name": "VIP Delegates",
        "color": "amber",
        "description": "Keynote speakers and dignitaries",
        "member_count": 12,
        "version": 1,
        "updated_at": "2026-11-06T13:00:00Z"
      }
    ],
    "guest_group_memberships": [
      {
        "id": 1,
        "guest": 1,
        "group": 1,
        "added_at": "2026-11-06T13:00:00Z",
        "version": 1
      }
    ],
    "event_guests": [
      {
        "id": 1,
        "event": 1,
        "guest": 1,
        "name": "Ahmed Al-Khatib",
        "phone": "+966501234567",
        "snapshot_name": "Ahmed Al-Khatib",
        "snapshot_phone": "+966501234567",
        "allowed_companions": 1,
        "confirmed_companions": 1,
        "qr_token": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
        "rsvp_token": "f1e2d3c4-b5a6-0987-dcba-fe0987654321",
        "rsvp_status": "confirmed",
        "rsvp_sent_at": "2026-11-06T13:05:00Z",
        "rsvp_responded_at": "2026-11-06T13:10:00Z",
        "whatsapp_status": "delivered",
        "table": 1,
        "is_checked_in": false,
        "source": "manual",
        "version": 1,
        "updated_at": "2026-11-06T13:10:00Z"
      }
    ],
    "tasks": [],
    "staff_shifts": []
  }
}
```

### 6.2 Delta Changes Sync (`GET /api/sync/changes/`)
- **Endpoint:** `GET /api/sync/changes/?since=<cursor>&limit=500`
- **Auth:** Authenticated (`IsAuthenticated` via Bearer JWT token).
- **Query Parameters:**
  - `since` (integer, required): Client's last confirmed sequence cursor.
  - `limit` (integer, optional, default: 500, max: 2000): Maximum changelog records to process.
- **Error Responses:**
  - `400 Bad Request`: If `since` parameter is missing or non-integer.
  - `410 Gone`: If `since` is older than oldest retained tombstone (returns `{"detail": "Sync cursor has expired. Client must re-bootstrap.", "code": "cursor_expired"}`).
- **Response (200 OK):**
```json
{
  "cursor": 1055,
  "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
  "has_more": false,
  "changes": {
    "venues": [],
    "events": [
      {
        "id": 1,
        "title": "Tech Leaders Forum (Updated)",
        "version": 2,
        "updated_at": "2026-11-06T13:25:00Z"
      }
    ],
    "event_guests": [
      {
        "id": 1,
        "rsvp_status": "confirmed",
        "table": 1,
        "version": 2,
        "updated_at": "2026-11-06T13:25:00Z"
      }
    ]
  },
  "deleted": {
    "tables": [4]
  }
}
```

### 6.3 Standard Mutation Envelope Format
All write endpoints returning synchronization deltas provide the standard mutation response envelope:
```json
{
  "data": { ... },
  "changes": {
    "events": [ ... ],
    "event_guests": [ ... ]
  },
  "deleted": {
    "tables": [ ... ]
  },
  "cursor": 1056
}
```
For 100% backward compatibility, top-level attributes of `data` (e.g. `id`, `title`, `name`) are also exposed at root if `data` is a dictionary.

### 6.4 Idempotency & Concurrency (`Idempotency-Key`)
- **Header:** `Idempotency-Key: <uuid-v4>` or `X-Idempotency-Key`
- **Behavior:** Supported across all mutation endpoints (`POST`, `PUT`, `PATCH`, `DELETE`). The backend checks if the key was processed within 24 hours. If found, returns the exact cached response status and payload without re-executing business logic.
- **Envelope Inclusion:** Every mutation response includes `{ data, changes, deleted, cursor }`, where `changes` includes the mutated entity plus any affected dependencies (e.g. parent `Event` with updated `guest_summary` when `event_guests` change).
- **Client Reconciliation:** Mobile app repositories automatically apply returned `changes` and `deleted` directly to local Drift SQLite database via `_db.applySyncChanges(...)`. UI streams update reactively with zero network roundtrips for re-fetching.

---

## 7. Staff Management & Account Security (`/api/accounts/staff/`)

### 7.1 Architecture & Permissions
- **Scope:** Tenant-scoped under `accounts.User` where `role="staff"`.
- **Role Restrictions:** Owner and Organizer only (`role in ['owner', 'organizer']`). Gate staff are blocked with `403 Forbidden` from all `/api/accounts/staff/` endpoints.
- **Session Revocation (`token_version`):**
  - Incremented whenever an account is deactivated, password is reset, or password is changed.
  - `TenantJWTAuthentication` validates that token claims `token_version >= user.token_version` and `user.is_active is True`.
  - Stale tokens get `401 Unauthorized` with `code="user_inactive"` or `code="token_revoked"`, triggering instant local Drift cache wipe and logout on mobile devices.

### 7.2 Endpoints

#### 7.2.1 List Staff (`GET /api/accounts/staff/`)
- **Auth:** Bearer JWT (Owner/Organizer only)
- **Query Parameters:**
  - `is_active` (`bool`): Filter active/inactive accounts.
  - `status` (`string`): Filter by `active`, `invited`, `disabled`.
  - `assigned_event` (`int`): Filter staff assigned to a specific event ID.
  - `search` (`string`): Search across full name, phone number, and email with Arabic diacritic normalization.
- **Response (200 OK):**
  ```json
  [
    {
      "id": 12,
      "username": "+966501234567",
      "full_name": "Ahmad Gatekeeper",
      "phone_number": "+966501234567",
      "email": "ahmad@example.com",
      "role": "staff",
      "is_active": true,
      "status": "active",
      "assigned_events_count": 2,
      "invited_at": "2026-11-06T10:00:00Z",
      "last_login": "2026-11-07T08:30:00Z",
      "disabled_at": null,
      "created_at": "2026-11-06T10:00:00Z"
    }
  ]
  ```

#### 7.2.2 Create Staff (`POST /api/accounts/staff/`)
- **Auth:** Bearer JWT (Owner/Organizer only)
- **Description:** Generates a 10-character cryptographically secure, human-readable temporary password (`[2-9a-km-zA-HJ-NP-Z]`). Sets `must_change_password=True`. Returns `temporary_password` **ONLY ONCE** in this response. Never stored in plaintext, never logged.
- **Request Body:**
  ```json
  {
    "full_name": "Sami Gate Manager",
    "phone_number": "+966551234567",
    "email": "sami@example.com",
    "event_ids": [1, 3]
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "data": {
      "id": 15,
      "full_name": "Sami Gate Manager",
      "phone_number": "+966551234567",
      "email": "sami@example.com",
      "role": "staff",
      "is_active": true,
      "status": "invited",
      "assigned_events_count": 2
    },
    "temporary_password": "4kX9mP2wRt",
    "temp_password_expires_at": "2026-11-14T10:00:00Z",
    "must_change_password": true,
    "changes": { ... },
    "cursor": 1057
  }
  ```

#### 7.2.3 Retrieve Staff Details (`GET /api/accounts/staff/{id}/`)
- **Response (200 OK):**
  ```json
  {
    "id": 15,
    "full_name": "Sami Gate Manager",
    "phone_number": "+966551234567",
    "email": "sami@example.com",
    "role": "staff",
    "is_active": true,
    "status": "invited",
    "assigned_events_count": 2,
    "assigned_events": [
      {
        "id": 1,
        "title": "Grand Gala 2026",
        "date": "2026-11-12T18:00:00Z",
        "status": "upcoming",
        "venue_name": "Royal Ballroom"
      }
    ]
  }
  ```

#### 7.2.4 Update Staff (`PATCH /api/accounts/staff/{id}/`)
- **Request Body:**
  ```json
  {
    "full_name": "Sami G. Manager",
    "phone_number": "+966551234568"
  }
  ```

#### 7.2.5 Deactivate Staff (`POST /api/accounts/staff/{id}/deactivate/`)
- **Description:** Sets `is_active=False`, records `disabled_at=now()`, and increments `token_version`. Instantly invalidates all active sessions.
- **Response (200 OK):** Serialized staff record with `"status": "disabled"`.

#### 7.2.6 Activate Staff (`POST /api/accounts/staff/{id}/activate/`)
- **Description:** Sets `is_active=True`, clears `disabled_at`, and increments `token_version`.
- **Response (200 OK):** Serialized staff record with `"status": "active"`.

#### 7.2.7 Reset Staff Password (`POST /api/accounts/staff/{id}/reset-password/`)
- **Description:** Generates a new 10-char readable temporary password, sets `must_change_password=True`, increments `token_version` to revoke current sessions.
- **Response (200 OK):**
  ```json
  {
    "temporary_password": "7nB3kM9qVx",
    "temp_password_expires_at": "2026-11-14T12:00:00Z"
  }
  ```

#### 7.2.8 Assign Events to Staff (`POST /api/accounts/staff/{id}/assign-events/`)
- **Request Body:**
  ```json
  {
    "event_ids": [1, 2, 4]
  }
  ```
- **Response (200 OK):** Standard mutation envelope containing updated staff `data` (`assigned_events`) plus `changes` (`staff`, `events`, `event_staff`), `deleted.event_staff`, and `cursor`.

#### 7.2.9 Delete Staff Member (`DELETE /api/accounts/staff/{id}/`)
- **Protection Rule:** If the staff member has previous check-in records (`CheckInLog`), event activity, or has already logged in, returns `409 Conflict`:
  ```json
  {
    "code": "staff_has_history",
    "detail": "Cannot delete staff with previous check-in logs or event history. Please deactivate the account instead."
  }
  ```
- If never logged in and has zero activity: returns `204 No Content`.

#### 7.2.10 Forced First-Login Change Password (`POST /api/accounts/change-password/`)
- **Auth:** Bearer JWT (Authenticated User)
- **Request Body:**
  ```json
  {
    "old_password": "4kX9mP2wRt",
    "new_password": "SecureNewPassword2026!"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "detail": "Password updated successfully.",
    "access": "<fresh_access_jwt>",
    "refresh": "<fresh_refresh_jwt>"
  }
  ```

#### 7.2.11 Bulk Create Staff (`POST /api/accounts/staff/bulk-create/`)
- **Auth:** Bearer JWT (Owner/Organizer only)
- **Description:** Atomically provisions multiple staff members within the current tenant schema in a single transaction. Validates tenant-level phone and email uniqueness, enforces tenant staff quotas (`MAX_STAFF_PER_TENANT`), generates unique 10-character secure temporary passwords for each account, provisions public `UserDirectory` records, assigns optional events, and returns a single-trip mutation envelope with created staff records, one-time temporary credentials, and skipped contacts.
- **Request Body:**
  ```json
  {
    "staff": [
      {
        "full_name": "Salem Gatekeeper",
        "phone_number": "+218911234567",
        "email": "salem@example.com",
        "event_ids": [1]
      },
      {
        "full_name": "Tariq Scanner",
        "phone_number": "+218921234567",
        "email": "tariq@example.com"
      }
    ]
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "data": {
      "created_count": 2,
      "skipped_count": 0,
      "created": [
        {
          "id": 16,
          "full_name": "Salem Gatekeeper",
          "phone_number": "+218911234567",
          "email": "salem@example.com",
          "role": "staff",
          "temporary_password": "4kX9mP2wRt",
          "temp_password_expires_at": "2026-11-22T10:00:00Z",
          "must_change_password": true,
          "assigned_events_count": 1
        },
        {
          "id": 17,
          "full_name": "Tariq Scanner",
          "phone_number": "+218921234567",
          "email": "tariq@example.com",
          "role": "staff",
          "temporary_password": "9bT2wZ8pLm",
          "temp_password_expires_at": "2026-11-22T10:00:00Z",
          "must_change_password": true,
          "assigned_events_count": 0
        }
      ],
      "skipped": []
    },
    "changes": {
      "staff": [
        {
          "id": 16,
          "full_name": "Salem Gatekeeper",
          "phone_number": "+218911234567",
          "email": "salem@example.com",
          "role": "staff",
          "is_active": true,
          "status": "invited",
          "assigned_events_count": 1,
          "version": 1
        },
        {
          "id": 17,
          "full_name": "Tariq Scanner",
          "phone_number": "+218921234567",
          "email": "tariq@example.com",
          "role": "staff",
          "is_active": true,
          "status": "invited",
          "assigned_events_count": 0,
          "version": 1
        }
      ]
    },
    "deleted": {},
    "cursor": 1089
  }
  ```

#### 7.2.12 Bulk Delete Staff (`POST /api/accounts/staff/bulk-delete/`)
- **Auth:** Bearer JWT (Owner/Organizer only)
- **Description:** Deletes multiple staff accounts in a single transaction. Validates IDs via `validate_bulk_ids` ($\le 500$). Staff members with login history, assigned events, or check-in activity are protected and returned in the `failed` array with `code: "staff_has_history"`. Unconstrained staff accounts and their public `UserDirectory` records are deleted atomically, with tombstones recorded in the tenant `ChangeLog`.
- **Request Body:**
  ```json
  {
    "ids": [16, 17, 18]
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "deleted_count": 2,
      "deleted_ids": [16, 17],
      "failed_count": 1,
      "failed": [
        {
          "id": 18,
          "reason": "Staff member has login history, event assignments, or check-in activity. Deactivate instead.",
          "code": "staff_has_history"
        }
      ]
    },
    "deleted": {
      "staff": [16, 17]
    }
  }
  ```

---

## 8. Platform Super Admin & Operations API (`/api/public/admin/` & `/api/public/tenants/`)

All endpoints in this section require `role: "admin"` on the public platform domain with Bearer JWT authentication.

### 8.1 Dashboard & Telemetry Overview
- **Endpoint:** `GET /api/public/admin/dashboard/overview/?date_range={today|7d|30d|90d|all}`
- **Auth:** Platform Admin
- **Response (200 OK):**
  ```json
  {
    "kpis": {
      "total_organizers": 4,
      "active_organizers": 4,
      "suspended_organizers": 0,
      "on_trial_organizers": 2,
      "total_events": 12,
      "active_events": 3,
      "total_guests": 850,
      "confirmed_rsvps": 620,
      "total_checkins": 410,
      "active_subscriptions": 4,
      "pending_payments": 1,
      "monthly_revenue": 1490
    },
    "activity_feed": [...],
    "recent_organizers": [...],
    "date_range": "30d"
  }
  ```

### 8.2 RabbitMQ Broker Monitoring
- **Endpoint:** `GET /api/public/admin/monitoring/rabbitmq/`
- **Auth:** Platform Admin
- **Description:** Server-side proxy to RabbitMQ HTTP Management API (`http://rabbitmq:15672/api/overview` and `/api/queues`). Credentials never exposed to client.
- **Response (200 OK):** Live broker cluster status, messages ready, unacked, active consumers, publish/deliver rates, and queue breakdown.

### 8.3 Celery Worker Telemetry
- **Endpoint:** `GET /api/public/admin/monitoring/celery/`
- **Auth:** Platform Admin
- **Description:** Real-time inspect of live Celery worker fleet via AMQP ping, concurrency slots, in-flight task execution, and registered tasks.

### 8.4 Cross-Tenant Events Overview
- **Endpoint:** `GET /api/public/admin/events/?search={query}&status={upcoming|live|finished|cancelled}`
- **Auth:** Platform Admin
- **Response (200 OK):** Aggregated event records across all tenant schemas.

### 8.5 Cross-Tenant Venues Overview
- **Endpoint:** `GET /api/public/admin/venues/?search={query}`
- **Auth:** Platform Admin
- **Response (200 OK):** Aggregated venues list with GPS location status and linked event counts.

### 8.6 Platform User Directory
- **Endpoint:** `GET /api/public/admin/users/?search={query}&role={admin|owner|staff}`
- **Auth:** Platform Admin
- **Response (200 OK):** User accounts across public schema and all tenant schemas.

### 8.7 Tenant Subscriptions Management
- **Endpoints:**
  - `GET /api/public/admin/subscriptions/`
  - `PATCH /api/public/admin/subscriptions/`
- **Auth:** Platform Admin
- **PATCH Request Body:**
  ```json
  {
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
    "plan_id": 2,
    "extend_days": 30,
    "is_active": true
  }
  ```

### 8.8 Payment Verification & Receipts Review
- **Endpoints:**
  - `GET /api/public/admin/payments/?status={all|pending|approved|rejected}`
  - `PATCH /api/public/admin/payments/`
- **Auth:** Platform Admin
- **PATCH Request Body:**
  ```json
  {
    "payment_id": 5,
    "action": "approve",
    "admin_notes": "Bank transfer verified in Al Rajhi."
  }
  ```

### 8.9 WhatsApp Invitation Telemetry
- **Endpoint:** `GET /api/public/admin/communication/whatsapp/`
- **Auth:** Platform Admin
- **Response (200 OK):** Delivery metrics aggregated across all tenant guest records (queued, sent, delivered, failed, and success rate).

### 8.10 Platform Audit Logs
- **Endpoint:** `GET /api/public/admin/audit-logs/?action={action_filter}`
- **Auth:** Platform Admin
- **Response (200 OK):** Immutable records of administrative actions.

### 8.11 Platform Operational Controls & Settings
- **Endpoints:**
  - `GET /api/public/admin/settings/`
  - `PATCH /api/public/admin/settings/`
- **Auth:** Platform Admin
- **PATCH Request Body:**
  ```json
  {
    "maintenance_mode": false,
    "allow_signups": true,
    "default_trial_days": 14,
    "announcement_banner": "Scheduled maintenance Saturday at 2 AM UTC",
    "support_email": "support@guestflow.io"
  }
  ```

### 8.12 Organizer / Tenant Management & Schema Cascade
- **Endpoints:**
  - `GET /api/public/tenants/` (List all subscribers)
  - `GET, PATCH, DELETE /api/public/tenants/<uuid:slug>/`
- **Auth:** Platform Admin
- **PATCH:** Updates tenant details or toggles soft account suspension (`is_active: false`).
- **DELETE:** Executes irreversible `DROP SCHEMA "<schema_name>" CASCADE` in PostgreSQL. Safe confirmation required in UI.

---

## 9. Event Creation Wizard, Scheduling, Staff Capabilities & Seating API

### 9.0 Local-First Event Creation Wizard Single Atomic Submission (`POST /api/events/events/wizard-submit/`)
- **Endpoint:** `POST /api/events/events/wizard-submit/`
- **Auth:** Organizer / Owner / Admin (`IsOrganizerOrAdmin`)
- **Headers:** `Idempotency-Key: <draft_uuid>` (Mandatory for safe retries without duplicate creation)
- **Description:** 
  Single atomic submission endpoint for the Local-First Event Creation Wizard. Replaces multi-step server draft endpoints. Executes all entity creations (`Event`, `Table`, `Guest`, `StaffShift`) within a single database transaction (`transaction.atomic()`). Acquires a row-level lock on the venue (`Venue.objects.select_for_update()`) to guarantee conflict-free scheduling under concurrency.
  If successful, records unified ChangeLog entries for delta sync, dispatches post-commit Celery notification tasks, and returns the standard mutation envelope.
- **Batch Limits:**
  - Maximum 50 staff assignments (`max_length=50`)
  - Maximum 100 tables (`max_length=100`)
  - Maximum 500 guests (`max_length=500`)
- **Request Body:**
  ```json
  {
    "title": "Corporate Gala",
    "date": "2026-12-01T18:00:00Z",
    "ends_at": "2026-12-01T22:00:00Z",
    "venue_id": 42,
    "expected_guests": 150,
    "description": "Annual celebration",
    "status": "upcoming",
    "staff": [
      {
        "user_id": 5,
        "role": "gate_scanner",
        "gate_name": "Gate 1",
        "instructions": "Verify VIP tickets"
      }
    ],
    "tables": [
      {
        "id": "tbl-uuid-1",
        "name": "VIP 1",
        "table_number": 1,
        "capacity": 8,
        "shape": "round"
      }
    ],
    "guests": [
      {
        "name": "Fatima Zahra",
        "phone": "+218911112233",
        "group_name": "VIP",
        "companions_count": 1,
        "assigned_table_id": "tbl-uuid-1"
      }
    ],
    "seating_strategy": "balanced"
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "event": {
      "id": 105,
      "title": "Corporate Gala",
      "date": "2026-12-01T18:00:00Z",
      "ends_at": "2026-12-01T22:00:00Z",
      "status": "upcoming",
      "venue": {
        "id": 42,
        "name": "Tripoli Grand Palace"
      },
      "total_guests": 1,
      "confirmed_people": 2,
      "version": 1
    },
    "created": {
      "events": [ { "id": 105, "title": "Corporate Gala", "status": "upcoming" } ],
      "tables": [ { "id": 201, "name": "VIP 1", "table_number": 1, "capacity": 8 } ],
      "guests": [ { "id": 501, "name": "Fatima Zahra", "phone": "+218911112233", "table": 201 } ],
      "staff_shifts": [ { "id": 81, "staff": 5, "gate_name": "Gate 1" } ]
    },
    "warnings": []
  }
  ```
- **Conflict Response (409 Conflict):**
  ```json
  {
    "code": "venue_conflict",
    "detail": "Venue is already booked for another event during this time window.",
    "conflicting_event": {
      "id": 42,
      "title": "Existing Gala",
      "starts_at": "2026-12-01T17:00:00Z",
      "ends_at": "2026-12-01T21:00:00Z"
    },
    "next_available_slots": [
      {
        "starts_at": "2026-12-01T21:30:00Z",
        "ends_at": "2026-12-02T01:30:00Z"
      }
    ]
  }
  ```
- **Capacity Overflow Response (400 Bad Request):**
  ```json
  {
    "code": "table_capacity_overflow",
    "detail": "Table 'VIP 1' (capacity 8) is over capacity with 9 seated people."
  }
  ```
- **Note on Deprecated Draft Endpoints:** The per-step endpoints (`wizard_step`, draft creation, draft auto-seat) are legacy and deprecated for mobile clients. Mobile clients work 100% locally on Drift SQLite draft tables and submit atomically via this endpoint.

### 9.1 Venue Availability & Scheduling
- **Check Availability:** `GET /api/events/venues/availability/?starts_at={iso}&ends_at={iso}`
  - **Auth:** Authenticated
  - **Response (200 OK):**
    ```json
    [
      {
        "id": 1,
        "name": "Tripoli Grand Palace",
        "city": "Tripoli",
        "capacity": 500,
        "is_available": false,
        "conflicts": [
          {
            "id": 42,
            "title": "Corporate Gala",
            "starts_at": "2026-11-20T18:00:00Z",
            "ends_at": "2026-11-20T22:00:00Z"
          }
        ]
      }
    ]
    ```
- **Venue Schedule:** `GET /api/events/venues/{id}/schedule/?from={iso}&to={iso}`
  - **Auth:** Authenticated
  - **Response (200 OK):**
    ```json
    {
      "venue_id": 1,
      "venue_name": "Tripoli Grand Palace",
      "window": { "from": "...", "to": "..." },
      "events": [
        { "id": 42, "title": "Corporate Gala", "starts_at": "...", "ends_at": "..." }
      ]
    }
    ```

### 9.2 Event Publishing & Conflict Prevention
- **Endpoint:** `POST /api/events/events/{id}/publish/`
- **Auth:** Organizer / Owner / Admin
- **Description:** Transition draft to upcoming with authoritative `select_for_update` row lock on Venue.
- **Success Response (200 OK):** Standard mutation envelope with non-blocking warnings list (`unseated_guests`, `no_staff`, `over_capacity`).
- **Conflict Response (409 Conflict):**
  ```json
  {
    "code": "venue_conflict",
    "detail": "Venue 'Tripoli Grand Palace' is already booked for another event during this time window.",
    "conflicting_event": {
      "id": 42,
      "title": "Corporate Gala",
      "starts_at": "2026-11-20T18:00:00Z",
      "ends_at": "2026-11-20T22:00:00Z"
    },
    "next_available_slots": [
      {
        "starts_at": "2026-11-20T22:30:00Z",
        "ends_at": "2026-11-21T02:30:00Z"
      }
    ]
  }
  ```

### 9.3 Staff Roles, Suggestions & Atomic Assignment
- **Get Staff Suggestions:** `GET /api/events/events/{id}/staff-suggestions/`
  - **Auth:** Organizer / Owner / Admin
  - **Response (200 OK):**
    ```json
    [
      {
        "staff_id": 5,
        "staff_name": "Salem Ali",
        "staff_phone": "+218911111111",
        "role": "gate_scanner",
        "capabilities": ["scan_tickets", "manual_checkin", "view_guests"],
        "gate_name": "Gate 1",
        "shift_start": "2026-11-20T17:00:00Z",
        "shift_end": "2026-11-20T22:30:00Z",
        "instructions": "",
        "has_conflict": false,
        "conflict_details": null,
        "included": true,
        "reason": "Suggested as Gate Scanner based on default profile role."
      }
    ]
    ```
- **Replace Event Staff:** `PUT /api/events/events/{id}/staff/`
  - **Auth:** Organizer / Owner / Admin / Event Supervisor
  - **Request Body:** List of staff assignment objects (`staff_id`, `role`, `capabilities`, `gate_name`, `instructions`).
  - **Response (200 OK):** Full mutation envelope (`data`, `changes.events`, `changes.staff`, `changes.event_staff` with `accepted_at` populated, `deleted.event_staff` for removed assignments, `cursor`) plus `warnings` for double-booking conflicts. All changes are recorded atomically in `ChangeLog`.

### 9.4 Tables & Seating Management
- **Generate Tables:** `POST /api/events/events/{id}/generate-tables/`
  - **Body:** `{ "count": 10, "capacity": 8, "start_number": 1, "shape": "round", "zone": "VIP" }`
  - **Response (201 Created):** Mutation envelope with created `Table` instances.
- **Copy Tables from Event:** `POST /api/events/events/{id}/copy-tables/`
  - **Body:** `{ "source_event_id": 42 }`
  - **Response (201 Created):** Cloned tables wrapped in mutation envelope.
- **Auto-Seat Guests:** `POST /api/events/events/{id}/auto-seat/`
  - **Body:**
    ```json
    {
      "mode": "balanced",
      "keep_groups": true,
      "spare_seats": 0,
      "only_unseated": true,
      "dry_run": false,
      "plan_version": 3
    }
    ```
  - **Response (200 OK):**
    ```json
    {
      "dry_run": false,
      "mode": "balanced",
      "stats": {
        "total_candidates": 50,
        "seated_count": 50,
        "unseated_count": 0,
        "tables_used": 7,
        "total_tables": 10
      },
      "assignments": [...],
      "unseated": [],
      "new_plan_version": 4
    }
    ```
- **Clear Seating:** `POST /api/events/events/{id}/clear-seating/`
  - **Response (200 OK):** `{ "success": true, "cleared_count": 50, "new_plan_version": 5 }`
- **Move Guests:** `POST /api/events/guests/move/` (or `/api/events/event-guests/move/`)
  - **Auth:** Organizer / Staff with `seat_guests` capability
  - **Body:** `{ "guest_ids": [12, 13], "table_id": 5, "force": false }`
  - **Response (200 OK):** `{ "success": true, "moved_count": 2, "target_table": {...}, "new_plan_version": 6 }`
- **Toggle Seat Lock:** `POST /api/events/guests/{id}/toggle-lock/`
  - **Response (200 OK):** `{ "id": 12, "seat_locked": true }`

---

## 9. Notifications & Push Wake-Up API (`/api/notifications/`)

Hexagonal provider-agnostic notification engine. Push notifications are sent via FCM HTTP v1 as wake-up signals. Payloads contain IDs and type only (no PII). The in-app inbox is synchronized via the sync engine (`SyncRegistry`, `ChangeLog`, Drift SQLite) and keyset cursor-paginated for infinite historical scrolling.

### 9.0 Keyset Historical List (`GET /api/notifications/`)
- **Endpoint:** `GET /api/notifications/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`
- **Description:** Keyset cursor-paginated historical notifications ordered by `(created_at DESC, id DESC)`. Uses composite index `(recipient, -created_at, -id)` for $O(1)$ query execution without `OFFSET` or `COUNT(*)`.
- **Query Parameters:**
  - `limit` *(optional)*: Items per page (default 20, max 100).
  - `before` *(optional)*: Opaque Base64 URL-safe cursor string encoding `(created_at|id)`. Fetches items older than the cursor.
- **Response (200 OK):**
  ```json
  {
    "results": [
      {
        "id": 145,
        "recipient": 42,
        "type": "staff_assigned",
        "params": {
          "event_id": 10,
          "event_title": "Grand Gala 2026",
          "role": "gate_scanner"
        },
        "event": 10,
        "is_read": false,
        "read_at": null,
        "created_at": "2026-11-22T14:30:00.123456Z",
        "version": 1
      }
    ],
    "next_cursor": "MjAyNi0xMS0yMlQxNDozMDowMC4xMjM0NTZafDE0NQ",
    "has_more": true
  }
  ```

### 9.1 Notification Summary (`GET /api/notifications/summary/`)
- **Endpoint:** `GET /api/notifications/summary/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`
- **Description:** Returns a lightweight summary payload with `unseen_count` (items created after user's watermark) and `latest_id`.
- **Response (200 OK):**
  ```json
  {
    "unseen_count": 3,
    "latest_id": 145
  }
  ```

### 9.2 Mark Seen (`POST /api/notifications/mark-seen/`)
- **Endpoint:** `POST /api/notifications/mark-seen/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`, `Idempotency-Key: <uuid>`
- **Description:** Updates the user's `NotificationWatermark.last_seen_at` to the current timestamp. Instantly resets the unseen notification count badge in a single lightweight query.
- **Response (200 OK):**
  ```json
  {
    "data": {
      "seen": true,
      "last_seen_at": "2026-11-22T14:35:12.345678Z"
    },
    "changes": {},
    "deleted": {},
    "cursor": 89
  }
  ```

### 9.3 Device Registration
- **Endpoint:** `POST /api/notifications/devices/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`, `Idempotency-Key: <uuid>`
- **Description:** Registers or refreshes the FCM device token. If an existing token is registered by a different user, it is cleanly reassigned to the current user.
- **Request Body:**
  ```json
  {
    "token": "eX_ample_fcm_token...",
    "platform": "android",
    "locale": "ar",
    "app_version": "1.0.0"
  }
  ```
- **Response (200 OK):** Mutation envelope containing registered device.

### 9.4 Device Unregister
- **Endpoint:** `POST /api/notifications/devices/unregister/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`
- **Request Body:**
  ```json
  {
    "token": "eX_ample_fcm_token..."
  }
  ```
- **Response (200 OK):** `{ "data": { "unregistered": true, "deleted_count": 1 } }`

### 9.5 Mark Notifications Read
- **Endpoint:** `POST /api/notifications/mark-read/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`, `Idempotency-Key: <uuid>`
- **Description:** Marks notifications read in a single HTTP request. Strictly scoped to `request.user`. Supports marking specific IDs (up to 100) or all unread notifications via `{ "all": true }`.
- **Request Body (Option A - Specific IDs):**
  ```json
  {
    "ids": [101, 102, 103]
  }
  ```
- **Request Body (Option B - All Unread):**
  ```json
  {
    "all": true
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "data": {
      "updated_count": 3,
      "updated_ids": [101, 102, 103]
    },
    "changes": {
      "notifications": [...]
    },
    "deleted": {},
    "cursor": 42
  }
  ```

### 9.6 Mark All Notifications Read (Dedicated Endpoint)
- **Endpoint:** `POST /api/notifications/mark-all-read/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`, `Idempotency-Key: <uuid>`
- **Response (200 OK):** Mutation envelope with updated count and notification changes.

### 9.7 Notification Category Preferences
- **Endpoint:** `GET /api/notifications/preferences/`
  - **Response (200 OK):** List of categories (`events`, `guests`, `gate`, `system`) with `enabled` status and `is_mutable` flag (critical categories are locked).
- **Endpoint:** `PATCH /api/notifications/preferences/`
  - **Body:**
    ```json
    {
      "category": "guests",
      "enabled": false,
      "quiet_hours_enabled": false
    }
    ```
  - **Response (200 OK):** Updated preferences list. Returns `400 Bad Request` with `code: "category_immutable"` if attempting to disable critical categories (`events`, `gate`).

### 9.6 Test Push Notification (Postman Testing Endpoint)
- **Endpoint:** `POST /api/notifications/test-send/`
- **Auth:** Authenticated (`Bearer <token>`)
- **Headers:** `X-Tenant-ID: <slug>`
- **Description:** Testing endpoint for Postman to send a live FCM push notification immediately to an organizer or staff member within the active workspace.
- **Request Body (all fields optional):**
  ```json
  {
    "recipient_id": 2,
    "type": "staff_assigned",
    "event_id": 1,
    "event_title": "Grand Gala 2026",
    "confirmed_count": 5,
    "declined_count": 1
  }
  ```
  *(Note: If `recipient_id` is omitted, it defaults to the authenticated user from the Bearer token).*
- **Available Types:**
  - `staff_assigned`: Critical alert notifying gate staff of event assignment.
  - `event_updated`: Critical silent wake-up push triggering delta sync.
  - `event_cancelled`: Critical alert notifying staff that an event is cancelled.
  - `rsvp_digest`: Normal digest for organizers summarizing RSVPs.
- **Response (200 OK):**
  ```json
  {
    "success": true,
    "message": "Notification processed successfully.",
    "target_user": {
      "id": 2,
      "username": "staff_gate1",
      "role": "staff"
    },
    "registered_devices_count": 1,
    "fcm_provider": "FCMNotificationProvider",
    "fcm_delivery": {
      "success_count": 1,
      "failure_count": 0,
      "unregistered_tokens_pruned": 0,
      "transient_error_tokens": 0
    },
    "inbox_notification_id": 55,
    "type": "staff_assigned",
    "params": { ... }
  }
  ```

### 9.7 Admin Platform FCM Recipient Discovery
- **Endpoint:** `GET /api/public/admin/communication/fcm/recipients/`
- **Auth:** Authenticated Platform Super Admin (`IsAdmin`)
- **Query Parameters:**
  - `search`: Filter by username, email, phone number, or workspace tenant name.
  - `role`: Filter by role (`organizer`, `staff`, `admin`).
  - `has_devices`: If `true` / `1`, returns only accounts with at least 1 registered FCM token.
- **Description:** Discovers users across all tenant schemas and queries their registered device tokens in their respective schema.
- **Response (200 OK):**
  ```json
  {
    "count": 12,
    "total_active_devices": 5,
    "provider_name": "FCMNotificationProvider",
    "results": [
      {
        "id": 4,
        "username": "organizer_demo",
        "email": "demo@guestflow.io",
        "phone": "+966512345678",
        "role": "organizer",
        "tenant_name": "Demo Events Co",
        "tenant_slug": "045c2a9c-2464-44b2-a40d-c07a01ca0bdc",
        "schema_name": "t__045c2a9c",
        "devices_count": 1,
        "devices": [
          {
            "id": 1,
            "platform": "android",
            "locale": "ar",
            "token_preview": "fXg2L_9a...b7Qx1",
            "last_seen_at": "2026-11-21T17:41:35Z",
            "app_version": "1.0.0"
          }
        ],
        "created_at": "2026-11-20T10:00:00Z"
      }
    ]
  }
  ```

### 9.9 FCM Payload Structure & LiveUpdate Scopes
All FCM multicast pushes dispatched by GuestFlow carry a structured `data` payload with string values and targeted LiveUpdate refresh scopes:
- **`data` payload keys:**
  - `type` (`string`): Notification type specification name (`staff_assigned`, `event_updated`, `event_cancelled`, `rsvp_digest`, `system_alert`).
  - `priority` (`string`): Priority level (`critical`, `normal`, `low`).
  - `refresh` (`string`): Comma-separated list of targeted client scopes to refresh (e.g. `"notifications,events,event:4,dashboard"`).
  - `title` (`string`): Localized or custom notification title.
  - `body` (`string`): Localized or custom notification body text.
  - `notification_id` (`string`, optional): In-app `Notification` database row ID.
  - `event_id` (`string`, optional): Associated event ID.
- **Refresh Scope Vocabulary:**
  - `notifications`: Reactive inbox list & unread badge counters.
  - `events`: Active events list and month/day calendar views.
  - `event:<id>`: Specific event details screen, live timers, and KPI metrics.
  - `event_guests:<id>`: Guests tab and attendees list for the specified event.
  - `tables:<id>`: Seating board and tables layout for the specified event.
  - `tasks`: Tasks list and shifts.
  - `staff`: Staff members directory and assignments.
  - `venues`: Venues hub and availability.
  - `dashboard`: High-level metrics and auto-scroll summary cards.

### 9.10 One-Device-Per-User Topology & Lifecycle Protocol
- **Strict 1:1 Active Device**: When calling `POST /api/notifications/devices/`, any existing device tokens for the authenticated user are pruned from the tenant DB (`Device.objects.filter(user=user).exclude(token=token).delete()`).
- **Device Token Reassignment**: If User B logs in on User A's phone, the token is automatically reassigned to User B and unregistered from User A.
- **Clean Unregister on Logout**: `POST /api/notifications/devices/unregister/` deletes the device token row upon user logout, followed by local FCM token deletion via `FirebaseMessaging.instance.deleteToken()`.
- **Single-Flight Mutex**: Mobile client enforces an async `Completer` lock so startup, login, and reconnect calls coalesce into exactly 1 HTTP request.
### 9.10 Asynchronous & Resilient Push Outbox Protocol (Super Admin)
- **Zero Synchronous Push Calls**: Web request handlers never communicate directly with Firebase. All notifications create a `NotificationDelivery` transactional outbox row in status `queued` and enqueue a Celery task with `transaction.on_commit`.
- **Endpoint:** `POST /api/public/admin/communication/fcm/send/`
- **Auth:** Authenticated Platform Super Admin (`IsAdmin`)
- **Description:** Enqueues a test push notification asynchronously via RabbitMQ + Celery. Returns immediately with HTTP 202 and delivery UUID.
- **Request Body:**
  ```json
  {
    "user_directory_id": 4,
    "type": "staff_assigned",
    "event_title": "Annual Technology Summit 2026",
    "event_id": 1,
    "locale": "ar",
    "title": "تم تعيينك لفعالية جديدة",
    "body": "تم تعيينك كعضو فريق في الفعالية: Annual Technology Summit 2026",
    "confirmed_count": 14,
    "declined_count": 2,
    "reason": "Administrative test dispatch"
  }
  ```
- **Response (202 Accepted):**
  ```json
  {
    "success": true,
    "status": "queued",
    "delivery_id": "4b5d2598-a3f1-4c12-88f5-932d0fbc7610",
    "message": "Notification 'staff_assigned' successfully enqueued for organizer_demo via RabbitMQ + Celery.",
    "target_user": {
      "id": 4,
      "username": "organizer_demo",
      "role": "organizer",
      "tenant_name": "Demo Events Co",
      "tenant_slug": "045c2a9c-2464-44b2-a40d-c07a01ca0bdc",
      "schema_name": "t__045c2a9c"
    },
    "registered_devices_count": 1,
    "inbox_notification_id": 62,
    "type": "staff_assigned",
    "enqueued_at": "2026-11-22T18:00:00Z"
  }
  ```

### 9.11 Admin Push Delivery Status & Outbox Management
- **Endpoint:** `GET /api/public/admin/communication/fcm/deliveries/{delivery_id}/?schema_name={schema}`
  - **Auth:** Authenticated Platform Super Admin (`IsAdmin`)
  - **Description:** Real-time polling endpoint to inspect delivery progress, attempts count, error code, and provider message ID.
  - **Response (200 OK):**
    ```json
    {
      "id": "4b5d2598-a3f1-4c12-88f5-932d0fbc7610",
      "status": "sent",
      "attempts": 1,
      "next_retry_at": null,
      "last_error_code": null,
      "last_error_message": null,
      "provider_message_id": "projects/events-802b5/messages/1732300000000000",
      "created_at": "2026-11-22T18:00:00Z",
      "sent_at": "2026-11-22T18:00:01Z",
      "expires_at": "2026-11-23T18:00:00Z",
      "device_token_preview": "c8vX9...3zQ1",
      "recipient_username": "organizer_demo",
      "schema_name": "t__045c2a9c",
      "notification_type": "staff_assigned",
      "title": "تم تعيينك لفعالية جديدة",
      "body": "تم تعيينك كعضو فريق في الفعالية: Annual Technology Summit 2026"
    }
    ```

- **Endpoint:** `GET /api/public/admin/communication/fcm/deliveries/?status={status}&schema_name={schema}&search={query}&limit=50`
  - **Auth:** Authenticated Platform Super Admin (`IsAdmin`)
  - **Description:** Lists recent outbox delivery records across all tenant workspaces with status filtering (`queued`, `sending`, `retrying`, `sent`, `failed`, `expired`).
  - **Response (200 OK):**
    ```json
    {
      "count": 1,
      "deliveries": [
        {
          "id": "4b5d2598-a3f1-4c12-88f5-932d0fbc7610",
          "tenant_slug": "045c2a9c-2464-44b2-a40d-c07a01ca0bdc",
          "schema_name": "t__045c2a9c",
          "tenant_name": "Demo Events Co",
          "recipient_username": "organizer_demo",
          "device_token_preview": "c8vX9...3zQ1",
          "notification_type": "staff_assigned",
          "title": "تم تعيينك لفعالية جديدة",
          "status": "sent",
          "attempts": 1,
          "last_error_code": "—",
          "last_error_message": "—",
          "provider_message_id": "projects/events-802b5/messages/1732300000000000",
          "created_at": "2026-11-22T18:00:00Z",
          "sent_at": "2026-11-22T18:00:01Z",
          "next_retry_at": null
        }
      ]
    }
    ```

- **Endpoint:** `POST /api/public/admin/communication/fcm/deliveries/{delivery_id}/retry/?schema_name={schema}`
  - **Auth:** Authenticated Platform Super Admin (`IsAdmin`)
  - **Description:** Manually resets a `failed` or stuck delivery to `queued`, resets attempts to 0, and re-enqueues `send_push_notification` Celery task immediately.
  - **Response (200 OK):**
    ```json
    {
      "success": true,
      "message": "Delivery '4b5d2598-a3f1-4c12-88f5-932d0fbc7610' re-enqueued for delivery.",
      "status": "queued",
      "id": "4b5d2598-a3f1-4c12-88f5-932d0fbc7610"
    }
    ```

---

## 10. Event Access Modes — Hosts & Event Passes (`/api/events/hosts/`, `/api/events/passes/`)

> **Note:** Phase 1 Core, Phase 2 Invitation Card Engine, Phase 3 Mobile Surfaces, and **Phase 4 MARASAM Invitations & Provider-Agnostic WhatsApp Outbox/Webhooks** are implemented & tested (`PlaceholderWhatsAppAdapter` active until WAAPI / WABA credentials are assigned).

### 10.1 Event Hosts (`/api/events/hosts/`)
- **Endpoints:** `GET / POST /api/events/hosts/` (supports `?event={id}` filter), `GET / PATCH / DELETE /api/events/hosts/{id}/`
- **Permissions:** `IsOrganizerOrOwner` (strictly blocked with `403 Forbidden` for Gate Staff / Supervisors).
- **Description:** Manages host contacts (never guests) for `event_pass` events. Normalizes `phone` to E.164 (default `+218`). All mutations return `MutationEnvelopeMixin` (`changes.event_hosts`, `deleted.event_hosts`) and write `ChangeLog` atomically.
- **Fields:** `id`, `event`, `name`, `phone`, `notes`, `version`, `updated_at`.

### 10.2 Event Passes (`/api/events/passes/`)
- **Endpoints:**
  - `GET / POST /api/events/passes/` (supports `?event={id}` filter), `GET / PATCH / DELETE /api/events/passes/{id}/`
  - `POST /api/events/passes/{id}/rotate/` — Issues new `token`, moves old token to `previous_token`, increments `version`, writes `ChangeLog`, returns mutation envelope (`event_passes`, `events`).
  - `POST /api/events/passes/{id}/revoke/` — Sets `revoked_at`, writes `ChangeLog`, returns mutation envelope.
  - `POST /api/events/passes/{id}/mark-sent/` — Sets `card_sent_at`, writes `ChangeLog`, returns mutation envelope.
- **Permissions & Privacy:** Organizers/Owners can CRUD and execute actions; Gate Staff can read passes only for assigned/supervised events and receive `host: null` and `card_sent_at: null`.
- **Fields:** `id`, `event`, `host`, `token` (UUID), `previous_token`, `qr_payload` (`GFP1:<uuid>`), `label`, `quota`, `valid_from`, `valid_until`, `revoked_at`, `entered_count`, `card_sent_at`, `version`, `updated_at`.

### 10.3 Event Access Mode Extensions (`EventViewSet` & `Sync`)
- **`Event`:** `access_mode` (`"event_pass"` | `"personal_invites"`, default `"personal_invites"`), `invitation_config` (`{template_id, palette_id, fields, message_text, message_lang}`, `<= 16 KB`, omitted/`{}` for Gate Staff), and `pass_summary` (`pass_count`, `active_count`, `entered_count`, `total_quota`).
- **`POST /api/events/events/wizard-submit/`:** Accepts `access_mode`, `invitation_config`, `hosts[]` (`name`, E.164 `phone`, `notes`), and `pass_config` (`quota?`, `valid_from?`, `valid_until?`, `separate_per_host`, `label?`). For `event_pass` mode, atomically creates `EventHost` rows and either one shared `EventPass` or one `EventPass` per host (splitting `quota` evenly across hosts when set) inside `transaction.atomic()`, returning `event_hosts` and `event_passes` in the `changes` envelope.
- **`POST /api/events/events/{id}/publish/`:** When `access_mode == "event_pass"` and the event has no passes yet, atomically creates a default general `EventPass` (`quota = expected_guests or venue.capacity`, `valid_from = date - 3h`, `valid_until = ends_at + 3h`), adds `venue_no_location` / `over_capacity` warnings when applicable, and returns `event_passes` in `changes`.
- **Delta & Bootstrap Sync (`/api/sync/bootstrap/`, `/api/sync/changes/`):** Registered `'event_hosts'` and `'event_passes'` in `SyncRegistry`; staff receive scoped passes without host PII and zero `event_hosts`.

---

## 11. Invitation Card Engine & Message Preview (`/api/invitations/`)

> **Auth & Permissions:** All endpoints require `IsAuthenticated` and `IsOrganizerOrOwner` (`403 Forbidden` for Gate Staff / Supervisors).

### 11.1 Static Template Catalog (`GET /api/invitations/templates/`)
- Returns `{ "schema": 1, "categories": [...], "templates": [...] }` across `wedding`, `graduation`, `general`, and `exhibition`, including `palettes[]`, `fields[]`, and `thumb_url`.
- Supports strong `ETag` (`If-None-Match` -> `304 Not Modified`, `0` DB queries).

### 11.2 Template Thumbnail (`GET /api/invitations/templates/{template_id}/thumb/`)
- Serves representative `360×540` `image/png` thumbnail with `ETag` (`304`) and `Cache-Control: private, max-age=86400`.

### 11.3 Live Card Preview (`POST /api/invitations/preview/`)
- **Throttle:** `30/min` per user (`PreviewRateThrottle` -> `429 Too Many Requests` when exceeded).
- **Request:** `{ "template_id", "palette_id?", "fields?", "event_id?", "sample_guest_name?", "message_lang?" }` (`400 Bad Request` on invalid template/palette/fields).
- **Response:** Rendered `image/png` at `540×810` cached by SHA-256 hash for `10 min`.

### 11.4 Cached Production Event Pass Card (`GET /api/invitations/events/{id}/pass-card/?pass_id=`)
- Renders or serves cached `1080×1620` PNG containing `GFP1:<pass_token>` QR and generic honorific line (zero guest PII). Supports `ETag` / `304 Not Modified`.

### 11.5 Cached Production Guest Card (`GET /api/invitations/events/{id}/guest-cards/{event_guest_id}/`)
- Renders or serves cached `1080×1620` PNG containing personalized `guest_name` and the guest's `qr_token` (`ECC Q`). Supports `ETag` / `304 Not Modified`.

### 11.6 Message Composer Preview (`POST /api/invitations/message-preview/`)
- **Request:** `{ "event_id?", "event_guest_id?", "template_id?", "fields?", "message_text?", "message_lang?", "sample_guest_name?" }`.
- Validates placeholders strictly against `{event_title} {guest_name} {date} {time} {venue_name} {address} {location_link} {host_names}` (`400` on unknown placeholders) and returns `{ "text": "...", "warnings": [...] }` (`venue_no_location` if venue coordinates are missing).

---

## 12. MARASAM WhatsApp Invitations Dispatch, Config & Webhooks

> **Provider Status:** Defaults to `PlaceholderWhatsAppAdapter` (`is_placeholder: true`, configurable via `WHATSAPP_PROVIDER=placeholder` or automatic fallback when Cloud credentials are blank) until WAAPI or Meta WABA credentials are assigned.

### 12.1 Bulk Send Invitations (`POST /api/invitations/events/{event_id}/send/`)
- **Auth & Mode:** `[IsAuthenticated, IsOrganizerOrOwner]`; rejects `event_pass` events (`400 Bad Request`). Supports `Idempotency-Key`.
- **Request:** `{ "guest_ids?": [int], "filter?": "unsent" | "failed" | "no_reply" | "all", "message_lang?": "ar" | "en" }` (max 500 per batch).
- **Behavior & Response (`200 OK`):** Creates `InvitationOutbox` rows, sets `EventGuest.whatsapp_status = "queued"`, dispatches `send_whatsapp_invitation_task` on `whatsapp` queue after commit, and returns `{ "queued_count", "skipped_count", "skipped", "provider", "is_placeholder", "outbox_ids", "changes": { "events": [...], "event_guests": [...] }, "deleted": {} }`.

### 12.2 Single Guest Resend (`POST /api/invitations/events/{event_id}/guests/{event_guest_id}/resend/`)
- **Auth & Idempotency:** `[IsAuthenticated, IsOrganizerOrOwner]` + `Idempotency-Key`.
- **Behavior:** Dispatches `qr_session_card` (`1080×1620` QR PNG + table + directions) when guest is confirmed within an active 24h session window, or `rsvp_template` otherwise; returns `message_kind` + `changes.event_guests`.

### 12.3 Delivery Statistics (`GET /api/invitations/events/{event_id}/delivery-stats/`)
- **Auth:** `[IsAuthenticated, IsOrganizerOrOwner]`.
- **Response:** `{ "event_id", "access_mode", "provider", "is_placeholder", "summary": { "total_guests", "not_sent", "queued", "sent", "delivered", "read", "failed", "confirmed", "declined", "pending" }, "deliveries": [...] }`.

### 12.4 Tenant Messaging Config (`GET / POST /api/invitations/messaging-config/`)
- **Auth:** `[IsAuthenticated, IsOrganizerOrOwner]`. Non-secret provider metadata only (`configured_provider`, `active_provider`, `is_placeholder`, `has_cloud_credentials`, `phone_number_id`, `waba_id`, `template_name`, `template_lang`). `POST` accepts `{ "provider": "placeholder" | "whatsapp_cloud" | "waapi", "template_name?", "template_lang?", "phone_number_id?", "waba_id?" }`.

### 12.5 Sandbox Webhook Simulator (`POST /api/invitations/events/{event_id}/simulate-webhook/`)
- **Auth & Guard:** `[IsAuthenticated, IsOrganizerOrOwner]`; returns `403 Forbidden` when live credentials are active (`is_placeholder=false` and `DEBUG=False`).
- **Request:** `{ "event_guest_id": int, "action": "confirm" | "decline" | "delivered" | "read" | "failed" }`.
- **Behavior:** Runs standard webhook pipeline (`confirm` updates `rsvp_status="confirmed"`, `rsvp_source="whatsapp"`, opens 24h session window, and queues `qr_session_card` dispatch; `delivered`/`read`/`failed` update `whatsapp_delivered_at`/`whatsapp_read_at`/`whatsapp_failed_at`) and returns `changes.event_guests`.

### 12.6 Public Provider Webhook (`GET / POST /api/public/webhooks/whatsapp/`)
- **Host:** Public domain URLConf (`core/urls_public.py`, `AllowAny`).
- **`GET` (Verification):** Validates `hub.mode=subscribe` & `hub.verify_token` (`WHATSAPP_VERIFY_TOKEN`), returning raw plain-text `hub.challenge` (`200 OK`) or `403 Forbidden`.
- **`POST` (Ingestion):** Parses Meta Graph / provider payloads, resolves tenant schema via `TenantMessagingEndpoint` (`phone_number_id`) or `MessagingDeliveryIndex` (`provider_message_id` / `context.id`), verifies HMAC `X-Hub-Signature-256` when configured (`403` on mismatch), and enqueues idempotent `process_whatsapp_webhook_task` (`202 Accepted`).

### 12.7 Messaging Readiness & Pacing (`GET /api/invitations/messaging/readiness/?event_id=`)
- **Auth:** `[IsAuthenticated, IsOrganizerOrOwner]`.
- **Response (`200 OK`):** `{ "ready": bool, "provider", "is_placeholder", "template_name", "reminder_template_name", "template_approved", "pacing_seconds_per_message": float, "estimated_seconds": int, "unit_cost_usd": float, "estimated_cost_usd": float, "estimated_live_cost_usd": float, "daily_cap": int, "used_today": int, "remaining_today": int, "messaging_tier": str, "quality_rating": "GREEN" | "YELLOW" | "RED", "in_quiet_hours": bool, "next_send_window_at": ISO8601 | null, "send_window": { "start": "HH:MM", "end": "HH:MM", "timezone": "Africa/Tripoli" }, "counts": { "total_guests", "valid_phones", "unsent", "no_reply", "failed", "opted_out" }, "checks": [{ "key", "ok", "label_ar", "label_en", "required" }] }`.

### 12.8 Invitation Campaigns (`GET / POST /api/invitations/events/{event_id}/campaigns/` & Detail / Controls)
- **Auth:** `[IsAuthenticated, IsOrganizerOrOwner]`; supports `Idempotency-Key` on `POST`.
- **`GET /campaigns/`:** Lists latest 20 `InvitationCampaign` records (`id`, `event_id`, `name`, `campaign_kind`, `reminder_after_days`, `target_filter`, `message_lang`, `status`, `scheduled_at`, `deferred_until`, `consent_accepted`, `pacing_seconds`, `estimated_remaining_seconds`, `total_targets`, `queued_count`, `sent_count`, `delivered_count`, `read_count`, `failed_count`, `started_at`, `completed_at`).
- **`POST /campaigns/`:** Accepts `{ "action_mode": "send_now" | "schedule" | "draft", "campaign_kind?": "initial" | "reminder_no_reply" | "reminder_day_before", "reminder_after_days?": int, "defer_over_cap?": bool, "filter?": "unsent" | "failed" | "no_reply" | "all", "guest_ids?": [int], "scheduled_at?": ISO8601, "consent_accepted": bool, "message_lang?", "name?" }`. Requires `consent_accepted: true` for `send_now` / `schedule` (`400 Bad Request`); returns `429 Too Many Requests` (`code: "daily_recipient_cap_reached"`) if `defer_over_cap: false` exceeds the daily unique-recipient cap, or `200 OK` / `201 Created` (`deferred_count`, `deferred_until`, `deferred_campaign_id`, `quiet_hours_delayed`, `quiet_hours_delay_seconds`).
- **Detail & Actions:** `GET /api/invitations/events/{event_id}/campaigns/{campaign_id}/`, `POST .../pause/`, `POST .../resume/`, `POST .../cancel/` (cancels queued/retrying outbox items and reverts queued `EventGuest.whatsapp_status` back to `"not_sent"` inside `changes.event_guests`). Triggers FCM notifications `invitation_campaign_completed` / `invitation_campaign_failed` upon terminal outbox completion.

### 12.9 EventGuest & Sync Summary Extensions
- **`EventSerializer` & `SyncEventSerializer`:** Exposed `send_window_start` (`09:00`), `send_window_end` (`22:00`), `send_timezone` (`Africa/Tripoli`). Added `"sent"` count (`whatsapp_status IN ('sent', 'delivered', 'read')`) to `guest_summary`.
- **`GuestSerializer`, `DirectoryGuestSerializer`, `SyncGuestSerializer`, `SyncEventGuestSerializer`:** Exposed `do_not_message` (`bool`), `opted_out_at`, `"whatsapp_delivered_at"`, `"whatsapp_read_at"`, `"whatsapp_failed_at"`, and `"rsvp_source"` (`manual` | `whatsapp` | `public_link`). Toggling `do_not_message` on directory guests propagates atomically to matching active/upcoming `EventGuest` rows inside the mutation envelope.

### 12.10 Phase 6 Platform Admin Monitoring & Security Controls
- **`GET /api/public/admin/communication/whatsapp/`:** Cross-tenant telemetry returning `summary` (including `opted_out`, `read`), `provider`, `tier_limits` (`quality_rating`, `messaging_tier`, `used_today`, `daily_cap`), `per_tenant` array, and `recent_alerts` (`whatsapp_error_spike` audit log events).
- **`PATCH /api/public/admin/communication/whatsapp/tenants/<schema_name>/`:** Updates `daily_recipient_cap`, `messaging_tier`, or `quality_rating` for a tenant and records `PlatformAuditLog` (`whatsapp.limits_updated`).
- **Security Hardening:** `WhatsAppPublicWebhookView` validates `WHATSAPP_WEBHOOK_REPLAY_WINDOW_SECONDS` (default `300s`, returns `403` on stale/future payloads); `EventPassCardView` & `EventGuestCardView` enforce `GuestCardRateThrottle` (`60/min`); `SensitiveDataFilter` redacts Bearer/Meta tokens, app secrets, and raw recipient phones across logs.

---

## 13. Organizer Self-Service Account Deletion & Recovery

- **Model (`tenants.models.AccountDeletionRequest`, `tenants.0011_account_deletion_request`):** Tracks two-stage workspace deletions in the `public` schema (`id` UUID, `tenant` FK `SET_NULL`, `tenant_slug_hash` SHA-256 prefix, `requested_at`, `scheduled_for`, `status`: `pending | cancelled | completed | failed`, `completed_at`, `error`, `attempts`, `last_step`, `previous_is_active`, `summary`). `Client` carries `deletion_requested_at` and `deletion_scheduled_for`. `PaymentVerification.tenant` changed from `CASCADE` to `SET_NULL`.
- **Stage A — Request Account Deletion (`POST /api/accounts/delete-account/`):**
  - **Auth / Headers:** `[IsAuthenticated]`, throttle `account_deletion` (`3/hour`), optional `Idempotency-Key` (`sync.idempotency`). Restricted to owner/organizer roles (`403 code: "forbidden"` for staff).
  - **Request Body:** `{ "confirm_text": "DELETE" | "حذف" }`.
  - **Guards:** Rejects non-matching confirmation word (`400 invalid_confirmation`) and active live events (`EventStatus.LIVE` -> `409 live_event_in_progress`).
  - **Side Effects:** Cancels pending `InvitationCampaign` / `InvitationOutbox` items, removes FCM `Device` registrations and marks pending `NotificationDelivery` rows failed, increments `token_version` for all tenant users (`401 token_revoked` on active devices), blacklists tenant refresh tokens, sets `Client.is_active = False` + `deletion_requested_at` / `deletion_scheduled_for` using `ACCOUNT_DELETION_GRACE_DAYS` (`7` default; `0` executes `finalize_account_deletion_request` immediately), and writes an anonymized `PlatformAuditLog` (`tenant.deletion_requested`).
  - **Response (`200 OK`):** `{ "detail": "...", "scheduled_for": ISO8601, "grace_days": int, "completed": bool }`.
- **Login Behavior During Grace Period (`POST /api/public/accounts/login/`, `POST /api/public/accounts/google-login/`):**
  - Owner/organizer credentials against a pending-deletion tenant return `403 Forbidden` with `{ "code": "account_deletion_pending", "scheduled_for": ISO8601, "detail": "..." }`.
  - Staff credentials against a pending-deletion tenant return `403 Forbidden` with `{ "code": "workspace_unavailable", "detail": "..." }`.
  - Both `/api/accounts/me/` and login payloads include `"has_usable_password": bool` and `"deletion_grace_days": int`.
- **Stage B Cancel — Organizer Self-Service (`POST /api/public/accounts/cancel-deletion/`):**
  - **Auth:** Public (`[]`). Accepts `{ "identifier": string, "password": string }` or `{ "google_id_token": string }`.
  - **Behavior:** Re-authenticates owner/organizer on a pending-deletion tenant (`403 workspace_unavailable` for staff, `400 no_pending_deletion` if none pending, `401 invalid_credentials` on mismatch), restores `Client.is_active` from `previous_is_active`, clears `deletion_requested_at`/`deletion_scheduled_for`, marks `AccountDeletionRequest.status = 'cancelled'`, and logs `tenant.deletion_cancelled`. Returns `200 OK` `{ "detail": "...", "cancelled": true }`.
- **Admin Endpoints (`/api/public/tenants/` & `/api/public/admin/`):**
  - `GET /api/public/tenants/` (`ClientSerializer`) now exposes `deletion_requested_at`, `deletion_scheduled_for`, and `latest_deletion_request`.
  - `DELETE /api/public/tenants/<uuid:slug>/` routes through shared `tenants.deletion_service.delete_tenant_completely(...)`.
  - `POST /api/public/admin/tenants/<uuid:slug>/cancel-deletion/` (`IsAdmin`): cancels a `pending` or `failed` deletion request, restores `Client.is_active`, and records `PlatformAuditLog`.








