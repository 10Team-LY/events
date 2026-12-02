---
name: qr-checkin
description: "High-performance QR gate check-in: scanner setup, validation flow, result states, anti-double-scan, feedback. Use for scanner/check-in features."
---

# Skill: QR Check-in

## Purpose

Implement the high-performance GuestFlow gate check-in workflow.

---

## Scanner

Use the project's approved QR scanner package.

Optimize for:

- Fast detection
- Minimal UI delay
- Camera stability
- Duplicate scan prevention

---

## Flow

Scan
↓
Decode
↓
Validate
↓
Find ticket
↓
Check event
↓
Check status
↓
Check companions
↓
Record check-in
↓
Show result

---

## Result States

VALID
ALREADY_USED
INVALID
WRONG_EVENT
OFFLINE_SUCCESS
SYNC_PENDING
CONFLICT

---

## Anti-Double-Scan

Prevent accidental repeated scanner callbacks.

A successful scan should temporarily lock or debounce scanning
while the result is processed.

---

## Feedback

Valid:

- Positive visual state
- Appropriate sound
- Optional haptic feedback

Invalid:

- Clear warning
- Warning sound
- Clear explanation

Already used:

- Strong duplicate warning
- Guest details if permitted

---

## Performance

Do not perform unnecessary:

- network requests
- database queries
- widget rebuilds
- animations

during scanning.

---

## Security

Never trust raw QR content.

QR tokens must be validated according to the backend/local ticket
validation contract.

---

## Conflict Resolution & Check-in Undo Pattern

1. **Earliest Scan Wins Conflict Resolution:**
   - When an offline scan batch is synchronized (`POST /api/events/check-in/sync/`), multiple devices might have scanned the same guest.
   - If an incoming offline scan has a `scanned_at` timestamp earlier than the existing check-in record, the earlier scan overwrites the check-in time and gate metadata as authoritative.
   - If the incoming scan is later, the server returns `status: "duplicate"` alongside original scan details (`original_staff_name`, `original_gate_name`, `original_scanned_at`) without erroring out.

2. **Duplicate Scan Inspection Sheet:**
   - When an attendee presents an already-scanned ticket, display a frosted bottom sheet explaining:
     - Exact timestamp when first scanned.
     - Gate / entrance name where first scanned.
     - Staff member name who performed the first scan.

3. **Gated Check-in Undo Window:**
   - Field gate staff (`role='staff'`) are permitted a strict 60-second window to undo an accidental check-in directly from the scanner or manual lookup.
   - After 60 seconds, staff cannot undo to prevent fraudulent entry manipulation; supervisors and organizers maintain unrestricted undo privileges.
   - Undoing check-in soft-deletes the check-in log and logs a `ChangeLog` entry for cross-device propagation.

