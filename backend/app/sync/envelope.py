from typing import Any, Dict, Optional, List
from .service import get_current_cursor


def build_mutation_envelope(
    data: Any,
    changes: Optional[Dict[str, Any]] = None,
    deleted: Optional[Dict[str, Any]] = None,
    cursor: Optional[int] = None,
) -> Dict[str, Any]:
    """
    Constructs the standard local-first mutation envelope:
    {
        "data": <primary_endpoint_response_or_id>,
        "changes": { <entity>: [<updated_model_dict>, ...] },
        "deleted": { <entity>: [<deleted_id>, ...] },
        "cursor": <highest_seq>
    }
    For 100% backward compatibility, top-level attributes of `data`
    (e.g. id, title, name) are also exposed at root if `data` is a dict.
    """
    if cursor is None:
        cursor = get_current_cursor()

    envelope = dict(data) if isinstance(data, dict) else {}
    envelope['data'] = data
    envelope['changes'] = changes or {}
    envelope['deleted'] = deleted or {}
    envelope['cursor'] = cursor
    return envelope


def create_mutation_envelope_for_instances(
    data: Any,
    upserted_instances: Optional[List[Any]] = None,
    deleted_entities: Optional[Dict[str, List[int]]] = None,
    user=None,
    parent_event_id: Optional[int] = None,
) -> Dict[str, Any]:
    """
    Helper that records changes in ChangeLog, serializes upserted instances with SyncRegistry,
    cascades parent event if necessary, and returns the complete mutation envelope.
    """
    from .service import record_changes_bulk, get_current_cursor
    from .serializers import SyncRegistry
    from .models import ChangeLog
    from events.models import Event

    changes_by_entity = {}
    changelog_entries = []

    # Process upserted instances
    if upserted_instances:
        for inst in upserted_instances:
            entity_name = SyncRegistry.get_entity_name(inst)
            if not entity_name:
                continue

            changelog_entries.append({
                'entity': entity_name,
                'object_id': inst.id,
                'op': ChangeLog.Operation.UPSERT,
                'version': getattr(inst, 'version', 1),
            })

            if entity_name not in changes_by_entity:
                changes_by_entity[entity_name] = []
            changes_by_entity[entity_name].append(inst)

    # Process deleted entities
    deleted_dict = {}
    if deleted_entities:
        for entity_name, ids in deleted_entities.items():
            deleted_dict[entity_name] = list(ids)
            for obj_id in ids:
                changelog_entries.append({
                    'entity': entity_name,
                    'object_id': obj_id,
                    'op': ChangeLog.Operation.DELETE,
                    'version': 1,
                })

    # Cascade parent event if parent_event_id provided
    if parent_event_id is not None:
        try:
            event_obj = Event.objects.filter(id=parent_event_id).first()
            if event_obj:
                changelog_entries.append({
                    'entity': 'events',
                    'object_id': event_obj.id,
                    'op': ChangeLog.Operation.UPSERT,
                    'version': event_obj.version,
                })
                if 'events' not in changes_by_entity:
                    changes_by_entity['events'] = []
                if event_obj not in changes_by_entity['events']:
                    changes_by_entity['events'].append(event_obj)
        except Exception:
            pass

    # Record all changes in contiguous sequence block
    if changelog_entries:
        record_changes_bulk(changelog_entries)

    # Serialize changes with SyncRegistry
    serialized_changes = {}
    for entity_name, instances in changes_by_entity.items():
        serialized_changes[entity_name] = SyncRegistry.serialize_instances(
            entity_name, instances, user=user
        )

    cursor = get_current_cursor()
    return build_mutation_envelope(
        data=data,
        changes=serialized_changes,
        deleted=deleted_dict,
        cursor=cursor,
    )
