# GuestFlow Mobile — Documentation Rules

Documentation is part of the implementation.

---

# Required Documentation

The project should maintain:

doc/
├── PRODUCT_OVERVIEW.md
├── PRD.md
├── MOBILE_ARCHITECTURE.md
├── MOBILE_ROADMAP.md
├── UI_UX_GUIDELINES.md
├── DESIGN_SYSTEM.md
├── OFFLINE_FIRST.md
├── SYNC_ARCHITECTURE.md
└── API_CONTRACT.md

---

# When Documentation Must Change

Update documentation when:

- Architecture changes
- New major feature is introduced
- API behavior changes
- Database architecture changes
- Offline behavior changes
- Synchronization behavior changes
- Navigation structure changes
- Design system changes

---

# Project Blueprint

Update:

doc/project-blueprint.md

after significant implementation changes.

The blueprint must describe the current state.

Do not document planned features as implemented.

---

# Code Comments

Comments should explain:

- Why something exists
- Why a non-obvious decision was made
- Important business rules

Do not write comments that simply repeat the code.
