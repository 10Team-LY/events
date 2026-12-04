import logging
from datetime import timedelta

from celery import shared_task
from django.conf import settings
from django.db.models import Q
from django.utils import timezone
from django_tenants.utils import get_public_schema_name, get_tenant_model, schema_context

from .models import (
    CampaignStatus,
    DailyMessagingUsage,
    InvitationCampaign,
    InvitationCardAsset,
    InvitationDeliveryStatus,
    InvitationOutbox,
    WebhookInboxEvent,
)
from .signals import _safe_delete_many

logger = logging.getLogger('events')


def cleanup_expired_assets_for_current_schema(*, retention_days: int | None = None) -> int:
    """Deletes InvitationCardAsset rows and backing files 30 days after event ends."""
    days = retention_days if retention_days is not None else int(getattr(settings, 'INVITATION_ASSET_RETENTION_DAYS', 30) or 30)
    cutoff = timezone.now() - timedelta(days=days)
    expired_qs = InvitationCardAsset.objects.filter(
        Q(event__ends_at__isnull=False, event__ends_at__lt=cutoff)
        | Q(event__ends_at__isnull=True, event__date__lt=cutoff)
    )
    paths = list(expired_qs.values_list('file_path', flat=True))
    deleted_count, _ = expired_qs.delete()
    _safe_delete_many(paths)
    return deleted_count


@shared_task(name='invitations.tasks.cleanup_expired_invitation_assets_task')
def cleanup_expired_invitation_assets_task(retention_days: int | None = None) -> int:
    """Periodic Celery Beat task cleaning expired invitation card assets per tenant schema."""
    TenantModel = get_tenant_model()
    total_deleted = 0
    for tenant in list(TenantModel.objects.exclude(schema_name='public')):
        with schema_context(tenant.schema_name):
            count = cleanup_expired_assets_for_current_schema(retention_days=retention_days)
            total_deleted += count
            if count:
                logger.info(
                    '[INVITATIONS_CLEANUP] Deleted %d expired card assets in schema=%s',
                    count,
                    tenant.schema_name,
                )
    return total_deleted


@shared_task(name='invitations.tasks.cleanup_old_webhook_logs_task', queue='whatsapp')
def cleanup_old_webhook_logs_task(retention_days: int | None = None) -> int:
    """Cleans processed WebhookInboxEvent, expired DailyMessagingUsage, and orphaned MessagingDeliveryIndex rows."""
    days = retention_days if retention_days is not None else int(getattr(settings, 'WEBHOOK_INBOX_RETENTION_DAYS', 30) or 30)
    cutoff = timezone.now() - timedelta(days=days)
    usage_cutoff = cutoff.date()
    TenantModel = get_tenant_model()
    total_deleted = 0

    for tenant in list(TenantModel.objects.exclude(schema_name='public')):
        with schema_context(tenant.schema_name):
            deleted_inbox, _ = WebhookInboxEvent.objects.filter(created_at__lt=cutoff).delete()
            DailyMessagingUsage.objects.filter(usage_date__lt=usage_cutoff).delete()
            total_deleted += deleted_inbox

    try:
        from tenants.models import MessagingDeliveryIndex

        with schema_context(get_public_schema_name()):
            deleted_idx, _ = MessagingDeliveryIndex.objects.filter(created_at__lt=cutoff).delete()
            total_deleted += deleted_idx
    except Exception as exc:
        logger.warning('[WA_INDEX_CLEANUP_SKIP] %s', exc)

    return total_deleted


@shared_task(name='invitations.tasks.purge_expired_tombstones_task', queue='whatsapp')
def purge_expired_tombstones_task(retention_days: int | None = None) -> int:
    """Purges sync Tombstone rows older than TOMBSTONE_RETENTION_DAYS across all tenant schemas."""
    from sync.service import purge_expired_tombstones

    days = retention_days if retention_days is not None else int(getattr(settings, 'TOMBSTONE_RETENTION_DAYS', 30) or 30)
    TenantModel = get_tenant_model()
    total_purged = 0
    for tenant in list(TenantModel.objects.exclude(schema_name='public')):
        with schema_context(tenant.schema_name):
            total_purged += purge_expired_tombstones(days=days)
    return total_purged


