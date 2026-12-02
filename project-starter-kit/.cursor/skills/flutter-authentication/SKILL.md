---
name: "flutter-authentication"
description: "Secure JWT sessions, secure storage, splash restore flow, role routing, logout, expired-session handling. Use for any login/session/routing work."
---

# Skill: Flutter Authentication

## Purpose

Implement secure authentication and role routing.

---

## Flow

Splash
↓
Restore Session
↓
Validate Token
↓
Refresh if necessary
↓
Determine User Role
↓
Route

---

## Roles

ADMIN
ORGANIZER
GATE_STAFF

The backend is authoritative for role information.

---

## Storage

Use secure storage for sensitive authentication credentials.

---

## Logout

Logout must:

- clear session
- clear sensitive state
- invalidate local authentication state
- redirect to login

---

## Expired Session

The application must gracefully handle expiration.

Do not repeatedly redirect between screens.

---

## Authorization

Route guards improve UX.

They do not replace backend authorization.
