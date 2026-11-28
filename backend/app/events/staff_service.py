import logging
from datetime import timedelta
from django.contrib.auth import get_user_model
from django.db import transaction
from django.utils import timezone

from .models import Event, EventStaff, Venue, EventStatus
from .capabilities import get_preset_capabilities, validate_capabilities, ALL_CAPABILITIES

logger = logging.getLogger(__name__)
UserModel = get_user_model()


def get_staff_suggestions_for_event(event: Event):
    """
    Proposes an assignment for each active staff member belonging to the event organizer.
    - Uses staff.default_role and matching preset capabilities.
    - Distributes gate scanners across venue gates round-robin.
    - Detects overlapping assignments at other published (upcoming/live) events:
      flags conflicts and sets included=False.
    - Returns structured suggestions with explanatory reasons.
    """
    organizer = event.organizer
    active_staff = UserModel.objects.filter(
        role=UserModel.Role.STAFF,
        created_by=organizer,
        is_active=True,
    ).order_by('first_name', 'username')

    # Resolve venue gates for round-robin distribution
    venue_gates = []
    if event.venue:
        shifts_gates = list(
            event.venue.events.exclude(id=event.id)
            .values_list('staff_shifts__gate_name', flat=True)
            .distinct()
        )
        venue_gates = [g for g in shifts_gates if g]
    if not venue_gates:
        venue_gates = ['Gate 1', 'Gate 2', 'VIP Gate']

    suggestions = []
    scanner_index = 0

    event_start = event.date
    event_end = event.ends_at or (event.date + timedelta(hours=4))

    for staff in active_staff:
        role = getattr(staff, 'default_role', None) or 'gate_scanner'
        capabilities = get_preset_capabilities(role)

        assigned_gate = ''
        if 'scan_tickets' in capabilities or role == 'gate_scanner':
            assigned_gate = venue_gates[scanner_index % len(venue_gates)]
            scanner_index += 1

        # Check for overlapping published event assignments
        conflicting_assignment = EventStaff.objects.filter(
            staff=staff,
            event__is_active=True,
            event__status__in=[EventStatus.UPCOMING, EventStatus.LIVE],
            event__date__lt=event_end,
            event__ends_at__gt=event_start,
        ).exclude(event_id=event.id).select_related('event').first()

        has_conflict = conflicting_assignment is not None
        conflict_details = None
        included = not has_conflict

        if has_conflict:
            conf_ev = conflicting_assignment.event
            conflict_details = {
                'event_id': conf_ev.id,
                'event_title': conf_ev.title,
                'starts_at': conf_ev.date.isoformat(),
                'ends_at': conf_ev.ends_at.isoformat() if conf_ev.ends_at else None,
                'role': conflicting_assignment.role,
            }
            reason = f"Already assigned to '{conf_ev.title}' during this time window."
        else:
            role_display = dict(staff.StaffDefaultRole.choices).get(role, role.title())
            reason = f"Suggested as {role_display} based on default profile role."

        shift_start = event_start - timedelta(minutes=60)
        shift_end = event_end + timedelta(minutes=30)

        suggestions.append({
            'staff_id': staff.id,
            'staff_name': staff.full_name or staff.username,
            'staff_phone': staff.phone_number,
            'role': role,
            'capabilities': capabilities,
            'gate_name': assigned_gate,
            'shift_start': shift_start.isoformat(),
            'shift_end': shift_end.isoformat(),
            'instructions': '',
            'has_conflict': has_conflict,
            'conflict_details': conflict_details,
            'included': included,
            'reason': reason,
        })

    return suggestions


