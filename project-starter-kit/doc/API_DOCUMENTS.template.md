# <Project Name> — API Documentation

## 1. Conventions
- **Base URL:** `/api/`
- **Authentication:** `Authorization: Bearer <access_token>`
- **Idempotency:** `Idempotency-Key: <uuid-v4>` on critical/offline-capable mutations
- **Mutation Envelope Standard:**
  ```json
  {
    "data": {},
    "changes": {},
    "deleted": {},
    "cursor": "..."
  }
  ```

## 2. Health & Auth Endpoints
- `GET /api/health/ready/` → `200 {"status": "ok"}`
- `POST /api/public/accounts/login/`
- `POST /api/public/accounts/refresh/`
- `GET /api/accounts/me/`

## 3. Sync Endpoints
- `GET /api/sync/bootstrap/`
- `GET /api/sync/changes/?cursor=...`
