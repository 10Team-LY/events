import secrets
import string
from typing import List, Optional
from django.db import transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from .models import User


# Characters without ambiguous glyphs (no 0, O, o, 1, l, I)
UNAMBIGUOUS_CHARS = "23456789abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ"


def generate_temporary_password(length: int = 10) -> str:
    """
    Generates a cryptographically random, human-readable temporary password.
    Contains at least one digit, one lowercase, and one uppercase letter,
    with no ambiguous characters.
    """
    if length < 8:
        length = 10

    # Ensure required character diversity
    digits = "23456789"
    lower = "abcdefghjkmnpqrstuvwxyz"
    upper = "ABCDEFGHJKLMNPQRSTUVWXYZ"

    pw_chars = [
        secrets.choice(digits),
        secrets.choice(lower),
        secrets.choice(upper),
    ]
    pw_chars += [secrets.choice(UNAMBIGUOUS_CHARS) for _ in range(length - 3)]
    
    # Shuffle cryptographically
    shuffled = []
    while pw_chars:
        idx = secrets.randbelow(len(pw_chars))
        shuffled.append(pw_chars.pop(idx))
    return "".join(shuffled)


def assign_staff_to_events(staff_user: User, event_ids: List[int]):
    """
    Atomically updates the set of events assigned to a staff user.
    Validates tenant ownership of all requested event IDs.
    Bumps event versions and returns the affected events list.
    """
    from events.models import Event

    with transaction.atomic():
        if event_ids:
            events = list(Event.objects.filter(id__in=event_ids))
            found_ids = {e.id for e in events}
            missing_ids = set(event_ids) - found_ids
            if missing_ids:
                raise ValidationError({
                    "event_ids": f"Events not found or not in this workspace: {list(missing_ids)}"
                })
        else:
            events = []

        # Find previously assigned events to bump their versions too
        previous_events = list(staff_user.assigned_events.all())
        all_affected = {e.id: e for e in (previous_events + events)}

        from events.models import EventStaff
        from events.capabilities import get_preset_capabilities

        existing_assignments = {es.event_id: es for es in EventStaff.objects.filter(staff=staff_user)}
        target_event_ids = {e.id for e in events}
        to_remove = set(existing_assignments.keys()) - target_event_ids
        if to_remove:
            EventStaff.objects.filter(staff=staff_user, event_id__in=to_remove).delete()

        role = getattr(staff_user, 'default_role', 'gate_scanner') or 'gate_scanner'
        for ev in events:
            if ev.id not in existing_assignments:
                EventStaff.objects.create(
                    event=ev,
                    staff=staff_user,
                    role=role,
                    capabilities=get_preset_capabilities(role),
                )

        # Bump versions and updated_at
        now = timezone.now()
        for ev in all_affected.values():
            ev.version = (ev.version or 1) + 1
            ev.updated_at = now
            ev.save(update_fields=['version', 'updated_at'])

        # Record changes in sync changelog if sync is active
        try:
            from sync.service import record_changes_bulk
            record_changes_bulk(
                [{'entity': 'events', 'object_id': ev.id, 'op': 'upsert', 'version': getattr(ev, 'version', 1)} for ev in all_affected.values()] +
                [{'entity': 'staff', 'object_id': staff_user.id, 'op': 'upsert', 'version': getattr(staff_user, 'version', 1)}]
            )
        except Exception:
            pass

        return list(all_affected.values())


def assign_staff_to_event(event, staff_ids: List[int]) -> List[User]:
    """
    Atomically assigns staff users to an event, validating staff role and tenant ownership.
    Shared service used by both EventViewSet and StaffViewSet.
    """
    with transaction.atomic():
        staff_members = list(User.objects.filter(id__in=staff_ids, role=User.Role.STAFF))
        found_ids = {s.id for s in staff_members}
        missing_ids = set(staff_ids) - found_ids
        if missing_ids:
            raise ValidationError({
                "staff_ids": f"Staff members not found or invalid role: {list(missing_ids)}"
            })

        previous_staff = list(event.assigned_staff.all())
        all_affected = {s.id: s for s in (previous_staff + staff_members)}

        from events.models import EventStaff
        from events.capabilities import get_preset_capabilities

        existing_es = {es.staff_id: es for es in EventStaff.objects.filter(event=event)}
        to_remove = set(existing_es.keys()) - found_ids
        if to_remove:
            EventStaff.objects.filter(event=event, staff_id__in=to_remove).delete()

        for s in staff_members:
            if s.id not in existing_es:
                role = getattr(s, 'default_role', 'gate_scanner') or 'gate_scanner'
                EventStaff.objects.create(
                    event=event,
                    staff=s,
                    role=role,
                    capabilities=get_preset_capabilities(role),
                )

        event.version = (event.version or 1) + 1
        event.updated_at = timezone.now()
        event.save(update_fields=['version', 'updated_at'])

        try:
            from sync.service import record_changes_bulk
            record_changes_bulk(
                [{'entity': 'events', 'object_id': event.id, 'op': 'upsert', 'version': getattr(event, 'version', 1)}] +
                [{'entity': 'staff', 'object_id': s.id, 'op': 'upsert', 'version': getattr(s, 'version', 1)} for s in all_affected.values()]
            )
        except Exception:
            pass

        return list(all_affected.values())

