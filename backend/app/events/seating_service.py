"""
Seating and Table Management Service for GuestFlow.

Implements:
1. Universal seat accounting:
   - Declined: 0 seats
   - Confirmed: 1 + confirmed_companions
   - Other (Pending): 1 + allowed_companions
2. Table occupancy calculation.
3. Table generation and copying across events.
4. Deterministic auto-seating algorithm with group clustering, locked guest protection,
   balanced/sequential modes, spare seat buffer, and dry-run preview diffs.
5. Atomic guest moves with concurrency locks (select_for_update).
"""

import logging
from collections import defaultdict
from typing import List, Optional, Tuple, Dict, Any
from django.db import transaction
from django.db.models import Sum, Q
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from .models import Event, Table, EventGuest, RSVPStatus

logger = logging.getLogger(__name__)


def calculate_party_seats(rsvp_status: str, confirmed_companions: Optional[int] = 0, allowed_companions: Optional[int] = 0) -> int:
    """
    Universal seat accounting function.
    - declined: 0 seats (they do not take a seat)
    - confirmed: 1 + confirmed_companions
    - other (pending/None): 1 + allowed_companions
    """
    if rsvp_status == RSVPStatus.DECLINED or rsvp_status == 'declined':
        return 0
    if rsvp_status == RSVPStatus.CONFIRMED or rsvp_status == 'confirmed':
        return 1 + (confirmed_companions or 0)
    return 1 + (allowed_companions or 0)


def get_table_occupancy(table: Table) -> Dict[str, Any]:
    """
    Computes table occupancy metrics based on universal seat accounting.
    """
    guests = list(table.guests.all())
    total_heads = sum(
        calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
        for g in guests
    )
    capacity = table.capacity
    available_seats = max(0, capacity - total_heads)

    return {
        'table_id': table.id,
        'table_number': table.table_number,
        'name': table.name,
        'shape': table.shape,
        'zone': table.zone,
        'pos_x': table.pos_x,
        'pos_y': table.pos_y,
        'capacity': capacity,
        'seated_heads': total_heads,
        'seated_parties': len(guests),
        'available_seats': available_seats,
        'is_full': total_heads >= capacity,
        'is_over_capacity': total_heads > capacity,
    }


def generate_tables_for_event(
    event: Event,
    count: int,
    capacity: int,
    start_number: int = 1,
    shape: str = 'round',
    zone: str = '',
) -> List[Table]:
    """
    Generates `count` tables for an event starting at `start_number`.
    Prevents duplicate table numbers.
    """
    if count <= 0:
        raise ValidationError({'count': 'Count must be greater than zero.'})
    if capacity <= 0:
        raise ValidationError({'capacity': 'Capacity must be greater than zero.'})

    existing_numbers = set(event.tables.values_list('table_number', flat=True))
    new_tables = []
    current_num = start_number

    with transaction.atomic():
        for _ in range(count):
            while str(current_num) in existing_numbers:
                current_num += 1
            t = Table(
                event=event,
                table_number=str(current_num),
                name=f"Table {current_num}" if not zone else f"{zone} - {current_num}",
                capacity=capacity,
                shape=shape if shape in ('round', 'rect') else 'round',
                zone=zone or '',
            )
            new_tables.append(t)
            existing_numbers.add(str(current_num))
            current_num += 1

        Table.objects.bulk_create(new_tables)
        event.version = (event.version or 1) + 1
        event.save(update_fields=['version', 'updated_at'])

    return list(event.tables.filter(table_number__in=[t.table_number for t in new_tables]))


def copy_tables_from_event(target_event: Event, source_event: Event) -> List[Table]:
    """
    Duplicates table layout and capacities from source_event to target_event.
    """
    if target_event.id == source_event.id:
        raise ValidationError({'source_event_id': 'Cannot copy tables from the same event.'})

    source_tables = list(source_event.tables.all().order_by('table_number'))
    if not source_tables:
        return []

    with transaction.atomic():
        existing_numbers = set(target_event.tables.values_list('table_number', flat=True))
        created = []
        for st in source_tables:
            table_num = st.table_number
            if table_num in existing_numbers:
                # Add a suffix if already exists
                table_num = f"{table_num}_copy"
            t = Table.objects.create(
                event=target_event,
                table_number=table_num,
                name=st.name,
                capacity=st.capacity,
                shape=st.shape,
                zone=st.zone,
                pos_x=st.pos_x,
                pos_y=st.pos_y,
            )
            created.append(t)
            existing_numbers.add(table_num)

        target_event.version = (target_event.version or 1) + 1
        target_event.save(update_fields=['version', 'updated_at'])

    return created


