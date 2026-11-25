import logging
from datetime import timedelta
from celery import shared_task
from django.conf import settings
from django.utils import timezone
from .models import Event, EventStatus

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
