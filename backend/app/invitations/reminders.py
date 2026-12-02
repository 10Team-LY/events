"""
Phase 6.1 Reminder candidate selection, Africa/Tripoli quiet-hours computation,
and bilingual reminder parameter builders.
"""
from __future__ import annotations

from datetime import datetime, time, timedelta, timezone as dt_timezone
from typing import Dict, List, Optional, Tuple
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from django.db.models import Q, QuerySet
from django.utils import timezone

from events.maps import build_directions_urls
from events.models import Event, EventGuest, RSVPStatus

from .models import InvitationDeliveryStatus, InvitationMessageKind, InvitationOutbox

DEFAULT_SEND_TIMEZONE = 'Africa/Tripoli'


def _safe_zoneinfo(tz_name: Optional[str]) -> ZoneInfo:
    name = (tz_name or DEFAULT_SEND_TIMEZONE).strip() or DEFAULT_SEND_TIMEZONE
    try:
        return ZoneInfo(name)
    except ZoneInfoNotFoundError:
        return ZoneInfo(DEFAULT_SEND_TIMEZONE)


def compute_send_delay_seconds(
    event: Optional[Event],
    *,
    now: Optional[datetime] = None,
) -> Tuple[int, Optional[datetime]]:
    """
    Returns (delay_seconds, next_window_start_utc).
    Inside the event's send window (`send_window_start` .. `send_window_end` in
    `send_timezone`, default 09:00-22:00 Africa/Tripoli) returns (0, None).
    Outside the window returns positive delay until the next window opens.
    """
    current_utc = (now or timezone.now()).astimezone(dt_timezone.utc)
    if event is None:
        tz = ZoneInfo(DEFAULT_SEND_TIMEZONE)
        start_t = time(9, 0)
        end_t = time(22, 0)
    else:
        tz = _safe_zoneinfo(getattr(event, 'send_timezone', None))
        start_t = getattr(event, 'send_window_start', None) or time(9, 0)
        end_t = getattr(event, 'send_window_end', None) or time(22, 0)

    local_now = current_utc.astimezone(tz)
    local_time = local_now.time().replace(tzinfo=None)

    if start_t == end_t:
        return 0, None

    if start_t < end_t:
        if start_t <= local_time < end_t:
            return 0, None
        target_date = local_now.date() if local_time < start_t else (local_now.date() + timedelta(days=1))
        next_local = datetime.combine(target_date, start_t, tzinfo=tz)
    else:
        # Overnight active window (e.g. 20:00 .. 06:00)
        if local_time >= start_t or local_time < end_t:
            return 0, None
        next_local = datetime.combine(local_now.date(), start_t, tzinfo=tz)

    next_utc = next_local.astimezone(dt_timezone.utc)
    delay = max(1, int((next_utc - current_utc).total_seconds()))
    return delay, next_utc


def select_no_reply_reminder_candidates(
    event: Event,
    *,
    after_days: int = 3,
    now: Optional[datetime] = None,
) -> QuerySet[EventGuest]:
    """
    Pending guests with valid phone, not opted out (`do_not_message=False`),
    who received an invitation at least `after_days` ago and have not already
    been queued/sent a no-reply reminder.
    """
    already_reminded_ids = InvitationOutbox.objects.filter(
        event=event,
        message_kind=InvitationMessageKind.REMINDER_NO_REPLY,
    ).exclude(
        status__in=[InvitationDeliveryStatus.FAILED, InvitationDeliveryStatus.CANCELLED]
    ).values_list('event_guest_id', flat=True)

    qs = (
        EventGuest.objects.filter(
            event=event,
            snapshot_phone__gt='',
            do_not_message=False,
            rsvp_status=RSVPStatus.PENDING,
        )
        .exclude(id__in=already_reminded_ids)
        .select_related('event', 'event__venue', 'table')
    )
    if after_days and after_days > 0:
        cutoff = (now or timezone.now()) - timedelta(days=after_days)
        qs = qs.filter(Q(whatsapp_sent_at__lte=cutoff) | Q(rsvp_sent_at__lte=cutoff))
    return qs


def select_day_before_reminder_candidates(event: Event) -> QuerySet[EventGuest]:
    """
    Confirmed guests with valid phone, not opted out (`do_not_message=False`),
    who have not yet received a day-before reminder for this event.
    """
    already_reminded_ids = InvitationOutbox.objects.filter(
        event=event,
        message_kind=InvitationMessageKind.REMINDER_DAY_BEFORE,
    ).exclude(
        status__in=[InvitationDeliveryStatus.FAILED, InvitationDeliveryStatus.CANCELLED]
    ).values_list('event_guest_id', flat=True)

    return (
        EventGuest.objects.filter(
            event=event,
            snapshot_phone__gt='',
            do_not_message=False,
            rsvp_status=RSVPStatus.CONFIRMED,
        )
        .exclude(id__in=already_reminded_ids)
        .select_related('event', 'event__venue', 'table')
    )


def build_reminder_message_params(
    event: Event,
    guest: EventGuest,
    *,
    kind: str,
    lang: str = 'ar',
) -> Tuple[List[str], str, Dict[str, str]]:
    """
    Builds template body parameters, human-readable preview text, and snapshot metadata
    for `reminder_no_reply` and `reminder_day_before`.
    """
    directions = build_directions_urls(
        event.effective_latitude,
        event.effective_longitude,
        place_id=getattr(event.venue, 'place_id', None) if event.venue_id else None,
    )
    map_url = (
        directions.get('directions_url_google')
        or directions.get('directions_url_osm')
        or event.effective_maps_url
        or ''
    )
    venue_name = event.effective_venue_name or ''
    table_number = ''
    if guest.table_id and guest.table:
        table_number = str(guest.table.table_number or '').strip()

    if kind == InvitationMessageKind.REMINDER_DAY_BEFORE:
        if lang == 'en':
            table_txt = f'Table {table_number}' if table_number else 'Assigned at gate'
            map_txt = f' Directions: {map_url}' if map_url else ''
            preview = (
                f"Reminder: We look forward to welcoming you tomorrow, {guest.name}, at {event.title}"
                f"{f' ({venue_name})' if venue_name else ''}. {table_txt}.{map_txt}"
            )
        else:
            table_txt = f'طاولة رقم {table_number}' if table_number else 'تُحدّد عند البوابة'
            map_txt = f' موقع القاعة: {map_url}' if map_url else ''
            preview = (
                f"تذكير: يسعدنا استقبالكم غداً {guest.name} في {event.title}"
                f"{f' ({venue_name})' if venue_name else ''}. {table_txt}.{map_txt}"
            )
        params = [guest.name, event.title, venue_name, table_txt, map_url]
        meta = {'table_number': table_number, 'map_url': map_url}
        return params, preview, meta

    if lang == 'en':
        map_txt = f' Directions: {map_url}' if map_url else ''
        preview = (
            f"Friendly reminder, {guest.name}: Please confirm your attendance for {event.title}"
            f"{f' at {venue_name}' if venue_name else ''}.{map_txt}"
        )
    else:
        map_txt = f' موقع القاعة: {map_url}' if map_url else ''
        preview = (
            f"تذكير لطيف {guest.name}: نرجو تأكيد حضوركم لفعالية {event.title}"
            f"{f' في {venue_name}' if venue_name else ''}.{map_txt}"
        )
    params = [guest.name, event.title, venue_name, map_url]
    meta = {'table_number': table_number, 'map_url': map_url}
    return params, preview, meta
