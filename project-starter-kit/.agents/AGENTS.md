# Workspace Rules — GuestFlow Mobile & Platform (Flutter / Django / Web)

Please adhere to the rules defined in `rules/`.

## Core Rules for AI Agents

1. **Context & Token Management (ALWAYS READ FIRST)**
   - **ALWAYS read `blueprint.md` or `doc/project-blueprint.md` FIRST for project context, tools, and file structure instead of scanning or analyzing the codebase repeatedly.**
   - ALWAYS read `doc/PRD.md` before inventing product behavior.
   - ALWAYS consult `doc/API_DOCUMENTS.md` for API endpoint contracts and specifications.

2. **Post-Coding State Update (MANDATORY)**
   - **IMMEDIATELY AFTER coding or making changes to the application**, you MUST modify and update `blueprint.md` and `doc/project-blueprint.md` with:
     - Updated file structure and new/modified files.
     - Implemented features, tools, packages, and components.
     - Current state of the application modules.

## Project skills

Load and follow the matching skill in `skills/` before implementing, reviewing, testing, or documenting mobile work.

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
12. `solid-principles`
13. `provider-agnostic-integration-architecture`
14. `bulk-operations`

## Workflows

Follow the matching workflow in `workflows/` when performing common tasks:
- `new-feature.md`
- `new-screen.md`
- `api-integration.md`
- `offline-feature.md`
- `qr-checkin.md`
- `testing.md`
- `release.md`
