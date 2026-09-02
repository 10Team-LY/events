---
name: "flutter-ui-ux"
description: "Premium event-management UI/UX for Organizer and Gate Staff: design system usage, screen states, responsive layout, RTL. Use when building or reviewing screens and widgets."
---

# Skill: Flutter UI/UX

## Purpose

Create the GuestFlow mobile experience with a premium event-management UX.

---

## Design Principles

GuestFlow should communicate:

- Trust
- Elegance
- Speed
- Simplicity

---

## Organizer UX

Focus on:

- Dashboard overview
- Events
- Guests
- Tables
- Invitations
- Attendance

---

## Gate Staff UX

Focus on:

- Event readiness
- Scanner
- Fast validation
- Clear result
- Offline status
- Synchronization

---

## Scanner Result

Provide distinct states:

VALID
ALREADY_USED
INVALID
WRONG_EVENT
OFFLINE_SUCCESS
SYNC_PENDING

---

## UX States

Every data-driven screen should consider:

Loading
Success
Empty
Error
Offline

---

## Responsive Layout

Do not rely on fixed dimensions.

Use:

- LayoutBuilder
- MediaQuery where appropriate
- Flexible
- Expanded
- Slivers where useful

---

## RTL

All UI must support Arabic RTL.

Never manually reverse icons or layout logic without a clear reason.