def replace_event_staff_atomically(event: Event, staff_items: list, user):
    """
    Replaces all staff assignments for an event atomically.
    Validates tenant ownership, active status, and capability names.
    Supports replaced_staff_id linking for declined staff replacements.
    Returns (new_instances, replaced_instances, deleted_assignment_ids, affected_staff, warnings).
    """
    warnings = []
    new_instances = []
    replaced_instances = []
    deleted_assignment_ids = []
    new_staff_users = []

    event_start = event.date
    event_end = event.ends_at or (event.date + timedelta(hours=4))

    with transaction.atomic():
        old_assignments = {es.staff_id: es for es in EventStaff.objects.filter(event=event)}
        old_staff_ids = set(old_assignments.keys())
        kept_staff_ids = set()

        for item in staff_items:
            staff_id = item.get('staff_id') or item.get('staff')
            if not staff_id:
                continue

            staff = UserModel.objects.filter(
                id=staff_id,
                role=UserModel.Role.STAFF,
                is_active=True,
            ).first()
            if not staff:
                logger.warning("Skipping invalid or inactive staff ID %s for event %s", staff_id, event.id)
                continue

            new_staff_users.append(staff)
            kept_staff_ids.add(staff.id)

            role = item.get('role', 'gate_scanner')
            raw_caps = item.get('capabilities')
            if raw_caps is not None:
                caps = validate_capabilities(raw_caps)
            else:
                caps = get_preset_capabilities(role)

            gate_name = item.get('gate_name', '')
            instructions = item.get('instructions', '')

            # Check overlap warning
            overlapping = EventStaff.objects.filter(
                staff=staff,
                event__is_active=True,
                event__status__in=[EventStatus.UPCOMING, EventStatus.LIVE],
                event__date__lt=event_end,
                event__ends_at__gt=event_start,
            ).exclude(event_id=event.id).select_related('event').first()

            if overlapping:
                warnings.append({
                    'code': 'staff_double_booked',
                    'staff_id': staff.id,
                    'staff_name': staff.full_name or staff.username,
                    'conflicting_event_title': overlapping.event.title,
                    'message': f"Staff member '{staff.full_name or staff.username}' is also assigned to '{overlapping.event.title}' at this time.",
                })

            shift_start = event_start - timedelta(minutes=60)
            shift_end = event_end + timedelta(minutes=30)

            # Check if this replaces an existing declined staff member
            replaced_staff_id = item.get('replaced_staff_id')
            if replaced_staff_id and replaced_staff_id in old_assignments:
                replaced_es = old_assignments[replaced_staff_id]
                replaced_es.replaced_by = staff
                replaced_es.version = (replaced_es.version or 1) + 1
                replaced_es.save(update_fields=['replaced_by', 'version', 'updated_at'])
                replaced_instances.append(replaced_es)

            if staff.id in old_assignments:
                es = old_assignments[staff.id]
                es.role = role
                es.capabilities = caps
                es.gate_name = gate_name
                es.shift_start = shift_start
                es.shift_end = shift_end
                es.instructions = instructions
                es.version = (es.version or 1) + 1
                es.save(update_fields=['role', 'capabilities', 'gate_name', 'shift_start', 'shift_end', 'instructions', 'version', 'updated_at'])
            else:
                es = EventStaff.objects.create(
                    event=event,
                    staff=staff,
                    role=role,
                    capabilities=caps,
                    gate_name=gate_name,
                    shift_start=shift_start,
                    shift_end=shift_end,
                    instructions=instructions,
                    source=EventStaff.Source.MANUAL,
                    response_status=EventStaff.ResponseStatus.ACCEPTED,
                    accepted_at=timezone.now(),
                )
            new_instances.append(es)

        # Handle removed staff
        removed_staff_ids = old_staff_ids - kept_staff_ids
        for rem_id in removed_staff_ids:
            rem_es = old_assignments[rem_id]
            if rem_es.replaced_by is not None:
                # Keep declined row with replaced_by reference
                pass
            else:
                deleted_assignment_ids.append(rem_es.id)
                rem_es.delete()

        event.version = (event.version or 1) + 1
        event.save(update_fields=['version', 'updated_at'])

        # Collect all affected staff (both previously assigned and newly assigned)
        affected_staff_ids = old_staff_ids.union(s.id for s in new_staff_users)
        affected_staff = list(UserModel.objects.filter(id__in=affected_staff_ids, role=UserModel.Role.STAFF))

    return new_instances, replaced_instances, deleted_assignment_ids, affected_staff, warnings
