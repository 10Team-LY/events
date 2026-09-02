# GuestFlow Mobile Skills Index

This folder contains the Flutter mobile team skills for the GuestFlow mobile application (architecture, design, and structure).

## Available Skills

| Skill | Description | When to Use |
|-------|-------------|-------------|
| `flutter-architecture` | Feature-first Clean Architecture | Designing features, layers, repositories, refactoring `lib/` |
| `flutter-ui-ux` | Premium event-management UI/UX | Building/reviewing screens, widgets, design system, RTL |
| `flutter-state-management` | Riverpod state management | Wiring screens to data, application state |
| `flutter-networking` | Dio REST client + JWT handling | API integration, interceptors, error mapping |
| `flutter-authentication` | Secure JWT sessions and role routing | Login, session restore, logout, route guards |
| `offline-first` | Drift/SQLite local-first architecture | Local persistence, offline capability |
| `synchronization` | Sync queue, retries, conflicts | Sync pipeline work |
| `qr-checkin` | High-performance QR gate check-in | Scanner/check-in features |
| `flutter-localization` | English/Arabic + RTL | User-facing strings, locale behavior |
| `flutter-testing` | Unit/widget/integration testing | Writing or running tests |
| `flutter-performance` | Scanner/list/db/memory performance | Optimizing or profiling |

## Recommended Loading Order

1. `flutter-architecture`
2. `flutter-ui-ux`
3. `flutter-state-management`
4. `flutter-networking`
5. `flutter-authentication`
6. `offline-first`
7. `synchronization`
8. `qr-checkin`
9. `flutter-localization`
10. `flutter-testing`
11. `flutter-performance`

## Workflows

Common task workflows are available in `workflows/`: new-feature, new-screen, api-integration, offline-feature, qr-checkin, testing, release.

## Source Documents

The product documentation remains the source of truth:

- `doc/project-blueprint.md`
- `doc/PRD.md`
- `doc/API_DOCUMENTS.md`

These skills define engineering behavior and quality rules; they do not replace the product docs.
