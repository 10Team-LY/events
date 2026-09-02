---
name: "flutter-state-management"
description: "Riverpod state management patterns: providers, controllers, async state, session/scanner/sync state. Use when wiring screens to data or managing application state."
---

# Skill: Flutter State Management

## Technology

Use Riverpod.

---

## State Categories

### Authentication

- Current session
- User
- Role
- Authentication status

### Organizer

- Events
- Guests
- Tables
- Attendance

### Gate Staff

- Selected event
- Scanner state
- Check-in state
- Offline state
- Sync state

---

## Async State

Represent:

loading
data
error

explicitly.

---

## Controllers

Controllers coordinate user actions.

They should not contain:

- UI rendering
- raw SQL
- direct HTTP implementation

---

## Providers

Prefer small focused providers.

Avoid a single global provider containing the entire application state.
