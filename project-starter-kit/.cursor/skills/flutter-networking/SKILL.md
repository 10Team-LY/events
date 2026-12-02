---
name: "flutter-networking"
description: "Dio-based REST client: base configuration, JWT interceptors, token refresh, HTTP-to-app error mapping, retry strategy. Use when integrating or debugging API communication."
---

# Skill: Flutter Networking

## Technology

Use Dio for HTTP communication.

---

## API Client

Centralize:

- Base URL
- Headers
- Authentication
- Timeouts
- Error mapping
- Interceptors

---

## JWT

Handle:

- Access token
- Refresh token
- Expiration
- Refresh failure
- Logout

through a centralized authentication mechanism.

---

## Errors

Map HTTP errors to application-level errors.

Examples:

401 → Authentication error
403 → Permission error
404 → Not found
409 → Conflict
422 → Validation error
429 → Rate limited
5xx → Server error

---

## Retry

Retries must be intentional.

Do not blindly retry all requests.

Read/write operations require different retry strategies.

---

## Offline

Network failure must not automatically mean business failure
for offline-supported operations.
