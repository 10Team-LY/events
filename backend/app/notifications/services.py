import logging
from datetime import timedelta
from typing import List, Dict, Any, Optional, Union
from django.db import connection, transaction
from django.utils import timezone
from django.contrib.auth import get_user_model

from notifications.types import get_notification_spec, NotificationPriority, NotificationTypeSpec
from notifications.models import Notification, NotificationPreference, Device, NotificationDelivery, DeliveryStatus
from sync.service import record_changes_bulk

logger = logging.getLogger('notifications.services')


def create_push_deliveries_for_notification(
    notification: Notification,
    spec: NotificationTypeSpec,
    params: Dict[str, Any],
    expires_in_hours: int = 24,
) -> List[NotificationDelivery]:
    """
    Creates Transactional Outbox rows (NotificationDelivery) for each active device
    registered to the notification recipient.
    Must be called inside an active transaction.atomic() block.
    """
    schema_name = connection.schema_name
    devices = list(Device.objects.filter(user=notification.recipient))
    if not devices:
        logger.warning(
            "[PUSH_NO_DEVICES] Recipient user '%s' (ID %s) has 0 registered devices in schema '%s'. Push delivery skipped.",
            getattr(notification.recipient, 'username', 'unknown'),
            notification.recipient_id,
            schema_name,
        )
        return []

    tenant = getattr(connection, 'tenant', None)
    tenant_slug = str(getattr(tenant, 'slug', connection.schema_name))
    now = timezone.now()
    expires_at = now + timedelta(hours=expires_in_hours)

    deliveries = []
    for device in devices:
        locale = device.locale or 'ar'
        title = spec.render_title(params, locale=locale) if not spec.is_data_only else ''
        body = spec.render_body(params, locale=locale) if not spec.is_data_only else ''

        # Prepare strictly string data payload for FCM
        refresh_scopes = spec.get_refresh_scopes(params)
        data_payload: Dict[str, str] = {
            'type': str(spec.name),
            'notification_id': str(notification.id),
            'tenant': tenant_slug,
            'tenant_slug': tenant_slug,
            'locale': locale,
            'refresh': ','.join(refresh_scopes) if refresh_scopes else 'notifications',
            'title': title,
            'body': body,
        }
        if notification.event_id:
            data_payload['event_id'] = str(notification.event_id)

        for k, v in params.items():
            if v is not None and k not in data_payload:
                data_payload[str(k)] = str(v)

        idempotency_key = f"{notification.id}:{device.id}:{device.token[:16]}"

        delivery, created = NotificationDelivery.objects.get_or_create(
            idempotency_key=idempotency_key,
            defaults={
                'tenant_slug': tenant_slug,
                'schema_name': schema_name,
                'recipient': notification.recipient,
                'device': device,
                'device_token': device.token,
                'notification': notification,
                'notification_type': spec.name,
                'title': title,
                'body': body,
                'data_payload': data_payload,
                'status': DeliveryStatus.QUEUED,
                'attempts': 0,
                'next_retry_at': now,
                'expires_at': expires_at,
            },
        )
        deliveries.append(delivery)

    return deliveries


