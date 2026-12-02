---
name: project-blueprint-sync
description: "Context optimization and documentation synchronization: always read blueprint.md / doc/project-blueprint.md before tasks and update them immediately after code or architecture changes."
---

# Skill: Project Blueprint & Context Synchronization

## Purpose
Ensure agents maintain context efficiency and keep project documentation in sync with codebase changes without reading all project files repeatedly.

---

## Blueprint Source File
- Primary Path: `doc/project-blueprint.md`
- Root Reference: `blueprint.md`

---

## Workflow Rules

### 1. Before Task Execution (Context Optimization)
- **Always read `doc/project-blueprint.md` (or `blueprint.md`) FIRST.**
- Extract existing file paths, package dependencies, tools, backend APIs, and current feature state from the blueprint.
- Avoid re-scanning or re-reading the entire project directory tree unless specifically required.

### 2. After Task Execution (Mandatory State Maintenance)
- **Immediately after completing any coding task, bug fix, feature, screen, or tool change**, update `doc/project-blueprint.md` AND `blueprint.md`.
- Document:
  - Added, updated, or removed files.
  - Implemented components, screens, or endpoints.
  - Installed packages or updated tools.
  - Current completion status of modules.