@shared_task(name='invitations.tasks.dispatch_day_before_reminders_task', queue='whatsapp')
def dispatch_day_before_reminders_task() -> int:
    """
    Hourly Beat job that automatically creates & launches `reminder_day_before`
    campaigns inside quiet hours for upcoming personal_invites events 20-28h out.
    """
    from events.models import AccessMode, Event, EventStatus
    from .messaging_service import create_or_launch_campaign
    from .models import InvitationMessageKind
    from .reminders import compute_send_delay_seconds, select_day_before_reminder_candidates

    from tenants.tasks import active_non_deleting_tenants
    now = timezone.now()
    window_start = now + timedelta(hours=20)
    window_end = now + timedelta(hours=28)
    launched = 0

    for tenant in list(active_non_deleting_tenants()):
        with schema_context(tenant.schema_name):
            events = list(
                Event.objects.filter(
                    access_mode=AccessMode.PERSONAL_INVITES,
                    status=EventStatus.UPCOMING,
                    date__gte=window_start,
                    date__lte=window_end,
                ).select_related('venue', 'organizer')
            )
            for event in events:
                delay_secs, _ = compute_send_delay_seconds(event, now=now)
                if delay_secs > 0:
                    continue
                if not select_day_before_reminder_candidates(event).exists():
                    continue
                if InvitationCampaign.objects.filter(
                    event=event,
                    campaign_kind=InvitationMessageKind.REMINDER_DAY_BEFORE,
                ).exists():
                    continue
                try:
                    create_or_launch_campaign(
                        event=event,
                        user=event.organizer,
                        action_mode='send_now',
                        filter_mode='confirmed',
                        consent_accepted=True,
                        campaign_kind=InvitationMessageKind.REMINDER_DAY_BEFORE,
                        name=f'{event.title[:100]} (Day-Before Reminder)',
                        defer_over_cap=True,
                    )
                    launched += 1
                except Exception as exc:
                    logger.warning('[DAY_BEFORE_REMINDER_SKIP] schema=%s event=%s err=%s', tenant.schema_name, event.id, exc)
    return launched


@shared_task(
    name='invitations.tasks.send_whatsapp_invitation_task',
    queue='whatsapp',
    bind=True,
    acks_late=True,
    reject_on_worker_lost=True,
    time_limit=45,
    soft_time_limit=30,
    max_retries=None,
)
def send_whatsapp_invitation_task(self, outbox_id: str, schema_name: str) -> str:
    """Delivers an InvitationOutbox item asynchronously within its tenant schema."""
    from tenants.tasks import is_tenant_active_for_background
    from .messaging_service import process_outbox_item

    if not is_tenant_active_for_background(schema_name):
        return 'skipped_tenant_inactive_or_deleting'
    return process_outbox_item(outbox_id, schema_name)


@shared_task(
    name='invitations.tasks.process_whatsapp_webhook_task',
    queue='whatsapp',
    bind=True,
    acks_late=True,
    reject_on_worker_lost=True,
    time_limit=45,
    soft_time_limit=30,
)
def process_whatsapp_webhook_task(self, schema_name: str, payload: dict, provider_name: str = 'placeholder_whatsapp') -> dict:
    """Parses and applies normalized webhook events inside the target tenant schema."""
    from tenants.tasks import is_tenant_active_for_background
    from integrations.factory import get_messaging_provider
    from .messaging_service import apply_webhook_events, resolve_tenant_messaging_config

    if not is_tenant_active_for_background(schema_name):
        return {'skipped': True, 'reason': 'tenant_inactive_or_deleting'}
    config = resolve_tenant_messaging_config(schema_name)
    provider = get_messaging_provider(config)
    events = provider.parse_webhook(payload)
    return apply_webhook_events(events, schema_name=schema_name, provider_name=provider_name or provider.provider_name)


@shared_task(name='invitations.tasks.sweep_stuck_invitation_outbox_task', queue='whatsapp')
def sweep_stuck_invitation_outbox_task() -> int:
    """
    Safety-net sweeper re-enqueuing overdue QUEUED / RETRYING InvitationOutbox rows
    across active tenants so transient worker restarts never drop invitations.
    """
    from tenants.tasks import active_non_deleting_tenants
    now = timezone.now()
    stale_cutoff = now - timedelta(minutes=2)
    requeued = 0

    for tenant in list(active_non_deleting_tenants()):
        with schema_context(tenant.schema_name):
            due_ids = list(
                InvitationOutbox.objects.filter(
                    status__in=[InvitationDeliveryStatus.QUEUED, InvitationDeliveryStatus.RETRYING],
                )
                .filter(Q(next_retry_at__lte=now) | Q(next_retry_at__isnull=True, updated_at__lte=stale_cutoff))
                .values_list('id', flat=True)[:100]
            )
            for oid in due_ids:
                send_whatsapp_invitation_task.apply_async(args=[str(oid), tenant.schema_name], queue='whatsapp')
                requeued += 1

    return requeued


@shared_task(name='invitations.tasks.dispatch_scheduled_campaigns_task', queue='whatsapp')
def dispatch_scheduled_campaigns_task() -> int:
    """Promotes due SCHEDULED campaigns whose scheduled_at <= now to SENDING."""
    from .messaging_service import resume_campaign

    from tenants.tasks import active_non_deleting_tenants
    now = timezone.now()
    launched = 0

    for tenant in list(active_non_deleting_tenants()):
        with schema_context(tenant.schema_name):
            due_campaigns = list(
                InvitationCampaign.objects.filter(
                    status=CampaignStatus.SCHEDULED,
                    scheduled_at__lte=now,
                ).select_related('created_by')[:50]
            )
            for camp in due_campaigns:
                try:
                    resume_campaign(camp, camp.created_by)
                    launched += 1
                except Exception as exc:
                    logger.warning('[SCHEDULED_CAMPAIGN_ERR] id=%s err=%s', camp.id, exc)

    return launched
