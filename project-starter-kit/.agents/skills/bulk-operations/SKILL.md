---
name: bulk-operations
description: "Authoritative architecture, single-request batch payload validation, Drift updates, and testing standards for bulk multi-select operations across Django REST and Flutter."
---

# Skill: Project-Wide Bulk Operations Architecture

This skill defines the authoritative architecture, implementation patterns, and testing standards for bulk operations across the GuestFlow platform (Django REST Framework backend and Flutter / Drift mobile application).

---

## 1. When to Use Bulk Operations

### Always Use Bulk Endpoints When:
- A user can select multiple items in the UI (e.g. multi-select checkbox mode) and trigger an action:
  - Deletion (e.g. deleting 10 guests, 5 venues, 3 staff members)
  - Status updates (e.g. marking multiple tasks completed, bulk RSVP status)
  - Archiving / Cancelling (e.g. bulk archiving venues, bulk cancelling events)
  - Group / Membership assignment (e.g. adding or removing multiple members)
  - Batch import / creation (e.g. importing contacts from phone or VCF)

### Do NOT Use Bulk Endpoints When:
- The operation is inherently single-item (e.g. updating a single user profile, logging in).
- There is no user multi-selection or batch data source.
- Individual mutations require completely separate, non-uniform payloads and lifecycles.

---

## 2. Backend Architecture (Django REST Framework)

### Core Principles:
1. **Single HTTP Request**: All selected IDs and shared parameters must be sent in a single `POST` request.
2. **Strict Payload Validation**: Use `validate_bulk_ids(request, max_limit=500)` from `app.sync.bulk` to enforce:
   - Request body contains non-empty `"ids"` list.
   - All items in `"ids"` are positive integers.
   - Batch size does not exceed the allowed threshold (default $\le 500$).
3. **Tenant Isolation**: Always filter querysets by the active tenant schema. Never accept or operate on foreign tenant IDs.
4. **Appropriate Atomicity**:
   - **All-or-Nothing Transactions**: Use `transaction.atomic()` when partial execution corrupts business invariants.
   - **Protected Resource Partitioning**: When individual records may have business constraints (e.g. staff with login history or event assignments, venues linked to events), partition the requested batch into `deletable_ids` and `protected_ids`. Delete unconstrained records in a single database query, and return detailed failure explanations in a `failed` list without aborting the valid operations.
5. **Mutation Envelope & Sync Integration**:
   - Bulk endpoints must return standard mutation envelopes containing:
     - `data`: `{ "deleted_count": N, "deleted_ids": [...], "failed_count": M, "failed": [{"id": X, "reason": "...", "code": "..."}] }`
     - `deleted`: `{ "<entity_plural>": [id1, id2, ...] }` (for deletions)
     - `changes`: `{ "<entity_plural>": [serialized_records...] }` (for updates/creations)
   - Log tombstones or updates in the tenant `ChangeLog` table via `record_changes_bulk()` so that delta synchronizations and other connected clients receive changes.

### Canonical DRF Implementation Pattern:

```python
from rest_framework import status
from rest_framework.decorators import action
from rest_framework.response import Response
from django.db import transaction
from app.sync.bulk import validate_bulk_ids
from app.sync.models import ChangeLog

@action(detail=False, methods=['post'], url_path='bulk-delete')
def bulk_delete(self, request):
    ids, err_resp = validate_bulk_ids(request)
    if err_resp:
        return err_resp

    with transaction.atomic():
        # 1. Fetch records within tenant scope
        queryset = self.get_queryset().filter(id__in=ids)
        existing_ids = set(queryset.values_list('id', flat=True))

        # 2. Check deletion protections / constraints
        protected_ids = set(...) # Check business rules
        deletable_ids = existing_ids - protected_ids

        # 3. Efficient bulk delete
        if deletable_ids:
            self.get_queryset().filter(id__in=deletable_ids).delete()
            # Record bulk changelog tombstones
            ChangeLog.record_changes_bulk(
                entity_type='entity_name',
                ids=list(deletable_ids),
                change_type='delete',
            )

        failed_items = [
            {'id': pid, 'reason': 'Cannot delete constrained item', 'code': 'item_in_use'}
            for pid in protected_ids
        ]

        return Response({
            'data': {
                'deleted_count': len(deletable_ids),
                'deleted_ids': list(deletable_ids),
                'failed_count': len(failed_items),
                'failed': failed_items,
            },
            'deleted': {
                'entities': list(deletable_ids),
            },
        }, status=status.HTTP_200_OK)
```

---

## 3. Flutter Mobile Architecture (Local-First & Drift)

