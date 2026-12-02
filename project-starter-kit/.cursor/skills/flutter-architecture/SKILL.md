---
name: "flutter-architecture"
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
