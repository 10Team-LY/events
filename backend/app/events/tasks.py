import logging
from datetime import timedelta
from celery import shared_task
from django.conf import settings
from django.utils import timezone
from django_tenants.utils import get_tenant_model, schema_context, get_public_schema_name

from .models import Event, EventStatus, EventStaff

logger = logging.getLogger(__name__)

DRAFT_RETENTION_DAYS = getattr(settings, 'DRAFT_RETENTION_DAYS', 30)


@shared_task
def delete_stale_draft_events(retention_days: int = None):
    """
    Celery beat task to purge draft events older than DRAFT_RETENTION_DAYS.
    Hard deletes the draft events and logs the result.
    """
    days = retention_days or DRAFT_RETENTION_DAYS
    cutoff = timezone.now() - timedelta(days=days)

    stale_drafts = Event.objects.filter(
        status=EventStatus.DRAFT,
        updated_at__lt=cutoff,
    )
    count = stale_drafts.count()
    if count > 0:
        deleted_count, _ = stale_drafts.delete()
        logger.info("Purged %d stale draft events older than %d days (cutoff: %s)", deleted_count, days, cutoff.isoformat())
        return deleted_count
    else:
        logger.info("No stale draft events found older than %d days", days)
        return 0


@shared_task(name='events.tasks.send_event_reminders_task')
def send_event_reminders_task():
    """
    Periodic Celery beat task to send idempotent event reminders to assigned accepted staff:
    1. event_reminder_day_before (sent ~24h before event start).
    2. event_reminder_2h (sent ~2h before event start).
    Skipped for declined staff and non-published events.
    """
    TenantModel = get_tenant_model()
    public_schema = get_public_schema_name()
    tenants = list(
        TenantModel.objects.exclude(schema_name=public_schema).filter(
            is_active=True,
            deletion_requested_at__isnull=True,
        )
    )

    now = timezone.now()
    window_24h_start = now + timedelta(hours=23)
    window_24h_end = now + timedelta(hours=25)

    window_2h_start = now + timedelta(hours=1, minutes=45)
    window_2h_end = now + timedelta(hours=2, minutes=15)

    total_24h_sent = 0
    total_2h_sent = 0

    for tenant in tenants:
        try:
            with schema_context(tenant.schema_name):
                from notifications.models import Notification
                from notifications.services import notify

                # --- 1. 24h Before Reminder ---
                events_24h = Event.objects.filter(
                    status=EventStatus.UPCOMING,
                    is_active=True,
                    date__gte=window_24h_start,
                    date__lte=window_24h_end,
                ).prefetch_related('event_staff_assignments__staff')

                for ev in events_24h:
                    accepted_staff = [
                        es for es in ev.event_staff_assignments.all()
                        if es.response_status == EventStaff.ResponseStatus.ACCEPTED and es.staff and es.staff.is_active
                    ]
                    for es in accepted_staff:
                        already_sent = Notification.objects.filter(
                            recipient=es.staff,
                            type='event_reminder_day_before',
                            event=ev,
                        ).exists()
                        if not already_sent:
                            notify(
                                'event_reminder_day_before',
                                recipients=es.staff,
                                params={
                                    'event_id': ev.id,
                                    'event_title': ev.title,
                                    'gate_name': es.gate_name or 'Main Gate',
                                    'start_time': ev.date.strftime('%I:%M %p') if ev.date else '',
                                    'venue_name': ev.effective_venue_name,
                                },
                                event=ev,
                            )
                            total_24h_sent += 1

                # --- 2. 2h Before Reminder ---
                events_2h = Event.objects.filter(
                    status=EventStatus.UPCOMING,
                    is_active=True,
                    date__gte=window_2h_start,
                    date__lte=window_2h_end,
                ).prefetch_related('event_staff_assignments__staff')

                for ev in events_2h:
                    accepted_staff = [
                        es for es in ev.event_staff_assignments.all()
                        if es.response_status == EventStaff.ResponseStatus.ACCEPTED and es.staff and es.staff.is_active
                    ]
                    for es in accepted_staff:
                        already_sent = Notification.objects.filter(
                            recipient=es.staff,
                            type='event_reminder_2h',
                            event=ev,
                        ).exists()
                        if not already_sent:
                            notify(
                                'event_reminder_2h',
                                recipients=es.staff,
                                params={
                                    'event_id': ev.id,
                                    'event_title': ev.title,
                                    'gate_name': es.gate_name or 'Main Gate',
                                    'venue_name': ev.effective_venue_name,
                                },
                                event=ev,
                            )
                            total_2h_sent += 1

        except Exception as exc:
            logger.error("[REMINDER_TASK_ERROR] Failed processing reminders in schema %s: %s", tenant.schema_name, exc)

    logger.info("[EVENT_REMINDERS_TASK] Sent %d 24h reminders and %d 2h reminders.", total_24h_sent, total_2h_sent)
    return total_24h_sent + total_2h_sent

