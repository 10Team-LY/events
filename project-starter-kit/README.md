# Project Starter Kit (Full UI/UX, Procedures, Skills & Architecture)

This self-contained folder packages the complete **UI/UX Design System**, **AI & Engineering Procedures**, **Rules, Skills & Workflows**, and **Reusable Mobile (Flutter) + Web (Next.js) Foundation** extracted from the GuestFlow / MARASEM project so you can bootstrap a brand-new project with identical quality and structure.

---

## Folder Contents

- **`AGENTS.md`** — Root workspace rules enforcing the blueprint-first & post-coding-update protocol.
- **`blueprint.md` & `doc/project-blueprint.md`** — Starter blueprint templates.
- **`doc/UI_UX_DESIGN_SYSTEM.md`** — Complete color tokens (Light + Charcoal Dark Mode), typography, spacing, radius, RTL/LTR standards, shell/nav/FAB layout, and widget catalog.
- **`doc/PROCEDURES_AND_SKILLS.md`** — Full guide to all rules, 15 skills, 7 workflows, and pre/post-task procedures.
- **`doc/FULL_PROJECT_STRUCTURE.md`** — Complete target directory tree across mobile, web, backend, and docs.
- **`.agents/`, `.cursor/`, `.agent/`** — Exact copies of all rules, skills, and workflows for Antigravity, Cursor, and mobile playbooks.
- **`mobile/`** — Flutter theme tokens, `ShellInsets`, `AppPageTransition`, 25+ reusable UI widgets, `l10n` ARB templates, feature-first Clean Architecture skeleton, and reference shell files.
- **`web/`** — Next.js App Router + Tailwind CSS Charcoal/Brand tokens, `globals.css`, dashboard layout, `AppSidebar`, `AppHeader`, and `MetricCard`.

---

## How to Start a New Project from This Folder

1. **Copy this folder** to your new project directory and rename it (e.g., `MyNewProject/`).
2. **Initialize your docs:**
   - Rename `doc/PRD.template.md` → `doc/PRD.md` and fill in product roles & workflows.
   - Rename `doc/API_DOCUMENTS.template.md` → `doc/API_DOCUMENTS.md`.
   - Update `blueprint.md` and `doc/project-blueprint.md` with your project name and initial modules.
3. **Bootstrap Flutter Mobile (`/mobile/<app_name>`):**
   - Run `flutter create <app_name>` inside `mobile/`.
   - Merge `mobile/pubspec.dependencies.yaml` into `pubspec.yaml` (and enable `flutter: generate: true`).
   - Copy `mobile/lib/` into `mobile/<app_name>/lib/`.
   - **Important import note:** The core theme & widget files in this kit use `package:material_ui/material_ui.dart` (Flutter 3.50.1+ compatibility). If your new project targets standard Flutter (`package:flutter/material.dart`), replace `package:material_ui/material_ui.dart` with `package:flutter/material.dart` (and remove `LegacyMaterialBridge` wrappers if not using `material_ui`).
   - Update package imports in `app_navigation_constants.dart`, `app_logo.dart`, `app_phone_field.dart`, and `app_toast.dart` from `package:events/...` or relative `l10n` paths to match your new app package name.
   - Review `mobile/lib/src/core/widgets/reference/` (`custom_bottom_nav_bar.dart`, `more_menu_bottom_sheet.dart`, `global_connectivity_banner.dart`, `sync_freshness_subtitle.dart`, `home_screen_shell_reference.dart`, and `mobile/lib/app.reference.dart`) and wire them to your new project's `AuthProvider`, `NavigationProvider`, `AppRouter`, and `AppDatabase`.
4. **Bootstrap Next.js Web (`/web/<portal_name>`):**
   - Create a Next.js App Router TypeScript app (`npx create-next-app@latest`).
   - Copy `web/tailwind.config.ts`, `web/app/globals.css`, `web/app/(dashboard)/layout.tsx`, and `web/components/layout/*`.
   - Update `AppSidebar.tsx` navigation sections and `AppHeader.tsx` auth hook to match your web app.
5. **Start building with AI agents:**
   - Because `AGENTS.md`, `.agents/`, `.cursor/`, and `.agent/` are already in place, any AI coding agent working in the new folder will automatically follow the exact same procedures, UI/UX standards, and skills.