def auto_seat_guests_for_event(
    event: Event,
    mode: str = 'balanced',
    keep_groups: bool = True,
    spare_seats: int = 0,
    only_unseated: bool = True,
    dry_run: bool = False,
    plan_version: Optional[int] = None,
) -> Dict[str, Any]:
    """
    Deterministic auto-seating algorithm with group clustering.
    - mode: 'balanced' (distribute evenly) or 'sequential' (fill tables in order)
    - keep_groups: keeps group members together where possible
    - spare_seats: minimum vacant seats to reserve per table
    - only_unseated: if True, only assigns guests with table is None
    - dry_run: if True, returns proposed diff without committing to DB
    - plan_version: optimistic concurrency check against event.version
    """
    if plan_version is not None and event.version != plan_version:
        raise ValidationError({
            'code': 'plan_version_mismatch',
            'detail': 'The seating plan was modified by another session. Please refresh and try again.',
        })

    tables = list(event.tables.all().order_by('table_number', 'id'))
    if not tables:
        raise ValidationError({'tables': 'No tables exist for this event. Generate tables first.'})

    # Fetch all event guests excluding declined
    all_guests = list(
        event.guests.exclude(rsvp_status=RSVPStatus.DECLINED)
        .select_related('guest', 'table')
        .prefetch_related('guest__groups')
        .order_by('snapshot_name', 'id')
    )

    # Track table occupied heads
    table_occupancy: Dict[int, int] = defaultdict(int)
    table_map = {t.id: t for t in tables}

    # Partition guests
    locked_guests = [g for g in all_guests if g.seat_locked]
    # Locked guests occupy their existing tables
    for g in locked_guests:
        if g.table_id and g.table_id in table_map:
            heads = calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
            table_occupancy[g.table_id] += heads

    candidates: List[EventGuest] = []
    for g in all_guests:
        if g.seat_locked:
            continue
        if only_unseated:
            if g.table_id is not None:
                # Already seated and not candidate, count occupancy
                if g.table_id in table_map:
                    heads = calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
                    table_occupancy[g.table_id] += heads
            else:
                candidates.append(g)
        else:
            candidates.append(g)

    # Calculate effective capacity per table
    effective_capacity = {
        t.id: max(0, t.capacity - spare_seats)
        for t in tables
    }

    # Cluster candidates
    clusters: List[List[EventGuest]] = []
    if keep_groups:
        group_buckets: Dict[Optional[int], List[EventGuest]] = defaultdict(list)
        for g in candidates:
            # Check primary group of guest if available
            primary_group_id = None
            if g.guest and g.guest.groups.exists():
                primary_group_id = g.guest.groups.first().id
            group_buckets[primary_group_id].append(g)

        # For non-grouped, each is its own cluster
        for group_id, bucket in group_buckets.items():
            if group_id is None:
                for single_guest in bucket:
                    clusters.append([single_guest])
            else:
                clusters.append(bucket)
    else:
        clusters = [[g] for g in candidates]

    # Calculate size for each cluster and sort descending
    # Tie-break deterministically on primary guest snapshot_name and id
    cluster_metadata = []
    for cl in clusters:
        total_heads = sum(
            calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
            for g in cl
        )
        sort_key = (cl[0].snapshot_name, cl[0].id)
        cluster_metadata.append((total_heads, sort_key, cl))

    cluster_metadata.sort(key=lambda x: (-x[0], x[1]))

    assigned_items = []
    unseated_items = []

    for total_heads, _, cluster in cluster_metadata:
        # Find best table for this cluster
        chosen_table = None

        if mode == 'balanced':
            # Pick table that fits cluster and has lowest occupancy percentage
            eligible_tables = [
                t for t in tables
                if table_occupancy[t.id] + total_heads <= effective_capacity[t.id]
            ]
            if eligible_tables:
                # Sort by current occupancy ratio ascending, then table_number
                eligible_tables.sort(
                    key=lambda t: (
                        table_occupancy[t.id] / max(1, t.capacity),
                        table_occupancy[t.id],
                        t.table_number,
                    )
                )
                chosen_table = eligible_tables[0]
        else:
            # Sequential: first table that fits
            for t in tables:
                if table_occupancy[t.id] + total_heads <= effective_capacity[t.id]:
                    chosen_table = t
                    break

        if chosen_table:
            table_occupancy[chosen_table.id] += total_heads
            for g in cluster:
                heads = calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
                assigned_items.append({
                    'guest_id': g.id,
                    'guest_name': g.snapshot_name,
                    'from_table_id': g.table_id,
                    'from_table_number': g.table.table_number if g.table else None,
                    'to_table_id': chosen_table.id,
                    'to_table_number': chosen_table.table_number,
                    'party_heads': heads,
                })
        else:
            # Cluster cannot fit intact. If cluster has multiple guests, try splitting
            if len(cluster) > 1:
                for g in cluster:
                    g_heads = calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
                    single_table = None
                    for t in tables:
                        if table_occupancy[t.id] + g_heads <= effective_capacity[t.id]:
                            single_table = t
                            break
                    if single_table:
                        table_occupancy[single_table.id] += g_heads
                        assigned_items.append({
                            'guest_id': g.id,
                            'guest_name': g.snapshot_name,
                            'from_table_id': g.table_id,
                            'from_table_number': g.table.table_number if g.table else None,
                            'to_table_id': single_table.id,
                            'to_table_number': single_table.table_number,
                            'party_heads': g_heads,
                        })
                    else:
                        unseated_items.append({
                            'guest_id': g.id,
                            'guest_name': g.snapshot_name,
                            'party_heads': g_heads,
                            'reason': 'insufficient_capacity',
                        })
            else:
                g = cluster[0]
                unseated_items.append({
                    'guest_id': g.id,
                    'guest_name': g.snapshot_name,
                    'party_heads': total_heads,
                    'reason': 'insufficient_capacity',
                })

    # If not dry-run, commit assignments atomically
    new_version = event.version or 1
    if not dry_run and assigned_items:
        with transaction.atomic():
            for item in assigned_items:
                EventGuest.objects.filter(id=item['guest_id'], event=event, seat_locked=False).update(
                    table_id=item['to_table_id'],
                    updated_at=timezone.now(),
                )
            event.version = new_version + 1
            event.save(update_fields=['version', 'updated_at'])
            new_version = event.version

    used_tables = set(item['to_table_id'] for item in assigned_items)
    stats = {
        'total_candidates': len(candidates),
        'seated_count': len(assigned_items),
        'unseated_count': len(unseated_items),
        'tables_used': len(used_tables),
        'total_tables': len(tables),
    }

    return {
        'dry_run': dry_run,
        'mode': mode,
        'stats': stats,
        'assignments': assigned_items,
        'unseated': unseated_items,
        'new_plan_version': new_version,
    }


