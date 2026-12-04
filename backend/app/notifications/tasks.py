import logging
import random
from datetime import timedelta
from typing import List, Optional
from celery import shared_task
from django.conf import settings
from django.db import transaction
from django.utils import timezone
from django.db.models import Count, Q
from django_tenants.utils import schema_context, get_public_schema_name

from notifications.models import Notification, Device, NotificationDelivery, DeliveryStatus
from notifications.types import get_notification_spec
from notifications.providers import get_notification_provider, get_push_provider, PushMessage

logger = logging.getLogger('notifications.tasks')


@shared_task(
    name='notifications.tasks.send_push_notification',
    queue='notifications',
    bind=True,
    acks_late=True,
    reject_on_worker_lost=True,
    time_limit=30,
    soft_time_limit=20,
    max_retries=None,
)
def send_push_notification(self, delivery_id: str, schema_name: str):
    """
    Asynchronous, idempotent Celery task delivering an individual push notification
    from the Transactional Outbox (NotificationDelivery).

    1. Claims the delivery record using SELECT FOR UPDATE inside the tenant schema.
    2. Checks idempotency: exits cleanly if already SENT, FAILED, or EXPIRED.
    3. Verifies expires_at: marks EXPIRED if past expiration.
    4. Increments attempt counter and sets status to SENDING.
    5. Calls PushProvider.send(message) (e.g. FcmHttpV1Provider).
    6. On success -> marks SENT with provider_message_id and sent_at.
    7. On permanent failure -> marks FAILED with error code; deactivates Device if UNREGISTERED.
    8. On transient failure -> schedules retry with jittered exponential backoff up to max attempts.
    """
    from tenants.tasks import is_tenant_active_for_background
    if not is_tenant_active_for_background(schema_name):
        return

    with schema_context(schema_name):
        with transaction.atomic():
            delivery = (
                NotificationDelivery.objects
                .select_for_update()
                .filter(id=delivery_id)
                .first()
            )

            if not delivery:
                logger.warning(
                    "[PUSH_NOT_FOUND] Delivery %s not found in schema %s. Dropping task.",
                    delivery_id,
                    schema_name,
                )
                return

            # Idempotency guard: if already in a terminal state, exit immediately
            if delivery.status in (DeliveryStatus.SENT, DeliveryStatus.FAILED, DeliveryStatus.EXPIRED):
                logger.info(
                    "[PUSH_IDEMPOTENT_EXIT] Delivery %s already in terminal state '%s'. Exiting.",
                    delivery_id,
                    delivery.status,
                )
                return

            now = timezone.now()

            # Expiration check
            if now >= delivery.expires_at:
                delivery.status = DeliveryStatus.EXPIRED
                delivery.save(update_fields=['status', 'updated_at'])
                logger.warning(
                    "[PUSH_EXPIRED] Delivery %s reached expiration (%s). Marking expired.",
                    delivery_id,
                    delivery.expires_at,
                )
                return

            # Advance to SENDING and bump attempts
            delivery.attempts += 1
            delivery.status = DeliveryStatus.SENDING
            delivery.save(update_fields=['attempts', 'status', 'updated_at'])

        logger.info(
            "[PUSH_SENDING] Delivery=%s Attempt=%d Schema=%s Token=%s...",
            delivery_id,
            delivery.attempts,
            schema_name,
            delivery.device_token[:16] if delivery.device_token else 'none',
        )

        # Prepare PushMessage DTO
        remaining_ttl = max(60, int((delivery.expires_at - timezone.now()).total_seconds()))
        is_test = bool(delivery.data_payload.get('is_test', False))
        is_high_priority = is_test or delivery.notification_type in (
            'event_assigned',
            'staff_assigned',
            'staff_declined',
            'staff_accepted_again',
            'event_updated',
            'event_cancelled',
        )

        push_msg = PushMessage(
            device_token=delivery.device_token,
            title=delivery.title or None,
            body=delivery.body or None,
            data=delivery.data_payload or {},
            priority='high' if is_high_priority else 'normal',
            ttl_seconds=remaining_ttl,
            collapse_key=None if is_test else delivery.notification_type,
            channel_id='guestflow_high_importance',
        )

        # Execute push send via PushProvider Port
        provider = get_push_provider()
        result = provider.send(push_msg)

        # Handle delivery result
        with transaction.atomic():
            delivery = (
                NotificationDelivery.objects
                .select_for_update()
                .filter(id=delivery_id)
                .first()
            )
            if not delivery:
                return

            if result.success:
                delivery.status = DeliveryStatus.SENT
                delivery.sent_at = timezone.now()
                delivery.provider_message_id = result.provider_message_id or ''
                delivery.last_error_code = ''
                delivery.last_error_message = ''
                delivery.save(update_fields=['status', 'sent_at', 'provider_message_id', 'last_error_code', 'last_error_message', 'updated_at'])
                logger.info(
                    "[PUSH_SENT] Delivery=%s MessageId=%s Attempts=%d",
                    delivery_id,
                    delivery.provider_message_id,
                    delivery.attempts,
                )
                return

            # Permanent error: do not retry
            if not result.is_transient:
                delivery.status = DeliveryStatus.FAILED
                delivery.last_error_code = result.error_code or 'PERMANENT_ERROR'
                delivery.last_error_message = (result.error_message or '')[:500]
                delivery.save(update_fields=['status', 'last_error_code', 'last_error_message', 'updated_at'])

                if result.should_deactivate_token:
                    deleted_count, _ = Device.objects.filter(token=delivery.device_token).delete()
                    logger.info(
                        "[PUSH_FAILED_TOKEN_PRUNED] Deactivated %d device(s) matching dead token for delivery %s",
                        deleted_count,
                        delivery_id,
                    )

                logger.error(
                    "[PUSH_FAILED] Delivery=%s Permanent error: %s - %s",
                    delivery_id,
                    result.error_code,
                    result.error_message,
                )
                return

            # Transient error: handle exponential backoff and retries
            max_retries = int(getattr(settings, 'PUSH_MAX_RETRIES', 5))
            if delivery.attempts >= max_retries:
                delivery.status = DeliveryStatus.FAILED
                delivery.last_error_code = result.error_code or 'MAX_RETRIES_EXCEEDED'
                delivery.last_error_message = f"Exceeded maximum retries ({max_retries}). Last error: {result.error_message}"[:500]
                delivery.save(update_fields=['status', 'last_error_code', 'last_error_message', 'updated_at'])
                logger.error(
                    "[PUSH_FAILED] Delivery=%s Exceeded maximum attempts (%d). Marking failed.",
                    delivery_id,
                    max_retries,
                )
                return

            # Calculate backoff with jitter
            retry_schedule = getattr(settings, 'PUSH_RETRY_SCHEDULE_SECONDS', [5, 10, 30, 60, 300])
            attempt_idx = min(delivery.attempts - 1, len(retry_schedule) - 1)
            base_delay = retry_schedule[attempt_idx]

            if result.retry_after_seconds:
                delay = max(result.retry_after_seconds, base_delay)
            else:
                jitter = random.uniform(0.8, 1.2)
                delay = max(2, int(base_delay * jitter))

            delivery.status = DeliveryStatus.RETRYING
            delivery.next_retry_at = timezone.now() + timedelta(seconds=delay)
            delivery.last_error_code = result.error_code or 'TRANSIENT_ERROR'
            delivery.last_error_message = (result.error_message or '')[:500]
            delivery.save(update_fields=['status', 'next_retry_at', 'last_error_code', 'last_error_message', 'updated_at'])

            logger.warning(
                "[PUSH_RETRY] Delivery=%s Attempt=%d NextRetryIn=%ds Error=%s",
                delivery_id,
                delivery.attempts,
                delay,
                result.error_code,
            )

        # Trigger Celery retry with countdown
        raise self.retry(countdown=delay)


