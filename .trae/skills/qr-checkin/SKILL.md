---
name: "qr-checkin"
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
