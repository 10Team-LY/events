# Workspace Rules — GuestFlow Mobile (Flutter)

This workspace is currently focused on the **Flutter mobile application** (architecture, design, and structure).

Please adhere to the rules defined in `.agents/rules/` and `.cursor/rules/`.

- ALWAYS read `doc/project-blueprint.md` for project context instead of analyzing the codebase.
- ALWAYS read `doc/PRD.md` before inventing product behavior.
- ALWAYS consult and maintain `doc/API_DOCUMENTS.md` for API endpoint contracts and specifications.

## Project skills

Load and follow the matching skill in `.agents/skills/`, `.cursor/skills/`, `.trae/skills/`, or `.agent/.skills/` before implementing, reviewing, testing, or documenting mobile work.

Recommended order:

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

Follow the matching workflow in `.agents/workflows/` when performing common tasks:

- `new-feature.md`
- `new-screen.md`
- `api-integration.md`
- `offline-feature.md`
- `qr-checkin.md`
- `testing.md`
- `release.md`

## Structure

```
.agents/
├── rules/       HOW THE ENGINEER MUST WORK
├── skills/      WHAT THE ENGINEER KNOWS HOW TO DO
└── workflows/   HOW TO PERFORM COMMON TASKS

doc/             WHAT GUESTFLOW IS + CURRENT PROJECT STATE
mobile/          WHAT HAS ACTUALLY BEEN IMPLEMENTED
```