@shared_task(
    name='notifications.tasks.sweep_stuck_deliveries_task',
    queue='notifications',
)
def sweep_stuck_deliveries_task():
    """
    Self-healing Celery Beat sweeper running every minute.
    Recovers unacknowledged or lost messages due to RabbitMQ restarts or worker crashes:
    1. Re-enqueues deliveries stuck in QUEUED or RETRYING where next_retry_at <= now.
    2. Re-enqueues deliveries stuck in SENDING for > 5 minutes (crashed worker).
    3. Purges historical deliveries older than NOTIFICATION_DELIVERY_RETENTION_DAYS.
    """
    from tenants.models import Client

    public_schema = get_public_schema_name()
    tenants = list(
        Client.objects.exclude(schema_name=public_schema).filter(
            is_active=True,
            deletion_requested_at__isnull=True,
        )
    )
    now = timezone.now()
    stuck_sending_cutoff = now - timedelta(minutes=5)
    retention_days = int(getattr(settings, 'NOTIFICATION_DELIVERY_RETENTION_DAYS', 30))
    retention_cutoff = now - timedelta(days=retention_days)

    total_reenqueued = 0

    for tenant in tenants:
        try:
            with schema_context(tenant.schema_name):
                # 1. Stale retries or queued items whose retry time has passed
                pending_deliveries = list(
                    NotificationDelivery.objects.filter(
                        Q(status__in=[DeliveryStatus.QUEUED, DeliveryStatus.RETRYING], next_retry_at__lte=now) |
                        Q(status=DeliveryStatus.SENDING, updated_at__lte=stuck_sending_cutoff),
                        expires_at__gt=now,
                    )[:50]
                )

                for deliv in pending_deliveries:
                    deliv.status = DeliveryStatus.QUEUED
                    deliv.save(update_fields=['status', 'updated_at'])
                    send_push_notification.delay(str(deliv.id), tenant.schema_name)
                    total_reenqueued += 1

                # 2. Purge old records past retention
                NotificationDelivery.objects.filter(created_at__lt=retention_cutoff).delete()

        except Exception as exc:
            logger.error("[SWEEPER_ERROR] Error sweeping deliveries in schema %s: %s", tenant.schema_name, exc)

    if total_reenqueued > 0:
        logger.info("[SWEEPER_RECOVERED] Successfully re-enqueued %d stuck push deliveries across tenants.", total_reenqueued)