### Core Rules:
1. **ZERO Sequential Loops**: Never write `for (final id in ids) { await api.delete(id); }` in providers or repositories when handling multi-selection.
2. **Local-First Optimistic Execution**:
   - Apply the change to Drift SQLite immediately inside a single `transaction()`.
   - Update UI state instantaneously without blocking on network roundtrips.
3. **Single Bulk HTTP Call**:
   - Dispatch exactly ONE HTTP request (`POST /api/.../bulk-delete/` with `{'ids': selectedIds}`).
4. **No Redundant GET Requests or Delta Sync Loops**:
   - After a successful bulk operation, do NOT call `fetch*()` or re-fetch the entire list.
   - Local Drift tables are already updated and reactive streams (`watch*()`) reflect changes automatically.
   - Do not trigger full delta syncs that re-download the data that was just modified locally.
5. **Clean Outbox Reconciliation**:
   - If offline, enqueue ONE bulk mutation entry in the Outbox.
   - When online, dispatch the bulk request. On response, mark the batch synchronized or reconcile any server-reported `failed` items.

### Canonical Flutter Implementation Pattern:

```dart
// Repository Method
Future<BulkDeleteResult> bulkDeleteItems(List<int> ids) async {
  if (ids.isEmpty) return BulkDeleteResult.empty();

  // 1. Local-first immediate update in Drift
  await _db.transaction(() async {
    await (_db.delete(_db.items)..where((t) => t.id.isIn(ids))).go();
  });

  // 2. Dispatch exactly 1 HTTP request if online
  if (_apiClient.hasConnectivity) {
    try {
      final response = await _apiClient.post(
        ApiConstants.itemsBulkDelete,
        data: {'ids': ids},
      );
      return BulkDeleteResult.fromJson(response.data);
    } on DioException catch (e) {
      // Handle network errors or schedule outbox sync
      rethrow;
    }
  } else {
    // Enqueue single bulk outbox mutation
    await _outboxService.enqueue(
      entityType: 'item',
      action: 'bulk_delete',
      payload: {'ids': ids},
    );
    return BulkDeleteResult.offline(ids);
  }
}
```

```dart
// Provider / StateNotifier Method
Future<void> deleteSelected() async {
  final idsToDelete = _selectedIds.toList();
  if (idsToDelete.isEmpty) return;

  // Optimistically clear selection & update UI state
  exitSelectionMode();

  try {
    // Single bulk repository call
    final result = await _repository.bulkDeleteItems(idsToDelete);
    
    // NO redundant GET calls here!
    // Drift reactive streams automatically update the list UI.
    if (result.hasFailures) {
      _showPartialFailureToast(result.failed);
    }
  } catch (e) {
    _showErrorToast(e);
  }
}
```

---

## 4. Anti-Patterns to Strictly Avoid

| Anti-Pattern | Why It Is Prohibited | Proper Pattern |
|---|---|---|
| Sequential HTTP loops (`for (id in ids) await delete(id)`) | Multiplies latency, network overhead, server load, and socket exhaustion. | Send a single HTTP POST request with `{"ids": [...]}`. |
| Redundant GET fetches after mutations (`await bulkDelete(); await fetchAll();`) | Causes UI flicker, wastes mobile bandwidth, duplicates data already in Drift. | Rely on Drift reactive queries (`watch*()`) and local-first updates. |
| Looping SQL queries on backend (`for id in ids: Model.objects.get(id=id).delete()`) | Causes $N+1$ queries, database connection saturation, and slow transactions. | Use bulk ORM operations (`queryset.filter(id__in=ids).delete()`). |
| Unvalidated ID payloads | Security vulnerability: negative numbers, non-integers, or oversized batches crash worker threads. | Use `validate_bulk_ids(request, max_limit=500)` on all endpoints. |
| Silent deletion of protected data | Data corruption: deletes staff with audit logs or venues with active booked events. | Partition IDs: delete unconstrained items, return explicit error codes for protected items. |
| Cross-tenant leakage | High security breach: operating on IDs belonging to another tenant. | Always enforce `self.get_queryset()` or explicit `tenant_id` scoping. |

---

## 5. Testing Standards for Bulk Operations

All bulk operations MUST include tests verifying actual network traffic and database constraints:

1. **Network Request Count Verification (Flutter)**:
   - Use a recorded `HttpClient` / Dio adapter to intercept and inspect requests.
   - Assert `recordedRequests.length == 1` for the bulk action.
   - Assert `recordedRequests.where((r) => r.method == 'GET').length == 0`.
2. **Atomicity & Protection Verification (Backend)**:
   - Test mixed batches containing both valid and protected records (e.g. 2 unlinked venues + 1 venue linked to an event).
   - Assert unconstrained records are deleted and protected records remain in the database.
   - Assert the HTTP response matches the mutation envelope schema with accurate `deleted_ids` and `failed` lists.
