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
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000",
    "permissions": [
      "dashboard.read",
      "events.read",
      "guests.read",
      "guests.write",
      "tasks.read"
    ],
    "first_name": "Sarah",
    "last_name": "Connor",
    "phone_number": "+1234567890"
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
- **Description:** Invoked when guest clicks "Confirm RSVP" on the invitation page.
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

### 2.5 Gate Check-in (`/api/events/check-in/`)
- **Endpoint:** `POST /api/events/check-in/`
- **Auth:** Authenticated (Gate Staff or Organizer)
- **Description:** Scans QR code and checks in guest with anti-double-scan database locking (`select_for_update`).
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
- **Response (200 OK):**
  ```json
  {
    "detail": "Staff assigned successfully.",
    "event_id": 1,
    "assigned_staff_ids": [42, 45]
  }
  ```

---

### 2.9 Tasks & Shifts API (`/api/events/tasks/`)
- **Endpoints:**
  - `GET /api/events/tasks/?event={event_id}` (List tasks)
  - `POST /api/events/tasks/` (Create task - Owner/Manager)
  - `PATCH /api/events/tasks/{id}/` (Toggle completed or reassign)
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

---

### 2.10 Offline / Bulk Gate Check-in Synchronization (`/api/events/check-in/sync/`)
- **Endpoint:** `POST /api/events/check-in/sync/`
- **Auth:** Authenticated (Gate Staff or Organizer)
- **Description:** Idempotent bulk sync endpoint for offline scanner check-ins. Accepts an array of scans performed while disconnected. Uses `idempotency_key` and database locking to prevent duplicate check-in entries across devices.
- **Request Body:**
  ```json
  {
    "device_id": "pixel-7-gate-a",
    "sync_timestamp": "2026-10-25T19:30:00Z",
    "checkins": [
      {
        "idempotency_key": "c3e981f2-1b12-4f32-8495-234293481023",
        "qr_token": "aBcD1234EfGh5678",
        "companions_count": 1,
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
        "guest_name": "Sarah Connor",
        "message": "Checked in successfully."
      }
    ]
  }
  ```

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

---

### 5.3 Guest Groups API (`/api/guests/groups/`)
- **Endpoints:**
  - `GET /api/guests/groups/`: List all groups with annotated `member_count`.
  - `POST /api/guests/groups/`: Create group (`name`, `color`, `description`).
  - `PATCH /api/guests/groups/{id}/`: Update group details.
  - `DELETE /api/guests/groups/{id}/`: Delete group (contacts are preserved).
  - `POST /api/guests/groups/{id}/add-members/`: Add guest IDs `{"guest_ids": [1, 2, 3]}`.
  - `POST /api/guests/groups/{id}/remove-members/`: Remove guest IDs `{"guest_ids": [1, 2]}`.
  - `POST /api/guests/groups/{id}/set-members/`: Batch overwrite group members `{"guest_ids": [1, 2, 3]}`.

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
- **Response (200 OK):** Serialized staff record with updated `assigned_events`.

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



