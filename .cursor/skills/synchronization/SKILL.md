---
name: "synchronization"
description: "Sync queue design, explicit states, controlled retries, idempotency, connectivity triggers, conflict handling. Use for sync pipeline work."
---

# Skill: Synchronization

## Purpose

Synchronize offline mobile operations with the GuestFlow backend.

---

## Sync Queue

Each pending operation should contain enough information to:

- identify the operation
- identify the entity
- retry
- detect duplicates
- track failure
- record server acknowledgement

---

## States

Use explicit states:

PENDING
PROCESSING
SYNCED
FAILED
CONFLICT

---

## Retry

Use controlled retries.

Do not create infinite retry loops.

---

## Idempotency

Synchronization requests should be designed to tolerate
duplicate attempts.

The backend should provide idempotency support where applicable.

---

## Connectivity

When connectivity is restored:

1. Detect connection.
2. Trigger synchronization.
3. Process pending operations.
4. Handle failures.
5. Update local state.
6. Inform the user.

---

## Conflict

Possible conflict:

Two devices check in the same guest while offline.

The mobile application must not pretend both are globally valid.

The backend must resolve final authority.

The UI should clearly represent synchronization conflicts.
