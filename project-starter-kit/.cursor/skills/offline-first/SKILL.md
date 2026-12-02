---
name: "offline-first"
description: "Offline-first architecture with Drift + SQLite: local snapshot caching, transactional offline check-in, local authority model. Use for local persistence or offline capability work."
---

# Skill: Offline-First

## Purpose

Implement reliable offline operation for GuestFlow Gate Staff.

Offline functionality is a core product requirement.

---

## Local Database

Use SQLite through the project's approved database abstraction.

Recommended:

Drift + SQLite.

---

## Local Data

Cache:

- Events
- Guests
- Tables
- Tickets
- Check-ins
- Sync metadata

---

## Offline Check-in

Flow:

QR
↓
Local ticket lookup
↓
Local validation
↓
Local check-in transaction
↓
Sync queue
↓
UI result

No network request is required for the basic offline workflow.

---

## Local Transaction

Check-in and queue creation should be transactionally safe.

Avoid:

Check-in saved
but sync operation not queued.

Both should succeed or fail together.

---

## Local Authority

During offline operation:

Local database is authoritative for the downloaded event snapshot.

After synchronization:

Backend remains authoritative.

---

## Conflicts

Conflicts must be detected and handled explicitly.

Never silently overwrite conflicting check-ins.
