# GuestFlow — Documentation & Blueprint Maintenance Rules

Documentation is an essential part of implementation. 

---

# Mandatory Blueprint Protocol (CRITICAL FOR AGENTS)

The project blueprint file is located at:
- `doc/project-blueprint.md` (and mirrored at `blueprint.md` in the project root)

### 1. Reading Protocol (Before Task)
- **ALWAYS read `doc/project-blueprint.md` (or `blueprint.md`) FIRST** before planning or executing any task.
- Use the blueprint file to inspect existing project tools, packages, dependencies, file paths, and current feature state.
- **DO NOT** scan or re-read all project files repeatedly. The blueprint contains the authoritative current state.

### 2. Writing Protocol (After Coding)
- **IMMEDIATELY AFTER coding or making any changes to the app**, update `doc/project-blueprint.md` and `blueprint.md`.
- Document:
  - New or modified files and directories.
  - New modules, screens, widgets, endpoints, models, or services.
  - New tools, dependencies, or configuration changes.
  - Updated architectural decisions or database schema changes.
- The blueprint must accurately reflect the **current implemented state** (do not mark planned features as implemented).

---

# Required Project Documentation

Maintain the following documentation files under `doc/`:

```
doc/
├── PRD.md
├── PRODUCT_OVERVIEW.md
├── project-blueprint.md   <-- Main state & architecture blueprint (read first, update after coding)
├── API_DOCUMENTS.md       <-- API endpoints & request/response contracts
├── MOBILE_ARCHITECTURE.md
├── UI_UX_GUIDELINES.md
└── DESIGN_SYSTEM.md
```

---

# When Documentation Must Change

Update documentation when:
- Any code or feature is implemented, updated, or deleted.
- Architecture or directory structure changes.
- API endpoints or payload definitions change.
- Database models or local storage schema change.
- New packages or dependencies are added to `requirements.txt`, `pubspec.yaml`, or `package.json`.
- Offline or sync behavior changes.

---

# Code Comments

Comments should explain:
- Why something exists.
- Why a non-obvious decision was made.
- Important business rules.

Do not write comments that simply repeat the code.
