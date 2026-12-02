---
name: flutter-performance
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
- **`isDark` branching in widgets**: Never use `Theme.of(context).brightness == Brightness.dark` or `isDark ? colorA : colorB` inside widget build methods. In list views (e.g. guests, events, tasks, staff), evaluating brightness and creating ad-hoc Color objects in each item build method causes frame drops, micro-allocations, and redundant lookups.
- **Rely on Pre-computed `context.colors`**: Rely strictly on `context.colors`, which resolves once from the `ThemeData` extension populated by `AdaptiveTheme`. Root-level theme switching avoids per-widget conditional overhead entirely.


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
