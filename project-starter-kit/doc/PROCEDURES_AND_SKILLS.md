# Procedures, Rules, Skills & Workflows Guide

This starter kit preserves the complete AI-assisted & senior-engineering workflow from the reference project so every new project starts with the exact same discipline, guardrails, and architectural consistency.

---

## 1. Mandatory Agent / Developer Procedure

### Phase A — Before Writing Any Code (Context Optimization)
1. **Read `blueprint.md` / `doc/project-blueprint.md` FIRST.**
   - Treat it as the single source of truth for architecture, packages, implemented screens, and database schemas.
   - Do not scan the entire repository repeatedly.
2. **Read `doc/PRD.md`** before inventing product behavior.
3. **Read `doc/API_DOCUMENTS.md`** for exact endpoint contracts.
4. **Read matching rules in `.agents/rules/`** and **matching skills in `.agents/skills/`**.
5. **Follow the matching checklist in `.agents/workflows/`**.

### Phase B — During Implementation
- **Widget Reuse Protocol:** Inspect `mobile/lib/src/core/widgets/` before creating any new widget. Reuse `ElevatedFieldCard`, `AppButton`, `AppTextField`, `AppBackButton`, `AppEmptyState`, `AppPullToRefresh`, `AppToast`, `AppKeyboardAwareSheet`, `WizardStepScaffold`, `MoreTabScaffold`, `RoleGate`.
- **Theming Protocol:** Only use `context.colors.*` and `ThemeModeController`. Zero `isDark` branches in widgets; zero hardcoded colors outside `core/theme/`.
- **Architecture Protocol:** Feature-first Clean Architecture (`data/`, `domain/`, `presentation/`). No API calls, DB queries, or business logic inside `build()` or `onPressed()`.
- **External Launcher Protocol:** Never import `url_launcher` outside a single centralized `ExternalLauncher` utility.

### Phase C — Immediately After Implementation (Mandatory)
1. Run static analysis (`flutter analyze` / `npm run lint` / backend tests).
2. Run unit & widget tests (including architectural guardrail tests like `back_button_guardrail_test` and `url_launcher_guardrail_test`).
3. **Update `blueprint.md` AND `doc/project-blueprint.md`** with:
   - Newly added or modified files/directories.
   - New modules, screens, widgets, endpoints, or models.
   - Added packages or dependency changes.
4. Update `doc/API_DOCUMENTS.md` if any API endpoint or payload changed.

---

## 2. Included Rules (`.agents/rules/`)

| File | Scope |
|---|---|
| `architecture-rules.md` | Feature-first Clean Architecture, dependency direction, repository abstraction, GoRouter centralization |
| `ui-ux-rules.md` | Product personality, role UX priorities, RTL/LTR standards, FAB placement, pull-to-refresh, empty states |
| `flutter-rules.md` | Dart idioms, widget reuse, `AdaptiveTheme` & `context.colors`, `ExternalLauncher`, offline-first connectivity gate |
| `project-roles.md` | Engineering standards, completion criteria, role boundaries |
| `solid-principles.md` | SRP, OCP, LSP, ISP, DIP across Mobile, Backend, and Web |
| `security-rules.md` | JWT & secure storage, no secrets/tokens in logs, backend authority, tenant isolation |
| `testing-rules.md` | Unit, widget, integration, and deterministic offline test requirements |
| `documentation-rules.md` | Mandatory blueprint read/write protocol & required `doc/` files |
| `bulk-operations.md` | Single HTTP batch request for multi-select/bulk actions, payload limits, no N+1 loops |
| `provider-agnostic-integration-architecture.md` | Hexagonal ports & adapters for external providers (SMS, WhatsApp, Payments, Push, Maps) |

> **Note on State Management Consistency:** Older rule text in `architecture-rules.md` and `flutter-state-management/SKILL.md` mentions Riverpod, while the implemented mobile codebase uses `Provider` (`provider: ^6.1.2`) with `MultiProvider` and `ChangeNotifier` + `Drift` streams. In your new project, either keep `Provider` (matching `app.reference.dart` and `RoleGate`) and update that single line in those two markdown files, or adopt Riverpod consistently.

---

## 3. Included Skills (`.agents/skills/`)

1. `flutter-architecture` — Feature-first Clean Architecture layers
2. `flutter-ui-ux` — Design tokens, widget reuse, RTL/LTR, states
3. `flutter-state-management` — Focused providers & async state handling
4. `flutter-networking` — Dio client, interceptors, error mapping, connectivity gate
5. `flutter-authentication` — JWT login, refresh classification, secure storage, logout cleanup
6. `offline-first` — Drift reactive SQLite, outbox pattern, zero-network startup
7. `synchronization` — Bootstrap + delta sync, mutation envelopes, tombstones, idempotency keys
8. `qr-checkin` — High-speed camera scanning, validation states, duplicate prevention
9. `flutter-localization` — Arabic (RTL) + English (LTR) ARB workflows & `l10n` rules
10. `flutter-testing` — Unit, widget, offline, and guardrail tests
11. `flutter-performance` — `RepaintBoundary`, lazy builders, avoiding rebuilds
12. `solid-principles` — Clean OOP & hexagonal boundaries
13. `provider-agnostic-integration-architecture` — Swappable third-party service adapters
14. `bulk-operations` — Atomic batch mutations & limits
15. `project-blueprint-sync` — Keeping `blueprint.md` and `doc/project-blueprint.md` synchronized

---

## 4. Included Workflows (`.agents/workflows/`)

- `new-feature.md` — End-to-end 16-step feature checklist
- `new-screen.md` — 15-step screen checklist (UX → tokens → states → tests)
- `api-integration.md` — Safe backend contract integration
- `offline-feature.md` — Drift + Outbox + Sync implementation flow
- `qr-checkin.md` — Scanner + local validation + sync flow
- `testing.md` — Static analysis + unit/widget/integration suite verification
- `release.md` — Pre-release hardening & checklist

---

## 5. Multi-IDE / Multi-Agent Mirroring

This kit includes:
- `AGENTS.md` (Workspace root entry rules)
- `.agents/` (Primary Antigravity / standard agent rules, skills, workflows)
- `.cursor/` (Cursor `.mdc` rules, skills, workflows)
- `.agent/` (Numbered mobile playbook `.agent/.skills/.mobile/00..11`)