def notify(
    notification_type: str,
    recipients: Union[Any, List[Any]],
    params: Optional[Dict[str, Any]] = None,
    event: Optional[Any] = None,
    skip_dedupe: bool = False,
    enqueue_delivery: bool = True,
) -> List[Notification]:
    """
    Authoritative public entry point for dispatching notifications.
    Other apps must ONLY call this function and must NEVER import Firebase directly.

    Responsibilities:
    1. Validates notification specification exists in registry.
    2. Validates recipients belong to the current active tenant schema.
    3. Checks user category preferences (critical types CANNOT be muted).
    4. Dedupes redundant pushes within collapse/cooldown window.
    5. Writes Notification inbox rows in the tenant database.
    6. Emits change logs to the sync engine (SyncRegistry + ChangeLog).
    7. Creates NotificationDelivery transactional outbox records.
    8. Enqueues delivery task on dedicated Celery queue 'notifications'.
    """
    spec = get_notification_spec(notification_type)
    if not spec:
        logger.error("[NOTIFY_FAILED] Unknown notification type '%s'", notification_type)
        return []

    params = params or {}
    if event and 'event_id' not in params:
        params['event_id'] = getattr(event, 'id', None)
    if event and 'event_title' not in params:
        params['event_title'] = getattr(event, 'title', '')

    User = get_user_model()
    if not isinstance(recipients, (list, set, tuple)):
        raw_recipients = [recipients]
    else:
        raw_recipients = list(recipients)

    if not raw_recipients:
        return []

    # Extract user IDs
    user_ids = []
    for r in raw_recipients:
        if isinstance(r, User):
            user_ids.append(r.id)
        elif isinstance(r, (int, str)):
            try:
                user_ids.append(int(r))
            except ValueError:
                pass

    if not user_ids:
        return []

    # Verify recipients strictly exist in the current tenant schema
    valid_users = list(User.objects.filter(id__in=user_ids, is_active=True))
    if not valid_users:
        logger.warning("[NOTIFY_SKIPPED] No active tenant users found for IDs: %s", user_ids)
        return []

    # Preference filtering: check disabled categories (critical types cannot be muted)
    filtered_users = []
    if spec.is_mutable and spec.priority != NotificationPriority.CRITICAL:
        disabled_user_ids = set(
            NotificationPreference.objects.filter(
                user__in=valid_users,
                category=spec.category,
                enabled=False,
            ).values_list('user_id', flat=True)
        )
        filtered_users = [u for u in valid_users if u.id not in disabled_user_ids]
    else:
        filtered_users = valid_users

    if not filtered_users:
        logger.info("[NOTIFY_MUTED] All %d recipients muted category '%s'", len(valid_users), spec.category)
        return []

    # Deduplication check: check identical notification in recent window (e.g. 5 minutes)
    if not skip_dedupe:
        dedupe_window = timezone.now() - timedelta(minutes=5)
        existing_recent = set(
            Notification.objects.filter(
                recipient__in=filtered_users,
                type=spec.name,
                event=event,
                created_at__gte=dedupe_window,
            ).values_list('recipient_id', flat=True)
        )

        recipients_to_notify = [u for u in filtered_users if u.id not in existing_recent]
        if not recipients_to_notify:
            logger.debug("[NOTIFY_DEDUPED] Suppressed duplicate notification '%s' within window", spec.name)
            return []
    else:
        recipients_to_notify = filtered_users

    created_notifications = []
    created_deliveries: List[NotificationDelivery] = []

    with transaction.atomic():
        for user in recipients_to_notify:
            notif = Notification.objects.create(
                recipient=user,
                type=spec.name,
                params=params,
                event=event,
                is_read=False,
                version=1,
            )
            created_notifications.append(notif)

            # Create transactional outbox deliveries
            delivs = create_push_deliveries_for_notification(
                notification=notif,
                spec=spec,
                params=params,
            )
            created_deliveries.extend(delivs)

        # Record changes in sync engine ChangeLog
        try:
            record_changes_bulk([
                {
                    'entity': 'notifications',
                    'object_id': n.id,
                    'op': 'upsert',
                    'version': n.version,
                }
                for n in created_notifications
            ])
        except Exception as e:
            logger.error("[NOTIFY_SYNC_ERROR] Failed recording ChangeLog for notifications: %s", e)

        # Enqueue Celery delivery tasks strictly on_commit to guarantee DB rows exist
        schema_name = connection.schema_name
        delivery_ids = [str(d.id) for d in created_deliveries]

        if enqueue_delivery and delivery_ids:
            try:
                from notifications.tasks import send_push_notification
                for deliv_id in delivery_ids:
                    transaction.on_commit(
                        (lambda d_id=deliv_id, s_name=schema_name: send_push_notification.delay(
                            delivery_id=d_id,
                            schema_name=s_name,
                        ))
                    )
            except Exception as e:
                logger.warning(
                    "[NOTIFY_CELERY_WARN] Could not enqueue send_push_notification directly (%s).",
                    e,
                )

    logger.info(
        "[NOTIFY_ENQUEUED] Type=%s InboxCount=%d OutboxDeliveries=%d Schema=%s",
        spec.name,
        len(created_notifications),
        len(created_deliveries),
        schema_name,
    )
    return created_notifications