def move_guests_atomically(
    event: Event,
    guest_ids: List[int],
    target_table_id: Optional[int],
    force: bool = False,
) -> Dict[str, Any]:
    """
    Moves one or more guests to target_table_id (or unseats them if None).
    Enforces concurrency row locks with select_for_update().
    Checks capacity unless force=True.
    Protects locked guests unless explicitly confirmed.
    """
    if not guest_ids:
        raise ValidationError({'guest_ids': 'At least one guest ID is required.'})

    with transaction.atomic():
        # Lock event
        locked_event = Event.objects.select_for_update().get(id=event.id)

        # Lock guests
        guests = list(
            EventGuest.objects.select_for_update()
            .filter(id__in=guest_ids, event=locked_event)
        )
        if len(guests) != len(guest_ids):
            found_ids = {g.id for g in guests}
            missing = set(guest_ids) - found_ids
            raise ValidationError({'guest_ids': f"Guests not found in this event: {list(missing)}"})

        # Check if any guest is seat_locked
        locked_names = [g.snapshot_name for g in guests if g.seat_locked]
        if locked_names and not force:
            raise ValidationError({
                'code': 'guest_seat_locked',
                'detail': f"Guest(s) {', '.join(locked_names)} have locked seats. Unlock them before moving.",
            })

        target_table = None
        if target_table_id is not None:
            try:
                target_table = Table.objects.select_for_update().get(id=target_table_id, event=locked_event)
            except Table.DoesNotExist:
                raise ValidationError({'target_table_id': 'Target table does not exist in this event.'})

            # Check capacity
            moving_heads = sum(
                calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
                for g in guests
            )

            # Current occupancy of target table EXCLUDING guests currently at this table
            already_at_target = {g.id for g in guests if g.table_id == target_table.id}
            existing_guests = target_table.guests.exclude(id__in=already_at_target)
            current_heads = sum(
                calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
                for g in existing_guests
            )

            if not force and current_heads + moving_heads > target_table.capacity:
                raise ValidationError({
                    'code': 'table_over_capacity',
                    'detail': f"Table {target_table.table_number} capacity ({target_table.capacity}) would be exceeded (needs {current_heads + moving_heads} seats).",
                    'table_capacity': target_table.capacity,
                    'current_heads': current_heads,
                    'moving_heads': moving_heads,
                })

        # Apply update
        now = timezone.now()
        for g in guests:
            g.table = target_table
            g.updated_at = now
            g.save(update_fields=['table', 'updated_at'])

        locked_event.version = (locked_event.version or 1) + 1
        locked_event.save(update_fields=['version', 'updated_at'])

        occupancy = get_table_occupancy(target_table) if target_table else None

        return {
            'success': True,
            'moved_count': len(guests),
            'target_table': occupancy,
            'new_plan_version': locked_event.version,
        }
