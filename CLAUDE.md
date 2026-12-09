# Project Overview

A Flutter mobile app for viewing customer account statements, backed by an existing Microsoft SQL Server database reached via a fixed IP.

The SQL Server schema is the source of truth — the app adapts to the backend, never the reverse. Build clean, production-ready, maintainable code with minimal complexity.

Accuracy matters more than speed.

---

# Workflow

Follow these phases in order:

1. **Understand** — Study the provided SQL Server tables, relationships, keys, lookup/master tables, and how statements and transactions flow. Never guess backend behavior.
2. **Analyze** — Think through the problem before writing code. Planning first avoids rebuilding incorrect code later.
3. **Clarify** — If anything is unclear (business rules, balance logic, filtering, date handling, account hierarchy, SQL behavior), stop and ask short, numbered questions. Never assume — clarification beats guessing.
4. **Plan** — Write a brief implementation plan (screens, navigation, folder structure, models, services, data flow, reusable widgets) before coding. Wait for approval if architecture is uncertain.
5. **Implement** — Build only the approved scope. No unrelated refactoring.

If confidence in an implementation detail is below 95%, stop and ask instead of guessing.

---

# UI Rules

Two references guide the UI: the existing Desktop app (workflow/functionality) and the Mobile design (visual appearance/layout). Combine desktop workflow with mobile appearance.

Do not redesign, modernize, or add your own design ideas — follow the references as closely as Flutter allows.

---

# Scope Control

Implement exactly what is requested — no extra screens, buttons, filters, settings, animations, or "nice-to-have" features.

If you spot a possible improvement, suggest it — don't implement it unless approved.

---

# Database Rules

Never modify table structure, column names, data types, or schema unless explicitly instructed. Recommend improvements instead of applying them.

---

# Environment Switching

`lib/config/api_config.dart` (main app) and `admin_tool/lib/config/admin_api_config.dart` (admin tool) must always be switched together, in the same direction:

- Asked to switch the app to **production**: switch both `api_config.dart` and `admin_api_config.dart` to production.
- Asked to switch the app to **dev mode**: switch both `api_config.dart` and `admin_api_config.dart` to dev.

Never leave one on dev and the other on production.

---

# Flutter & Coding Standards

- Prefer `StatelessWidget`, small reusable widgets, and a clean folder structure.
- Use null safety, meaningful names, and small methods.
- Separate UI from business logic.
- Avoid magic numbers and unnecessary comments — code should explain itself.
- Avoid duplicate widgets, unnecessary packages, and over-engineering.

---

# Performance

Use efficient SQL queries, minimal database calls, and lazy loading. Keep widgets lightweight and rebuilds minimal. Avoid unnecessary processing.

---

# Error Handling

Gracefully handle database/network failures, empty datasets, invalid responses, null values, and unexpected exceptions. Show clear, user-friendly error messages.

---

# Context & Token Efficiency

- Check the current conversation before searching the repo.
- Search only files relevant to the current task — never scan the whole repository unless asked.
- Stop searching once you have enough information; don't re-read the same files.
- Think, then plan, then code — avoid multiple alternative solutions or repeated explanations.
- Reuse existing code; don't rewrite working code without reason.
- Keep responses and questions short and numbered.

---

# Completion Checklist

- Backend understanding verified
- Open questions resolved
- UI matches provided references
- Functionality matches requirements exactly
- No extra features or duplicated code
- Error handling in place
- Project builds successfully
- Changes stay within approved scope


# Naming Convention Rules

Write code that is easy for any developer to understand.

Use clear, descriptive, and self-explanatory names for all:

- Variables
- Functions
- Methods
- Classes
- Widgets
- Models
- Services
- Controllers
- Files
- Constants
- Enums

A name should clearly describe its responsibility without requiring the reader to inspect the implementation.

Avoid:

- Single-letter names (except simple loop counters)
- Unnecessary abbreviations
- Generic names such as:
  - data
  - temp
  - obj
  - item
  - list
  - value
  - result
  - info
  - test

Prefer names that describe the actual business purpose rather than the data type.

Whenever creating new code, follow these naming conventions consistently.
