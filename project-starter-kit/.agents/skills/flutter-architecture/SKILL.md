---
name: flutter-architecture
description: "GuestFlow Mobile feature-first Clean Architecture: layers, feature structure, repository pattern, dependency direction. Use when designing or implementing features, layers, repositories, or refactoring lib/ structure."
---

# Skill: Flutter Architecture

## Purpose

Design and implement maintainable Flutter architecture for GuestFlow.

---

## Architecture

Use:

Feature-first organization
+
Clean Architecture principles.

Layers:

Presentation
Application
Domain
Data

---

## Responsibilities

### Presentation

Contains:

- Screens
- Widgets
- Controllers
- Providers

### Application

Contains:

- Use-case orchestration
- Application state
- Workflow coordination

### Domain

Contains:

- Entities
- Repository contracts
- Business rules
- Use cases

### Data

Contains:

- API clients
- Local database
- DTOs
- Repository implementations

---

## Rules

UI must not directly access:

- Dio
- SQLite
- Secure Storage

Repositories abstract data access.

---

## Feature Isolation

A feature should own its:

- models
- providers
- screens
- widgets
- repositories

when practical.

---

## Avoid

- Giant files
- Giant providers
- Circular dependencies
- Shared mutable state
- Business logic in widgets
- Hardcoded colors or `isDark` branching in widgets

---

## Theming & Adaptive Theme Architecture

- **Root Provider:** `AdaptiveTheme` (`package:adaptive_theme`) wraps the root `MaterialApp.router` in `lib/app.dart`.
- **Theme Definition:** `AppTheme.buildLightTheme()` and `AppTheme.buildDarkTheme()` provide the single source of truth for all color schemes and token extensions.
- **Consumption:** Every feature screen, widget, dialog, and bottom sheet accesses colors exclusively via `context.colors` (`AppColorsExtension`).
- **Encapsulated Controller:** `ThemeModeController` manages switching between Light, Dark, and System modes without exposing `adaptive_theme` internals to feature modules.

