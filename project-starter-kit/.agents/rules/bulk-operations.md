# Rule: Bulk Operations Architecture & Prevention of Sequential Loops

This rule is mandatory across all modules in GuestFlow (Flutter mobile app, Django REST backend, and Next.js web).

## Core Directives

1. **Strict Prohibition of Sequential HTTP Mutation Loops**
   - NEVER loop over item IDs to execute sequential individual HTTP requests (e.g. `DELETE /api/.../{id}/` in a `for` loop).
   - Any multi-selection action MUST dispatch exactly ONE HTTP request containing all selected IDs.

2. **Backend Bulk Endpoints**
   - All multi-select operations must have corresponding bulk endpoints:
     - `POST /api/guests/guests/bulk-delete/`
     - `POST /api/guests/groups/bulk-delete/`
     - `POST /api/accounts/staff/bulk-delete/`
     - `POST /api/events/venues/bulk-delete/`
     - `POST /api/events/venues/bulk-archive/`
     - `POST /api/events/events/bulk-delete/`
     - `POST /api/events/events/bulk-cancel/`
     - `POST /api/events/tasks/bulk-update-status/`
     - `POST /api/events/tasks/bulk-delete/`
   - Every bulk endpoint MUST use `validate_bulk_ids(request, max_limit=500)` from `app.sync.bulk`.
   - Never bypass tenant scoping. All queries must run within the authenticated tenant schema.

3. **Protection of Constrained / Protected Records**
   - Do not bypass foreign key constraints, attendance logs, check-in history, or assigned event protections.
   - Separate requested IDs into unconstrained and protected partitions. Delete unconstrained records atomically and return structured `failed` items with reasons.

4. **Local-First & Outbox Integration (Flutter)**
   - When a bulk action is confirmed in the UI:
     1. Update Drift SQLite immediately within a single transaction.
     2. Update UI state reactively.
     3. If online, send 1 bulk HTTP request.
     4. If offline, enqueue 1 bulk mutation in the local Outbox.
   - Do NOT trigger redundant `fetch*()` calls or full delta synchronizations after a successful bulk mutation.

5. **Testing Verification**
   - Every bulk feature test MUST assert:
     - Exactly 1 bulk HTTP POST request was dispatched.
     - Zero redundant GET requests were triggered.
     - Protected records survived deletion attempts.
