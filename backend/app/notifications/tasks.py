import logging
from datetime import timedelta
from typing import List, Optional
from celery import shared_task
from django.conf import settings
from django.utils import timezone
from django.db.models import Count, Q
from django_tenants.utils import schema_context, get_public_schema_name

from notifications.models import Notification, Device
from notifications.types import get_notification_spec
from notifications.providers import get_notification_provider

logger = logging.getLogger('notifications.tasks')


@shared_task(
    name='notifications.tasks.deliver_notifications_task',
    queue='notifications',
    bind=True,
    max_retries=3,
    default_retry_delay=10,
)
def deliver_notifications_task(self, notification_ids: List[int], schema_name: str):
    """
    Celery task delivering push notifications via active provider.
    Runs strictly inside the recipient tenant schema.
    """
    if not notification_ids:
        return

    with schema_context(schema_name):
        notifications = list(
            Notification.objects.filter(id__in=notification_ids).select_related('recipient', 'event')
        )
        if not notifications:
            logger.info("[DELIVER_TASK] No notifications found for IDs %s in schema %s", notification_ids, schema_name)
            return

        provider = get_notification_provider()

        for notif in notifications:
            spec = get_notification_spec(notif.type)
            if not spec:
                continue

            # Fetch registered devices for recipient
            devices = list(Device.objects.filter(user=notif.recipient))
            if not devices:
                logger.debug(
                    "[DELIVER_TASK_NO_DEVICES] User %s has 0 registered devices. Push wake-up skipped.",
                    notif.recipient.username,
                )
                continue

            tokens = [d.token for d in devices]
            locale = devices[0].locale if devices else 'ar'
            params = dict(notif.params)
            params['notification_id'] = notif.id
            if notif.event_id:
                params['event_id'] = notif.event_id
                if notif.event and 'event_title' not in params:
                    params['event_title'] = notif.event.title

            result = provider.send_multicast(
                tokens=tokens,
                spec=spec,
                params=params,
                locale=locale,
            )

            # Purge stale/unregistered tokens reported by FCM
            if result.unregistered_tokens:
                deleted_count, _ = Device.objects.filter(token__in=result.unregistered_tokens).delete()
                logger.info("[DELIVER_TASK_PRUNED] Deleted %d unregistered tokens from tenant DB", deleted_count)

            # Retry transient failures if all tokens failed and errors were transient
            if result.failure_count > 0 and result.success_count == 0 and result.transient_error_tokens:
                if self.request.retries < self.max_retries:
                    logger.warning(
                        "[DELIVER_TASK_RETRY] Transient failure delivering notif %d. Retrying (attempt %d)...",
                        notif.id,
                        self.request.retries + 1,
                    )
                    raise self.retry(countdown=5 * (2 ** self.request.retries))


@shared_task(name='notifications.tasks.rsvp_digest_periodic_task', queue='notifications')
def rsvp_digest_periodic_task():
    """
    Celery Beat periodic task aggregating RSVPs since last run per organizer.
    Iterates tenant schemas safely.
    Skips notification completely if 0 RSVPs occurred.
    """
    from tenants.models import Client
    from notifications.services import notify
    from events.models import Event, EventGuest, RSVPStatus

    public_schema = get_public_schema_name()
    tenants = list(Client.objects.exclude(schema_name=public_schema))

    interval_minutes = getattr(settings, 'RSVP_DIGEST_INTERVAL_MINUTES', 15)
    cutoff = timezone.now() - timedelta(minutes=interval_minutes)

    for tenant in tenants:
        try:
            with schema_context(tenant.schema_name):
                # Find events that had RSVP activity since cutoff
                events_with_rsvps = (
                    Event.objects.filter(
                        is_active=True,
                        guests__rsvp_responded_at__gte=cutoff,
                    )
                    .distinct()
                    .select_related('organizer')
                )

                for event in events_with_rsvps:
                    if not event.organizer:
                        continue

                    # Aggregate recent responses
                    recent_aggs = event.guests.filter(rsvp_responded_at__gte=cutoff).aggregate(
                        confirmed=Count('id', filter=Q(rsvp_status=RSVPStatus.CONFIRMED)),
                        declined=Count('id', filter=Q(rsvp_status=RSVPStatus.DECLINED)),
                    )
                    confirmed_count = recent_aggs['confirmed'] or 0
                    declined_count = recent_aggs['declined'] or 0

                    # Skip when zero
                    if confirmed_count == 0 and declined_count == 0:
                        continue

                    notify(
                        notification_type='rsvp_digest',
                        recipients=event.organizer,
                        params={
                            'event_id': event.id,
                            'event_title': event.title,
                            'confirmed_count': confirmed_count,
                            'declined_count': declined_count,
                        },
                        event=event,
                    )
                    logger.info(
                        "[RSVP_DIGEST_SENT] Schema=%s Event=%d Confirmed=%d Declined=%d",
                        tenant.schema_name,
                        event.id,
                        confirmed_count,
                        declined_count,
                    )
        except Exception as e:
            logger.error("[RSVP_DIGEST_ERROR] Error running RSVP digest for schema %s: %s", tenant.schema_name, e)


@shared_task(name='notifications.tasks.cleanup_old_notifications_task', queue='notifications')
def cleanup_old_notifications_task(retention_days: Optional[int] = None):
    """
    Periodic task purging old read notifications.
    Keeps inbox lean and query performance optimal.
    """
    from tenants.models import Client
    from sync.service import record_changes_bulk

    if retention_days is None:
        retention_days = getattr(settings, 'NOTIFICATION_RETENTION_DAYS', 30)

    cutoff = timezone.now() - timedelta(days=retention_days)
    public_schema = get_public_schema_name()
    tenants = list(Client.objects.exclude(schema_name=public_schema))

    for tenant in tenants:
        try:
            with schema_context(tenant.schema_name):
                old_notif_ids = list(
                    Notification.objects.filter(
                        is_read=True,
                        read_at__lt=cutoff,
                    ).values_list('id', flat=True)[:1000]
                )
                if old_notif_ids:
                    Notification.objects.filter(id__in=old_notif_ids).delete()
                    try:
                        record_changes_bulk([
                            {
                                'entity': 'notifications',
                                'object_id': nid,
                                'op': 'delete',
                                'version': 1,
                            }
                            for nid in old_notif_ids
                        ])
                    except Exception:
                        pass
                    logger.info("[NOTIF_CLEANUP] Deleted %d old read notifications in schema %s", len(old_notif_ids), tenant.schema_name)
        except Exception as e:
            logger.error("[NOTIF_CLEANUP_ERROR] Schema %s: %s", tenant.schema_name, e)