@shared_task(
    name='notifications.tasks.deliver_notifications_task',
    queue='notifications',
    bind=True,
    max_retries=3,
    default_retry_delay=10,
)
def deliver_notifications_task(self, notification_ids: List[int], schema_name: str):
    """
    Legacy multicast task delivering push notifications via active provider.
    Maintained for backward compatibility.
    """
    if not notification_ids:
        return

    from tenants.tasks import is_tenant_active_for_background
    if not is_tenant_active_for_background(schema_name):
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

            if result.unregistered_tokens:
                deleted_count, _ = Device.objects.filter(token__in=result.unregistered_tokens).delete()
                logger.info("[DELIVER_TASK_PRUNED] Deleted %d unregistered tokens from tenant DB", deleted_count)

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
    tenants = list(
        Client.objects.exclude(schema_name=public_schema).filter(
            is_active=True,
            deletion_requested_at__isnull=True,
        )
    )

    interval_minutes = getattr(settings, 'RSVP_DIGEST_INTERVAL_MINUTES', 15)
    cutoff = timezone.now() - timedelta(minutes=interval_minutes)

    for tenant in tenants:
        try:
            with schema_context(tenant.schema_name):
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

                    recent_aggs = event.guests.filter(rsvp_responded_at__gte=cutoff).aggregate(
                        confirmed=Count('id', filter=Q(rsvp_status=RSVPStatus.CONFIRMED)),
                        declined=Count('id', filter=Q(rsvp_status=RSVPStatus.DECLINED)),
                    )
                    confirmed_count = recent_aggs['confirmed'] or 0
                    declined_count = recent_aggs['declined'] or 0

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
    Periodic task purging old notifications older than retention window (default 90 days).
    Deletes records and writes delete tombstones so synced client devices stay pruned.
    """
    from tenants.models import Client
    from sync.service import record_changes_bulk

    if retention_days is None:
        retention_days = getattr(settings, 'NOTIFICATION_RETENTION_DAYS', 90)

    cutoff = timezone.now() - timedelta(days=retention_days)
    public_schema = get_public_schema_name()
    tenants = list(
        Client.objects.exclude(schema_name=public_schema).filter(
            is_active=True,
            deletion_requested_at__isnull=True,
        )
    )

    for tenant in tenants:
        try:
            with schema_context(tenant.schema_name):
                old_notif_ids = list(
                    Notification.objects.filter(
                        created_at__lt=cutoff,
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
                    logger.info("[NOTIF_CLEANUP] Deleted %d notifications older than %d days in schema %s", len(old_notif_ids), retention_days, tenant.schema_name)
        except Exception as e:
            logger.error("[NOTIF_CLEANUP_ERROR] Schema %s: %s", tenant.schema_name, e)
