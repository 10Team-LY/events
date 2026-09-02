---
name: "flutter-performance"
description: "Performance engineering: scanner latency, large lists, SQLite indexing, rebuild avoidance, memory disposal, release-mode verification. Use when optimizing or profiling."
---

# Skill: Flutter Performance

## Priority

Performance is especially important for Gate Staff.

---

## Scanner

Target a fast:

Scan
→ Validation
→ Result

experience.

---

## Lists

For large guest lists:

- Lazy loading
- Pagination where appropriate
- Efficient local queries
- Avoid unnecessary rebuilds

---

## SQLite

Use indexed queries for frequent operations.

Especially:

- ticket lookup
- guest lookup
- event lookup
- check-in status

---

## UI

Avoid:

- unnecessary rebuilds
- expensive calculations in build()
- oversized images
- excessive animations

---

## Memory

Dispose:

- controllers
- streams
- camera resources
- subscriptions

when no longer required.

---

## Release

Performance must be evaluated in release/profile builds,
not only debug mode.
