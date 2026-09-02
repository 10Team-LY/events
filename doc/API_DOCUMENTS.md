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
- **Description:** Authenticates user and returns JWT token pair along with basic user profile, role, and the tenant slug.
- **Request Body:**
  ```json
  {
    "username": "organizer_user",
    "password": "secure_password"
  }
  ```
- **Response (200 OK):**
  ```json
  {
    "access": "<jwt_access_token>",
    "refresh": "<jwt_refresh_token>",
    "role": "organizer",
    "user_id": 1,
    "username": "organizer_user",
    "tenant_slug": "123e4567-e89b-12d3-a456-426614174000"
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

### 1.3 User Profile (`me`)
- **Endpoint:** `GET /api/accounts/users/me/`
- **Auth:** Authenticated
- **Response (200 OK):**
  ```json
  {
    "id": 1,
    "username": "organizer_user",
    "email": "organizer@example.com",
    "first_name": "John",
    "last_name": "Doe",
    "phone_number": "+1234567890",
    "role": "organizer",
    "created_by": null,
    "date_joined": "2026-08-18T12:00:00Z",
    "is_active": true
  }
  ```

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

### 2.1 Events Management (`/api/events/events/`)
- **Endpoints:**
  - `GET /api/events/events/` (List organizer's events)
  - `POST /api/events/events/` (Create event)
  - `GET /api/events/events/{id}/` (Retrieve event with stats)
  - `PUT/PATCH /api/events/events/{id}/` (Update event)
  - `DELETE /api/events/events/{id}/` (Delete event)
- **Permissions:** Organizer (Full CRUD), Staff (Read-Only for organizer's events).
- **Create Event Request Body (`POST /api/events/events/`):**
  ```json
  {
    "title": "Annual Gala Dinner 2026",
    "description": "Exclusive celebration and awards gala.",
    "date": "2026-10-15T19:00:00Z",
    "venue_name": "Grand Palace Ballroom",
    "venue_address": "123 Royal Ave, Metropolis",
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
    "venue_name": "Grand Palace Ballroom",
    "venue_address": "123 Royal Ave, Metropolis",
    "is_active": true,
    "created_at": "2026-08-18T14:00:00Z",
    "guest_count": 0,
    "confirmed_count": 0,
    "checked_in_count": 0
  }
  ```

---

### 2.2 Table Management (`/api/events/tables/`)
- **Endpoints:**
  - `GET /api/events/tables/?event={event_id}` (List tables, optionally filtered by event)
  - `POST /api/events/tables/` (Create table)
  - `GET /api/events/tables/{id}/` (Retrieve table)
  - `PUT/PATCH /api/events/tables/{id}/` (Update table)
  - `DELETE /api/events/tables/{id}/` (Delete table)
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

### 2.3 Guest Management (`/api/events/guests/`)
- **Endpoints:**
  - `GET /api/events/guests/?event={event_id}` (List guests)
  - `POST /api/events/guests/` (Create guest)
  - `GET /api/events/guests/{id}/` (Retrieve guest)
  - `PUT/PATCH /api/events/guests/{id}/` (Update guest)
  - `DELETE /api/events/guests/{id}/` (Delete guest)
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
    "confirmed_at": null,
    "created_at": "2026-08-18T14:30:00Z"
  }
  ```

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
