from datetime import timedelta
from typing import List, Dict, Any, Optional
from django.db import transaction
from django.utils import timezone
from .models import SyncSequence, ChangeLog


def allocate_sequences(count: int = 1) -> List[int]:
    """
    Allocate a contiguous block of strictly monotonic sequence numbers
    under select_for_update inside an atomic transaction.
    """
    if count < 1:
        return []

    # Ensure this runs in an atomic block
    with transaction.atomic():
        seq_obj, _ = SyncSequence.objects.select_for_update().get_or_create(
            id=1,
            defaults={'current_seq': 0}
        )
        start_seq = seq_obj.current_seq + 1
        end_seq = seq_obj.current_seq + count
        seq_obj.current_seq = end_seq
        seq_obj.save(update_fields=['current_seq', 'updated_at'])
        return list(range(start_seq, end_seq + 1))


def get_current_cursor() -> int:
    """Return the highest assigned sequence cursor for the current tenant schema."""
    seq_obj = SyncSequence.objects.first()
    return seq_obj.current_seq if seq_obj else 0


def record_change(
    entity: str,
    object_id: int,
    op: str = ChangeLog.Operation.UPSERT,
    version: int = 1,
    parent_event_id: Optional[int] = None,
) -> List[ChangeLog]:
    """
    Record a single entity change. If parent_event_id is provided or if
    entity is 'event_guests', also record an upsert for the parent event
    to ensure event guest_summary and counters are kept fresh on clients.
    """
    records_to_create = [
        {
            'entity': entity,
            'object_id': object_id,
            'op': op,
            'version': version,
        }
    ]

    # Automatically cascade parent event upsert when event_guests change
    if parent_event_id is not None:
        from events.models import Event
        try:
            event_obj = Event.objects.filter(id=parent_event_id).only('version').first()
            event_ver = event_obj.version if event_obj else 1
        except Exception:
            event_ver = 1

        records_to_create.append({
            'entity': 'events',
            'object_id': parent_event_id,
            'op': ChangeLog.Operation.UPSERT,
            'version': event_ver,
        })

    return record_changes_bulk(records_to_create)


def record_changes_bulk(changes_list: List[Dict[str, Any]]) -> List[ChangeLog]:
    """
    Record multiple entity changes with contiguous sequence numbers in a single transaction.
    """
    if not changes_list:
        return []

    count = len(changes_list)
    with transaction.atomic():
        seqs = allocate_sequences(count)
        entries = []
        for change_data, seq in zip(changes_list, seqs):
            entries.append(
                ChangeLog(
                    entity=change_data['entity'],
                    object_id=change_data['object_id'],
                    op=change_data.get('op', ChangeLog.Operation.UPSERT),
                    seq=seq,
                    version=change_data.get('version', 1),
                )
            )
        return ChangeLog.objects.bulk_create(entries)


def is_cursor_expired(since_cursor: int) -> bool:
    """
    Determine if since_cursor is older than the oldest retained sequence,
    indicating that tombstones have been purged and client must re-bootstrap.
    """
    if since_cursor <= 0:
        return False

    first_entry = ChangeLog.objects.order_by('seq').first()
    if not first_entry:
        return False

    # If the requested cursor is strictly before the earliest recorded sequence,
    # intermediate mutations have been purged.
    return since_cursor < first_entry.seq - 1


def purge_expired_tombstones(days: int = 30) -> int:
    """
    Delete ChangeLog records older than retention period (defaults to 30 days).
    Returns the count of deleted rows.
    """
    cutoff = timezone.now() - timedelta(days=days)
    deleted_count, _ = ChangeLog.objects.filter(
        created_at__lt=cutoff
    ).delete()
    return deleted_count

