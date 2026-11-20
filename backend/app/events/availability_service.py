import logging
from datetime import datetime, timedelta, time
from django.utils import timezone
from .models import Event, EventStatus, Venue

logger = logging.getLogger(__name__)


def check_venue_conflicts(venue_id: int, start: datetime, end: datetime, exclude_event_id: int = None):
    """
    Checks if a venue has conflicting events within the half-open time range [start, end).
    An event ending exactly when another starts is NOT a conflict.
    Only upcoming and live events create conflicts; draft, cancelled, and finished events do not.
    """
    qs = Event.objects.filter(
        venue_id=venue_id,
        status__in=[EventStatus.UPCOMING, EventStatus.LIVE],
        is_active=True,
        date__lt=end,
        ends_at__gt=start,
    )
    if exclude_event_id:
        qs = qs.exclude(id=exclude_event_id)
    return list(qs.order_by('date'))


def find_next_available_slots(
    venue_id: int,
    duration: timedelta,
    preferred_start: datetime,
    limit: int = 3,
    exclude_event_id: int = None,
):
    """
    Suggests up to `limit` non-overlapping time windows of length `duration`
    at the specified venue, starting from `preferred_start` across today and subsequent days.
    """
    slots = []
    current_search_start = preferred_start
    max_days_ahead = 7

    # Ensure search starts at or in the future
    now = timezone.now()
    if current_search_start < now:
        current_search_start = now + timedelta(minutes=30)

    # Standard candidate start hours for events if stepping through days: 10:00, 14:00, 18:00, 20:00
    candidate_hours = [10, 14, 18, 20]

    # First check immediately after existing conflicts on the same day
    conflicts = check_venue_conflicts(
        venue_id,
        current_search_start,
        current_search_start + duration,
        exclude_event_id=exclude_event_id,
    )

    if not conflicts:
        slots.append({
            'starts_at': current_search_start,
            'ends_at': current_search_start + duration,
        })
    else:
        # Check right after the latest conflicting event on that day
        latest_conflict = max(conflicts, key=lambda e: e.ends_at)
        candidate_slot_start = latest_conflict.ends_at
        if candidate_slot_start.date() == current_search_start.date():
            subsequent_conflicts = check_venue_conflicts(
                venue_id,
                candidate_slot_start,
                candidate_slot_start + duration,
                exclude_event_id=exclude_event_id,
            )
            if not subsequent_conflicts:
                slots.append({
                    'starts_at': candidate_slot_start,
                    'ends_at': candidate_slot_start + duration,
                })

    # Search subsequent candidate times over the next days
    days_checked = 0
    base_date = current_search_start.date()

    while len(slots) < limit and days_checked < max_days_ahead:
        target_date = base_date + timedelta(days=days_checked)
        for hour in candidate_hours:
            candidate_dt = timezone.make_aware(
                datetime.combine(target_date, time(hour, 0)),
                timezone.get_current_timezone(),
            )
            if candidate_dt <= current_search_start:
                continue

            # Don't duplicate an already found slot
            if any(s['starts_at'] == candidate_dt for s in slots):
                continue

            candidate_end = candidate_dt + duration
            c = check_venue_conflicts(venue_id, candidate_dt, candidate_end, exclude_event_id=exclude_event_id)
            if not c:
                slots.append({
                    'starts_at': candidate_dt,
                    'ends_at': candidate_end,
                })
                if len(slots) >= limit:
                    break
        days_checked += 1

    return slots


def get_venues_availability(venue_ids: list, start: datetime, end: datetime, exclude_event_id: int = None):
    """
    Batch evaluates availability for a list of venue IDs within [start, end) in a single query.
    Returns a dict mapping venue_id to availability details.
    """
    duration = end - start
    if duration <= timedelta(0):
        duration = timedelta(hours=4)

    # Single query for all conflicts across all requested venues
    conflicts_qs = Event.objects.filter(
        venue_id__in=venue_ids,
        status__in=[EventStatus.UPCOMING, EventStatus.LIVE],
        is_active=True,
        date__lt=end,
        ends_at__gt=start,
    ).select_related('venue')

    if exclude_event_id:
        conflicts_qs = conflicts_qs.exclude(id=exclude_event_id)

    # Group conflicts by venue_id
    venue_conflicts = {v_id: [] for v_id in venue_ids}
    for ev in conflicts_qs:
        venue_conflicts[ev.venue_id].append(ev)

    results = []
    for v_id in venue_ids:
        c_list = venue_conflicts.get(v_id, [])
        is_available = len(c_list) == 0
        formatted_conflicts = [
            {
                'event_id': c.id,
                'title': c.title,
                'starts_at': c.date.isoformat(),
                'ends_at': c.ends_at.isoformat() if c.ends_at else None,
            }
            for c in c_list
        ]

        next_slots = []
        if not is_available:
            next_slots = find_next_available_slots(
                venue_id=v_id,
                duration=duration,
                preferred_start=start,
                limit=3,
                exclude_event_id=exclude_event_id,
            )

        results.append({
            'venue_id': v_id,
            'available': is_available,
            'conflicts': formatted_conflicts,
            'next_available_slots': [
                {
                    'starts_at': s['starts_at'].isoformat(),
                    'ends_at': s['ends_at'].isoformat(),
                }
                for s in next_slots
            ],
        })

    return results
