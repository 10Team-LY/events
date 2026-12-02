# Workspace Rules — GuestFlow Mobile & Platform (Flutter / Django / Web)

This workspace contains the GuestFlow platform (Flutter mobile app, Django REST backend, Next.js web).

## Core Rules for AI Agents

1. **Context & Token Management (ALWAYS READ FIRST)**
   - **ALWAYS read `blueprint.md` / `doc/project-blueprint.md` BEFORE starting any task or writing code.**
   - Do NOT scan or re-read the entire project directory repeatedly. Rely on `blueprint.md` / `doc/project-blueprint.md` as the absolute source of truth for current project architecture, tools, packages, file structure, and implemented modules.
   - ALWAYS read `doc/PRD.md` before inventing product behavior.
   - ALWAYS consult `doc/API_DOCUMENTS.md` for API endpoint contracts and specifications.

2. **State Maintenance & Post-Coding Document Updates (MANDATORY)**
   - **IMMEDIATELY AFTER completing any coding task, bug fix, feature implementation, or file modification**, you MUST update `blueprint.md` and `doc/project-blueprint.md`.
   - Update `blueprint.md` with:
     - Any newly created or modified files/directories.
     - Implemented features, endpoints, or UI screens.
     - Installed packages, tools, or dependencies.
     - Current state of completed vs pending modules.
   - If API endpoints changed, update `doc/API_DOCUMENTS.md` as well.

## Project Skills & Workflows

Adhere to the rules defined in `.agents/rules/` and `.cursor/rules/`.

Load and follow the matching skill in `.agents/skills/` before implementing work:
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

Follow the matching workflow in `.agents/workflows/`:
- `new-feature.md`
- `new-screen.md`
- `api-integration.md`
- `offline-feature.md`
- `qr-checkin.md`
- `testing.md`
- `release.md`
