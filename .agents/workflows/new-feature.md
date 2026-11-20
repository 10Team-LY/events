# Workflow — New Feature

1. Read `doc/project-blueprint.md`.
2. Identify the current project phase.
3. Read the relevant PRD section.
4. Read the relevant skill.
5. Inspect existing feature architecture.
6. Define domain requirements.
7. Define data requirements.
8. Define application logic.
9. Implement presentation.
10. Add error/loading/empty/offline states.
11. Add tests.
12. Run analyzer.
13. Run tests.
14. Update documentation.
15. Update project blueprint.

16. If the feature involves multi-selection or batch actions, adhere strictly to `.agents/skills/bulk-operations/SKILL.md` (single HTTP request, payload validation, no sequential HTTP mutation loops).

Do not implement unrelated features.
