# GuestFlow Mobile — Testing Rules

## Testing Philosophy

Tests must protect business behavior, not simply increase coverage numbers.

---

# Unit Tests

Use unit tests for:

- Use cases
- Validators
- Business rules
- Synchronization logic
- Repository logic
- Ticket validation
- Companion calculations

---

# Widget Tests

Use widget tests for:

- Login
- Event cards
- Guest forms
- Scanner result states
- Attendance widgets
- Sync UI

---

# Integration Tests

Use integration tests for:

- Authentication flow
- Role routing
- Event selection
- QR check-in flow
- Offline check-in
- Synchronization

---

# Critical Scenarios

The following scenarios must have tests:

1. Valid QR
2. Invalid QR
3. Wrong event QR
4. Already checked-in guest
5. Offline check-in
6. Failed synchronization
7. Retry synchronization
8. Duplicate synchronization
9. Connectivity restoration
10. Role-based access

---

# Offline Tests

Offline functionality must be tested without relying on a real
internet connection.

Test:

- local reads
- local writes
- queued operations
- retries
- conflict handling
- server acknowledgement

---

# Test Quality

Do not mock everything unnecessarily.

Use realistic test fixtures.

Tests must be deterministic.

Avoid tests that depend on real production APIs.
