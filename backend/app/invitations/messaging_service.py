import logging
import os
import random
import uuid
from datetime import timedelta
from typing import Any, Dict, List, Optional, Tuple
from zoneinfo import ZoneInfo

from django.conf import settings
from django.db import IntegrityError, connection, transaction
from django.db.models import Count, Q
from django.utils import timezone
from django_tenants.utils import get_public_schema_name, schema_context

from accounts.models import User
from events.maps import build_directions_urls
from events.models import AccessMode, Event, EventGuest, EventStatus, RSVPStatus, RSVPSource, WhatsAppStatus
from guests.models import Guest as DirectoryGuest
from integrations.adapters.whatsapp_cloud.webhook_parser import mask_phone
from integrations.contracts import (
    IncomingWebhookEvent,
    MessagingConfigurationError,
    SessionMediaRequest,
    TemplateMessageRequest,
    TenantMessagingConfig,
)
from integrations.factory import build_default_messaging_config, get_messaging_provider
from sync.envelope import create_mutation_envelope_for_instances
from sync.models import ChangeLog
from sync.service import record_change
from tenants.models import MessagingDeliveryIndex, PlatformAuditLog, TenantMessagingEndpoint

from .assets_service import get_or_render_card_asset, resolve_render_params
from .message_composer import render_message_with_warnings
from .models import (
    CampaignStatus,
    DailyMessagingUsage,
    InvitationCampaign,
    InvitationDeliveryStatus,
    InvitationMessageKind,
    InvitationOutbox,
    TenantMessagingSettings,
    WebhookInboxEvent,
)
from .reminders import (
    DEFAULT_SEND_TIMEZONE,
    build_reminder_message_params,
    compute_send_delay_seconds,
    select_day_before_reminder_candidates,
    select_no_reply_reminder_candidates,
)

logger = logging.getLogger('events')

MAX_BATCH_INVITE_SIZE = 500


class DailyCapExceededError(ValueError):
    """Raised when sending would exceed the tenant's daily unique WhatsApp recipient cap."""

    def __init__(self, message: str, *, used_today: int = 0, daily_cap: int = 250):
        super().__init__(message)
        self.code = 'daily_recipient_cap_reached'
        self.used_today = used_today
        self.daily_cap = daily_cap
_STATUS_ORDER = {
    InvitationDeliveryStatus.QUEUED: 0,
    InvitationDeliveryStatus.RETRYING: 0,
    InvitationDeliveryStatus.SENDING: 1,
    InvitationDeliveryStatus.SENT: 2,
    InvitationDeliveryStatus.DELIVERED: 3,
    InvitationDeliveryStatus.READ: 4,
    InvitationDeliveryStatus.FAILED: 5,
    InvitationDeliveryStatus.CANCELLED: 5,
}


def resolve_tenant_messaging_config(schema_name: Optional[str] = None) -> TenantMessagingConfig:
    """
    Merges environment defaults, tenant DB settings (non-secret provider choice &
    template defaults), and public TenantMessagingEndpoint routing metadata.
    """
    base = build_default_messaging_config()
    target_schema = schema_name or connection.schema_name

    tenant_settings = None
    with schema_context(target_schema):
        tenant_settings = TenantMessagingSettings.objects.order_by('-updated_at').first()

    endpoint = None
    with schema_context(get_public_schema_name()):
        if tenant_settings and tenant_settings.phone_number_id:
            endpoint = TenantMessagingEndpoint.objects.filter(
                tenant__schema_name=target_schema,
                phone_number_id=tenant_settings.phone_number_id,
                is_active=True,
            ).first()
        if endpoint is None:
            endpoint = TenantMessagingEndpoint.objects.filter(
                tenant__schema_name=target_schema,
                is_active=True,
            ).order_by('-updated_at').first()

    provider_type = (
        (tenant_settings.provider if tenant_settings and tenant_settings.provider else None)
        or (endpoint.provider if endpoint and endpoint.provider else None)
        or base.provider_type
    ).strip().lower()

    phone_number_id = (
        (tenant_settings.phone_number_id if tenant_settings and tenant_settings.phone_number_id else None)
        or (endpoint.phone_number_id if endpoint and endpoint.phone_number_id else None)
        or base.phone_number_id
    )
    waba_id = (
        (tenant_settings.waba_id if tenant_settings and tenant_settings.waba_id else None)
        or (endpoint.waba_id if endpoint and endpoint.waba_id else None)
        or base.waba_id
    )
    template_name = (
        (tenant_settings.template_name if tenant_settings and tenant_settings.template_name else None)
        or (endpoint.template_name if endpoint and endpoint.template_name else None)
        or base.template_name
    )
    template_lang = (
        (tenant_settings.template_lang if tenant_settings and tenant_settings.template_lang else None)
        or (endpoint.template_lang if endpoint and endpoint.template_lang else None)
        or base.template_lang
    )

    access_token = base.access_token
    if endpoint and endpoint.access_token_env_key:
        access_token = os.environ.get(endpoint.access_token_env_key, access_token)

    webhook_secret = base.webhook_secret
    if endpoint and endpoint.webhook_secret_env_key:
        webhook_secret = os.environ.get(endpoint.webhook_secret_env_key, webhook_secret)

    return TenantMessagingConfig(
        provider_type=provider_type,
        phone_number_id=phone_number_id,
        waba_id=waba_id,
        access_token=access_token,
        webhook_secret=webhook_secret,
        verify_token=base.verify_token,
        graph_version=base.graph_version,
        template_name=template_name,
        template_lang=template_lang,
        session_window_hours=base.session_window_hours,
        allow_placeholder_fallback=base.allow_placeholder_fallback,
    )


def build_qr_session_caption(event: Event, event_guest: EventGuest, lang: str = 'ar') -> str:
    """
    Formats the personalized confirmation caption accompanying the 1080x1620
    QR card PNG delivered inside the free 24-hour WhatsApp customer care window.
    Includes table assignment (if seated) and venue Google Maps directions.
    """
    directions = build_directions_urls(
        event.effective_latitude,
        event.effective_longitude,
        place_id=getattr(event.venue, 'place_id', None) if event.venue_id else None,
    )
    map_url = directions.get('directions_url_google') or event.effective_maps_url or ''
    table_label = ''
    if getattr(event_guest, 'table_id', None) and getattr(event_guest, 'table', None):
        t = event_guest.table
        table_label = t.name or t.table_number or str(t.id)

    is_en = (lang or 'ar').lower().startswith('en')
    if is_en:
        lines = [
            f'Thank you {event_guest.name}! Your attendance for {event.title} is confirmed.',
            'Please present this QR card at the gate.',
        ]
        if table_label:
            lines.append(f'Table: {table_label}')
        if event.effective_venue_name:
            lines.append(f'Venue: {event.effective_venue_name}')
        if map_url:
            lines.append(f'Directions: {map_url}')
        return '\n'.join(lines)

    lines = [
        f'شكراً لك {event_guest.name}! تم تأكيد حضورك لفعالية {event.title}.',
        'يرجى إبراز بطاقة الدخول (QR) هذه عند البوابة.',
    ]
    if table_label:
        lines.append(f'الطاولة: {table_label}')
    if event.effective_venue_name:
        lines.append(f'المكان: {event.effective_venue_name}')
    if map_url:
        lines.append(f'الموقع على الخريطة: {map_url}')
    return '\n'.join(lines)


def _schedule_outbox_delivery(outbox_id: str, schema_name: str, *, countdown: int = 0) -> None:
    from .tasks import send_whatsapp_invitation_task

    if countdown > 0:
        send_whatsapp_invitation_task.apply_async(
            args=[str(outbox_id), schema_name],
            countdown=countdown,
            queue='whatsapp',
        )
    else:
        send_whatsapp_invitation_task.apply_async(
            args=[str(outbox_id), schema_name],
            queue='whatsapp',
        )


def _current_usage_date_tripoli(now=None):
    tz = ZoneInfo(DEFAULT_SEND_TIMEZONE)
    return (now or timezone.now()).astimezone(tz).date()


def _tomorrow_window_start_utc(event: Optional[Event] = None, now=None):
    from datetime import datetime, time as dt_time

    tz = ZoneInfo(getattr(event, 'send_timezone', None) or DEFAULT_SEND_TIMEZONE)
    start_t = getattr(event, 'send_window_start', None) or dt_time(9, 0)
    local_now = (now or timezone.now()).astimezone(tz)
    next_local = datetime.combine(local_now.date() + timedelta(days=1), start_t, tzinfo=tz)
    return next_local.astimezone(ZoneInfo('UTC'))


def get_daily_usage_stats(now=None) -> Dict[str, Any]:
    tenant_settings = TenantMessagingSettings.objects.order_by('-updated_at').first()
    daily_cap = int(getattr(tenant_settings, 'daily_recipient_cap', 250) or 250)
    tier = getattr(tenant_settings, 'messaging_tier', 'TIER_250') or 'TIER_250'
    quality = getattr(tenant_settings, 'quality_rating', 'GREEN') or 'GREEN'
    reminder_template = (
        (getattr(tenant_settings, 'reminder_template_name', '') or '').strip()
        or getattr(settings, 'WHATSAPP_DEFAULT_REMINDER_TEMPLATE_NAME', 'marasam_event_reminder')
    )
    usage_date = _current_usage_date_tripoli(now)
    used_today = DailyMessagingUsage.objects.filter(usage_date=usage_date).count()
    remaining = max(0, daily_cap - used_today)
    return {
        'usage_date': usage_date,
        'used_today': used_today,
        'daily_cap': daily_cap,
        'remaining_today': remaining,
        'messaging_tier': tier,
        'quality_rating': quality,
        'reminder_template_name': reminder_template,
    }


def check_error_rate_and_alert(schema_name: str) -> bool:
    """
    Evaluates error rate across the latest 50 terminal/sent outbox records.
    If >= WHATSAPP_ERROR_SPIKE_RATE (default 15%, min 10 samples), logs PlatformAuditLog
    and sends a single 'whatsapp_error_spike' notification per 30-min cooldown.
    """
    recent = list(
        InvitationOutbox.objects.filter(
            status__in=[
                InvitationDeliveryStatus.SENT,
                InvitationDeliveryStatus.DELIVERED,
                InvitationDeliveryStatus.READ,
                InvitationDeliveryStatus.FAILED,
            ]
        )
        .order_by('-updated_at')
        .values_list('status', flat=True)[:50]
    )
    sample_size = len(recent)
    if sample_size < 10:
        return False

    failed_count = sum(1 for st in recent if st == InvitationDeliveryStatus.FAILED)
    threshold = float(getattr(settings, 'WHATSAPP_ERROR_SPIKE_RATE', 0.15) or 0.15)
    error_rate = failed_count / sample_size
    if error_rate < threshold:
        return False

    now = timezone.now()
    t_settings, _ = TenantMessagingSettings.objects.get_or_create(defaults={'provider': 'placeholder'})
    if t_settings.last_spike_alert_at and (now - t_settings.last_spike_alert_at) < timedelta(minutes=30):
        return False

    t_settings.last_spike_alert_at = now
    if error_rate >= 0.40:
        t_settings.quality_rating = 'RED'
    elif t_settings.quality_rating == 'GREEN':
        t_settings.quality_rating = 'YELLOW'
    t_settings.save(update_fields=['last_spike_alert_at', 'quality_rating', 'updated_at'])

    pct = round(error_rate * 100, 1)
    try:
        with schema_context(get_public_schema_name()):
            PlatformAuditLog.objects.create(
                action='whatsapp_error_spike',
                target_type='tenant',
                target_id=schema_name,
                details={
                    'schema_name': schema_name,
                    'sample_size': sample_size,
                    'failed_count': failed_count,
                    'error_rate_pct': pct,
                    'quality_rating': t_settings.quality_rating,
                },
            )
    except Exception as exc:
        logger.warning('[WA_SPIKE_AUDIT_SKIP] schema=%s err=%s', schema_name, exc)

    try:
        from notifications.services import notify

        recipients = list(
            User.objects.filter(
                is_active=True,
                role__in=[User.Role.OWNER, User.Role.ORGANIZER, User.Role.ADMIN],
            )
        )
        if recipients:
            notify(
                'whatsapp_error_spike',
                recipients=recipients,
                params={
                    'schema_name': schema_name,
                    'error_rate_pct': pct,
                    'failed_count': failed_count,
                    'sample_size': sample_size,
                },
            )
    except Exception as exc:
        logger.warning('[WA_SPIKE_NOTIFY_SKIP] schema=%s err=%s', schema_name, exc)
    return True


def enqueue_event_invitations(
    *,
    event: Event,
    user,
    guest_ids: Optional[List[int]] = None,
    filter_mode: str = 'unsent',
    message_lang: Optional[str] = None,
    campaign: Optional[InvitationCampaign] = None,
    message_kind: str = InvitationMessageKind.RSVP_TEMPLATE,
    reminder_after_days: int = 3,
    defer_over_cap: bool = True,
) -> Dict[str, Any]:
    """
    Queues personalized WhatsApp invitation or reminder templates into the Transactional Outbox
    for a personal_invites event and dispatches Celery jobs on transaction commit.
    Enforces `do_not_message=False`, daily unique-recipient caps, and event quiet-hours windows.
    """
    if event.access_mode == AccessMode.EVENT_PASS:
        raise ValueError('Event Pass mode shares one card with the host and does not send personal invitations.')

    schema_name = connection.schema_name
    config = resolve_tenant_messaging_config(schema_name)
    provider = get_messaging_provider(config)

    inv_cfg = dict(getattr(event, 'invitation_config', None) or {})
    lang = (message_lang or inv_cfg.get('message_lang') or config.template_lang or 'ar').strip()

    if guest_ids:
        if len(guest_ids) > MAX_BATCH_INVITE_SIZE:
            raise ValueError(f'Batch size cannot exceed {MAX_BATCH_INVITE_SIZE} guests.')
        qs = EventGuest.objects.filter(event=event, id__in=guest_ids).select_related('event', 'event__venue', 'table')
    elif message_kind == InvitationMessageKind.REMINDER_NO_REPLY:
        qs = select_no_reply_reminder_candidates(event, after_days=reminder_after_days)
    elif message_kind == InvitationMessageKind.REMINDER_DAY_BEFORE:
        qs = select_day_before_reminder_candidates(event)
    else:
        qs = EventGuest.objects.filter(event=event).select_related('event', 'event__venue', 'table')
        if filter_mode == 'failed':
            qs = qs.filter(whatsapp_status=WhatsAppStatus.FAILED)
        elif filter_mode == 'no_reply':
            qs = qs.filter(rsvp_status=RSVPStatus.PENDING)
        elif filter_mode == 'unsent':
            qs = qs.filter(whatsapp_status=WhatsAppStatus.NOT_SENT)
        elif filter_mode == 'all':
            qs = qs.exclude(whatsapp_status=WhatsAppStatus.QUEUED)
        else:
            qs = qs.filter(whatsapp_status__in=[WhatsAppStatus.NOT_SENT, WhatsAppStatus.FAILED])

    raw_candidates = list(qs[:MAX_BATCH_INVITE_SIZE])
    now = timezone.now()
    queued_outbox_items: List[InvitationOutbox] = []
    updated_guests: List[EventGuest] = []
    skipped: List[Dict[str, Any]] = []
    eligible: List[EventGuest] = []

    for guest in raw_candidates:
        if guest.do_not_message:
            skipped.append({'id': guest.id, 'name': guest.name, 'reason': 'opted_out'})
            continue
        phone = (guest.snapshot_phone or '').strip()
        if not phone:
            skipped.append({'id': guest.id, 'name': guest.name, 'reason': 'missing_phone'})
            continue
        eligible.append(guest)

    usage_stats = get_daily_usage_stats(now=now)
    usage_date = usage_stats['usage_date']
    daily_cap = usage_stats['daily_cap']
    remaining_today = usage_stats['remaining_today']
    reminder_tpl_name = usage_stats['reminder_template_name']

    eligible_phones = {(g.snapshot_phone or '').strip() for g in eligible}
    already_counted = set(
        DailyMessagingUsage.objects.filter(
            usage_date=usage_date,
            recipient_phone__in=eligible_phones,
        ).values_list('recipient_phone', flat=True)
    ) if eligible_phones else set()

    allowed_guests: List[EventGuest] = []
    deferred_guests: List[EventGuest] = []
    allocated_new_phones = set()

    for guest in eligible:
        phone = (guest.snapshot_phone or '').strip()
        if phone in already_counted or phone in allocated_new_phones:
            allowed_guests.append(guest)
        elif len(allocated_new_phones) < remaining_today:
            allocated_new_phones.add(phone)
            allowed_guests.append(guest)
        else:
            deferred_guests.append(guest)

    if deferred_guests and not defer_over_cap:
        raise DailyCapExceededError(
            f'Daily WhatsApp unique recipient cap ({daily_cap}) reached ({usage_stats["used_today"]} used today).',
            used_today=usage_stats['used_today'],
            daily_cap=daily_cap,
        )

    enforce_quiet = bool(getattr(settings, 'WHATSAPP_ENFORCE_QUIET_HOURS', True))
    quiet_delay_secs, quiet_next_utc = (
        compute_send_delay_seconds(event, now=now) if enforce_quiet else (0, None)
    )
    is_reminder = message_kind in (
        InvitationMessageKind.REMINDER_NO_REPLY,
        InvitationMessageKind.REMINDER_DAY_BEFORE,
    )
    target_template = reminder_tpl_name if is_reminder else config.template_name
    deferred_campaign: Optional[InvitationCampaign] = None
    next_morning_utc = _tomorrow_window_start_utc(event, now=now)

    with transaction.atomic():
        for guest in allowed_guests:
            phone = (guest.snapshot_phone or '').strip()
            render_cfg = {**inv_cfg, 'message_lang': lang}
            if is_reminder:
                body_params, rendered_text, rem_meta = build_reminder_message_params(
                    event, guest, kind=message_kind, lang=lang
                )
                rendered_warnings = []
                payload_snap = {
                    'body_preview': rendered_text,
                    'body_parameters': body_params,
                    'warnings': rendered_warnings,
                    'guest_name': guest.name,
                    'rsvp_token': str(guest.rsvp_token),
                    'event_title': event.title,
                    'venue_name': event.effective_venue_name or '',
                    **rem_meta,
                }
            else:
                rendered_text, rendered_warnings = render_message_with_warnings(
                    event,
                    guest=guest,
                    config=render_cfg,
                    sample_guest_name=guest.name,
                )
                payload_snap = {
                    'body_preview': rendered_text,
                    'warnings': rendered_warnings,
                    'guest_name': guest.name,
                    'rsvp_token': str(guest.rsvp_token),
                    'event_title': event.title,
                    'venue_name': event.effective_venue_name or '',
                }

            item = InvitationOutbox.objects.create(
                campaign=campaign,
                event=event,
                event_guest=guest,
                message_kind=message_kind,
                provider_name=provider.provider_name,
                recipient_phone=phone,
                template_name=target_template,
                language_code=lang,
                payload_snapshot=payload_snap,
                status=InvitationDeliveryStatus.QUEUED,
                next_retry_at=quiet_next_utc or now,
                idempotency_key=f'invite:{schema_name}:{event.id}:{guest.id}:{uuid.uuid4().hex[:10]}',
                created_by=user if getattr(user, 'is_authenticated', False) else None,
            )
            queued_outbox_items.append(item)

            DailyMessagingUsage.objects.get_or_create(
                usage_date=usage_date,
                recipient_phone=phone,
                defaults={'first_outbox': item},
            )

            guest.whatsapp_status = WhatsAppStatus.QUEUED
            guest.whatsapp_error = ''
            guest.version = (guest.version or 1) + 1
            updated_guests.append(guest)

        if updated_guests:
            EventGuest.objects.bulk_update(updated_guests, ['whatsapp_status', 'whatsapp_error', 'version'])

        if deferred_guests:
            deferred_campaign = InvitationCampaign.objects.create(
                event=event,
                name=f'{(campaign.name if campaign else event.title)[:120]} (Deferred)',
                campaign_kind=(campaign.campaign_kind if campaign else 'initial'),
                target_filter=filter_mode,
                target_guest_ids=[g.id for g in deferred_guests],
                reminder_after_days=(campaign.reminder_after_days if campaign else reminder_after_days),
                message_lang=lang,
                status=CampaignStatus.SCHEDULED,
                scheduled_at=next_morning_utc,
                deferred_until=next_morning_utc,
                consent_accepted=True,
                pacing_seconds=float(getattr(settings, 'WHATSAPP_PACING_SECONDS', 1.5)),
                total_targets=len(deferred_guests),
                created_by=user if getattr(user, 'is_authenticated', False) else None,
            )

        if campaign and quiet_next_utc and not campaign.deferred_until:
            campaign.deferred_until = quiet_next_utc
            campaign.save(update_fields=['deferred_until', 'updated_at'])

        envelope = create_mutation_envelope_for_instances(
            data={
                'queued_count': len(queued_outbox_items),
                'deferred_count': len(deferred_guests),
                'deferred_until': (
                    (next_morning_utc.isoformat() if deferred_guests else None)
                    or (quiet_next_utc.isoformat() if quiet_next_utc else None)
                ),
                'deferred_campaign_id': str(deferred_campaign.id) if deferred_campaign else None,
                'quiet_hours_delayed': quiet_delay_secs > 0,
                'quiet_hours_delay_seconds': quiet_delay_secs,
                'skipped_count': len(skipped),
                'skipped': skipped,
                'provider': provider.provider_name,
                'is_placeholder': provider.is_placeholder,
                'outbox_ids': [str(o.id) for o in queued_outbox_items],
            },
            upserted_instances=[event] + updated_guests if updated_guests else [],
            user=user,
            parent_event_id=event.id,
        )

        if queued_outbox_items:
            scheduled_ids = [str(o.id) for o in queued_outbox_items]
            transaction.on_commit(
                lambda: [
                    _schedule_outbox_delivery(oid, schema_name, countdown=quiet_delay_secs)
                    for oid in scheduled_ids
                ]
            )

    return envelope


def enqueue_single_guest_resend(*, event: Event, event_guest: EventGuest, user) -> Dict[str, Any]:
    """
    Resends either the 24h session QR card (if guest already confirmed inside
    an active 24h session window) or the RSVP template invitation.
    Refuses opted-out (`do_not_message=True`) guests.
    """
    if event.access_mode == AccessMode.EVENT_PASS:
        raise ValueError('Event Pass mode does not support per-guest WhatsApp resends.')
    if event_guest.do_not_message:
        raise ValueError('Guest opted out of WhatsApp messages (do_not_message).')

    phone = (event_guest.snapshot_phone or '').strip()
    if not phone:
        raise ValueError('Guest has no phone number.')

    schema_name = connection.schema_name
    config = resolve_tenant_messaging_config(schema_name)
    provider = get_messaging_provider(config)
    now = timezone.now()

    usage_stats = get_daily_usage_stats(now=now)
    usage_date = usage_stats['usage_date']
    already_counted = DailyMessagingUsage.objects.filter(
        usage_date=usage_date,
        recipient_phone=phone,
    ).exists()
    if not already_counted and usage_stats['remaining_today'] <= 0:
        raise DailyCapExceededError(
            f'Daily WhatsApp unique recipient cap ({usage_stats["daily_cap"]}) reached.',
            used_today=usage_stats['used_today'],
            daily_cap=usage_stats['daily_cap'],
        )

    enforce_quiet = bool(getattr(settings, 'WHATSAPP_ENFORCE_QUIET_HOURS', True))
    quiet_delay_secs, quiet_next_utc = (
        compute_send_delay_seconds(event, now=now) if enforce_quiet else (0, None)
    )

    active_session = InvitationOutbox.objects.filter(
        event_guest=event_guest,
        session_window_expires_at__gt=now,
    ).exists()

    msg_kind = (
        InvitationMessageKind.QR_SESSION_CARD
        if (event_guest.rsvp_status == RSVPStatus.CONFIRMED and active_session)
        else InvitationMessageKind.RSVP_TEMPLATE
    )
    inv_cfg = dict(getattr(event, 'invitation_config', None) or {})
    lang = (inv_cfg.get('message_lang') or config.template_lang or 'ar').strip()

    with transaction.atomic():
        rendered_text, _ = render_message_with_warnings(
            event,
            guest=event_guest,
            config=inv_cfg,
            sample_guest_name=event_guest.name,
        )
        outbox = InvitationOutbox.objects.create(
            event=event,
            event_guest=event_guest,
            message_kind=msg_kind,
            provider_name=provider.provider_name,
            recipient_phone=phone,
            template_name=config.template_name if msg_kind == InvitationMessageKind.RSVP_TEMPLATE else '',
            language_code=lang,
            payload_snapshot={
                'body_preview': rendered_text,
                'guest_name': event_guest.name,
                'rsvp_token': str(event_guest.rsvp_token),
                'resend': True,
            },
            status=InvitationDeliveryStatus.QUEUED,
            next_retry_at=quiet_next_utc or now,
            idempotency_key=f'resend:{schema_name}:{event.id}:{event_guest.id}:{uuid.uuid4().hex[:10]}',
            created_by=user if getattr(user, 'is_authenticated', False) else None,
        )
        DailyMessagingUsage.objects.get_or_create(
            usage_date=usage_date,
            recipient_phone=phone,
            defaults={'first_outbox': outbox},
        )
        event_guest.whatsapp_status = WhatsAppStatus.QUEUED
        event_guest.whatsapp_error = ''
        event_guest.version = (event_guest.version or 1) + 1
        event_guest.save(update_fields=['whatsapp_status', 'whatsapp_error', 'version', 'updated_at'])

        envelope = create_mutation_envelope_for_instances(
            data={
                'queued_count': 1,
                'message_kind': msg_kind,
                'quiet_hours_delayed': quiet_delay_secs > 0,
                'quiet_hours_delay_seconds': quiet_delay_secs,
                'deferred_until': quiet_next_utc.isoformat() if quiet_next_utc else None,
                'provider': provider.provider_name,
                'is_placeholder': provider.is_placeholder,
                'outbox_ids': [str(outbox.id)],
            },
            upserted_instances=[event_guest],
            user=user,
            parent_event_id=event.id,
        )
        outbox_id = str(outbox.id)
        transaction.on_commit(
            lambda: _schedule_outbox_delivery(outbox_id, schema_name, countdown=quiet_delay_secs)
        )

    return envelope


def _sync_guest_status_after_send(
    *,
    outbox: InvitationOutbox,
    whatsapp_status: str,
    error_message: str = '',
    sent_at=None,
    failed_at=None,
) -> None:
    guest = EventGuest.objects.select_for_update().filter(id=outbox.event_guest_id).first()
    if not guest:
        return
    guest.whatsapp_status = whatsapp_status
    guest.whatsapp_error = error_message[:500] if error_message else ''
    update_fields = ['whatsapp_status', 'whatsapp_error', 'version', 'updated_at']
    if sent_at is not None:
        guest.whatsapp_sent_at = sent_at
        update_fields.append('whatsapp_sent_at')
        if outbox.message_kind == InvitationMessageKind.RSVP_TEMPLATE and guest.rsvp_sent_at is None:
            guest.rsvp_sent_at = sent_at
            update_fields.append('rsvp_sent_at')
    if failed_at is not None:
        guest.whatsapp_failed_at = failed_at
        update_fields.append('whatsapp_failed_at')
    guest.version = (guest.version or 1) + 1
    guest.save(update_fields=update_fields)
    record_change(
        entity='event_guests',
        object_id=guest.id,
        op=ChangeLog.Operation.UPSERT,
        version=guest.version,
        parent_event_id=guest.event_id,
    )


def _sync_campaign_progress(campaign_id) -> None:
    if not campaign_id:
        return
    campaign = InvitationCampaign.objects.select_for_update(of=('self',)).select_related('event', 'created_by').filter(id=campaign_id).first()
    if not campaign:
        return

    aggs = campaign.outbox_items.aggregate(
        queued=Count('id', filter=Q(status__in=[InvitationDeliveryStatus.QUEUED, InvitationDeliveryStatus.SENDING, InvitationDeliveryStatus.RETRYING])),
        sent=Count('id', filter=Q(status__in=[InvitationDeliveryStatus.SENT, InvitationDeliveryStatus.DELIVERED, InvitationDeliveryStatus.READ])),
        delivered=Count('id', filter=Q(status__in=[InvitationDeliveryStatus.DELIVERED, InvitationDeliveryStatus.READ])),
        read=Count('id', filter=Q(status=InvitationDeliveryStatus.READ)),
        failed=Count('id', filter=Q(status=InvitationDeliveryStatus.FAILED)),
    )
    campaign.queued_count = aggs['queued'] or 0
    campaign.sent_count = aggs['sent'] or 0
    campaign.delivered_count = aggs['delivered'] or 0
    campaign.read_count = aggs['read'] or 0
    campaign.failed_count = aggs['failed'] or 0
    update_fields = ['queued_count', 'sent_count', 'delivered_count', 'read_count', 'failed_count', 'updated_at']

    should_notify = None
    if campaign.status == CampaignStatus.SENDING and campaign.queued_count == 0 and (campaign.sent_count + campaign.failed_count) > 0:
        now = timezone.now()
        campaign.status = (
            CampaignStatus.FAILED
            if (campaign.sent_count == 0 and campaign.failed_count > 0)
            else CampaignStatus.COMPLETED
        )
        campaign.completed_at = now
        update_fields.extend(['status', 'completed_at'])
        if campaign.completion_notified_at is None and campaign.created_by_id:
            campaign.completion_notified_at = now
            update_fields.append('completion_notified_at')
            should_notify = (
                'invitation_campaign_failed' if campaign.failed_count > 0 else 'invitation_campaign_completed',
                campaign.created_by,
                {
                    'campaign_id': str(campaign.id),
                    'event_id': campaign.event_id,
                    'event_title': campaign.event.title,
                    'sent_count': campaign.sent_count,
                    'failed_count': campaign.failed_count,
                    'total_targets': campaign.total_targets,
                },
                campaign.event,
            )

    campaign.save(update_fields=update_fields)
    if should_notify:
        notif_type, recipient, params, ev = should_notify
        try:
            from notifications.services import notify
            notify(notif_type, recipients=recipient, params=params, event=ev)
        except Exception as exc:
            logger.warning('[CAMPAIGN_NOTIFY_SKIP] %s', exc)


def _index_provider_message_id(
    *,
    provider_message_id: str,
    schema_name: str,
    outbox: InvitationOutbox,
    provider_name: str,
) -> None:
    if not provider_message_id:
        return
    with schema_context(get_public_schema_name()):
        MessagingDeliveryIndex.objects.update_or_create(
            provider_message_id=provider_message_id,
            defaults={
                'schema_name': schema_name,
                'outbox_id': outbox.id,
                'event_guest_id': outbox.event_guest_id,
                'provider': provider_name,
            },
        )


def process_outbox_item(outbox_id: str, schema_name: str) -> str:
    """
    Executes a single InvitationOutbox record inside the tenant schema.
    Returns terminal/next status string ('sent' | 'retrying' | 'failed' | 'skipped').
    """
    max_retries = int(getattr(settings, 'WHATSAPP_MAX_RETRIES', 5))
    retry_schedule = getattr(settings, 'WHATSAPP_RETRY_SCHEDULE_SECONDS', [10, 30, 120, 300, 900])

    with schema_context(schema_name):
        with transaction.atomic():
            outbox = (
                InvitationOutbox.objects.select_for_update(of=('self',))
                .select_related('campaign', 'event', 'event__venue', 'event_guest', 'event_guest__table')
                .filter(id=outbox_id)
                .first()
            )
            if not outbox:
                logger.warning('[WA_OUTBOX_MISSING] id=%s schema=%s', outbox_id, schema_name)
                return 'skipped'

            if outbox.campaign and outbox.campaign.status == CampaignStatus.PAUSED:
                return 'paused'
            if outbox.campaign and outbox.campaign.status == CampaignStatus.CANCELLED:
                outbox.status = InvitationDeliveryStatus.CANCELLED
                outbox.save(update_fields=['status', 'updated_at'])
                return 'cancelled'
            if outbox.event and outbox.event.status == EventStatus.CANCELLED:
                outbox.status = InvitationDeliveryStatus.CANCELLED
                outbox.error_code = 'event_cancelled'
                outbox.save(update_fields=['status', 'error_code', 'updated_at'])
                _sync_campaign_progress(outbox.campaign_id)
                return 'cancelled'
            if outbox.event_guest and outbox.event_guest.do_not_message:
                outbox.status = InvitationDeliveryStatus.CANCELLED
                outbox.error_code = 'opted_out'
                outbox.save(update_fields=['status', 'error_code', 'updated_at'])
                _sync_campaign_progress(outbox.campaign_id)
                return 'opted_out'

            if outbox.status in (
                InvitationDeliveryStatus.SENT,
                InvitationDeliveryStatus.DELIVERED,
                InvitationDeliveryStatus.READ,
                InvitationDeliveryStatus.FAILED,
                InvitationDeliveryStatus.CANCELLED,
            ):
                return 'skipped'

            if bool(getattr(settings, 'WHATSAPP_ENFORCE_QUIET_HOURS', True)) and outbox.event:
                q_delay, q_next = compute_send_delay_seconds(outbox.event)
                if q_delay > 0 and q_next is not None:
                    outbox.status = InvitationDeliveryStatus.QUEUED
                    outbox.next_retry_at = q_next
                    outbox.save(update_fields=['status', 'next_retry_at', 'updated_at'])
                    transaction.on_commit(
                        lambda: _schedule_outbox_delivery(str(outbox_id), schema_name, countdown=q_delay)
                    )
                    return 'deferred_quiet_hours'

            outbox.attempts += 1
            outbox.status = InvitationDeliveryStatus.SENDING
            outbox.save(update_fields=['attempts', 'status', 'updated_at'])

        config = resolve_tenant_messaging_config(schema_name)
        provider = get_messaging_provider(config)

        try:
            event = outbox.event
            guest = outbox.event_guest
            lang = outbox.language_code or config.template_lang or 'ar'

            if outbox.message_kind == InvitationMessageKind.QR_SESSION_CARD:
                png_bytes, _, _ = get_or_render_card_asset(
                    event=event,
                    qr_payload=str(guest.qr_token),
                    event_guest=guest,
                    guest_name=guest.name,
                )
                upload_res = provider.upload_media(
                    png_bytes,
                    'image/png',
                    f'marasam_qr_{event.id}_{guest.id}.png',
                    config=config,
                )
                if not upload_res.success:
                    result_ok = False
                    transient = upload_res.transient_failure
                    err_code = upload_res.error_code
                    err_msg = upload_res.error_message
                    provider_msg_id = ''
                else:
                    caption = build_qr_session_caption(event, guest, lang)
                    send_res = provider.send_session_media_message(
                        SessionMediaRequest(
                            recipient_phone=outbox.recipient_phone,
                            media_id=upload_res.media_id,
                            caption=caption,
                            filename=f'marasam_qr_{guest.id}.png',
                            idempotency_key=outbox.idempotency_key,
                            correlation_id=str(outbox.id),
                        ),
                        config=config,
                    )
                    result_ok = send_res.success
                    transient = send_res.transient_failure
                    err_code = send_res.error_code
                    err_msg = send_res.error_message
                    provider_msg_id = send_res.provider_message_id
            else:
                inv_cfg = dict(getattr(event, 'invitation_config', None) or {})
                _, _, fields, _ = resolve_render_params(event, override_config=inv_cfg)
                snap = dict(outbox.payload_snapshot or {})
                is_reminder = outbox.message_kind in (
                    InvitationMessageKind.REMINDER_NO_REPLY,
                    InvitationMessageKind.REMINDER_DAY_BEFORE,
                )
                if is_reminder:
                    default_params, default_preview, _ = build_reminder_message_params(
                        event, guest, kind=outbox.message_kind, lang=lang
                    )
                    body_preview = snap.get('body_preview') or default_preview
                    body_params = snap.get('body_parameters') or default_params
                else:
                    body_preview = snap.get('body_preview') or render_message_with_warnings(
                        event,
                        guest=guest,
                        config=inv_cfg,
                        sample_guest_name=guest.name,
                    )[0]
                    body_params = [
                        guest.name,
                        event.title,
                        event.effective_venue_name or '',
                    ]
                send_res = provider.send_template_message(
                    TemplateMessageRequest(
                        recipient_phone=outbox.recipient_phone,
                        template_name=outbox.template_name or config.template_name,
                        language_code=lang,
                        body_parameters=body_params,
                        accept_button_payload='' if outbox.message_kind == InvitationMessageKind.REMINDER_DAY_BEFORE else f'RSVP_ACCEPT:{guest.rsvp_token}',
                        decline_button_payload='' if outbox.message_kind == InvitationMessageKind.REMINDER_DAY_BEFORE else f'RSVP_DECLINE:{guest.rsvp_token}',
                        body_text_preview=body_preview,
                        idempotency_key=outbox.idempotency_key,
                        correlation_id=str(outbox.id),
                    ),
                    config=config,
                )
                result_ok = send_res.success
                transient = send_res.transient_failure
                err_code = send_res.error_code
                err_msg = send_res.error_message
                provider_msg_id = send_res.provider_message_id
        except MessagingConfigurationError as exc:
            result_ok = False
            transient = False
            err_code = exc.code
            err_msg = str(exc)
            provider_msg_id = ''
        except Exception as exc:
            logger.exception('[WA_OUTBOX_UNEXPECTED] id=%s to=%s', outbox_id, mask_phone(outbox.recipient_phone))
            result_ok = False
            transient = True
            err_code = 'unexpected_error'
            err_msg = str(exc)
            provider_msg_id = ''

        now = timezone.now()
        if result_ok:
            with transaction.atomic():
                locked = InvitationOutbox.objects.select_for_update().get(id=outbox_id)
                locked.provider_name = provider.provider_name
                locked.provider_message_id = provider_msg_id
                locked.status = InvitationDeliveryStatus.SENT
                locked.sent_at = now
                locked.error_code = ''
                locked.error_message = ''
                locked.version = (locked.version or 1) + 1
                locked.save(
                    update_fields=[
                        'provider_name',
                        'provider_message_id',
                        'status',
                        'sent_at',
                        'error_code',
                        'error_message',
                        'version',
                        'updated_at',
                    ]
                )
                _sync_guest_status_after_send(
                    outbox=locked,
                    whatsapp_status=WhatsAppStatus.SENT,
                    sent_at=now,
                )
                _sync_campaign_progress(locked.campaign_id)
            _index_provider_message_id(
                provider_message_id=provider_msg_id,
                schema_name=schema_name,
                outbox=locked,
                provider_name=provider.provider_name,
            )
            return InvitationDeliveryStatus.SENT

        if transient and outbox.attempts < max_retries:
            idx = min(outbox.attempts - 1, len(retry_schedule) - 1)
            delay_secs = retry_schedule[idx] + random.randint(0, 5)
            retry_at = now + timedelta(seconds=delay_secs)
            with transaction.atomic():
                locked = InvitationOutbox.objects.select_for_update().get(id=outbox_id)
                locked.status = InvitationDeliveryStatus.RETRYING
                locked.next_retry_at = retry_at
                locked.error_code = err_code[:100]
                locked.error_message = err_msg[:1000]
                locked.version = (locked.version or 1) + 1
                locked.save(
                    update_fields=[
                        'status',
                        'next_retry_at',
                        'error_code',
                        'error_message',
                        'version',
                        'updated_at',
                    ]
                )
                transaction.on_commit(
                    lambda: _schedule_outbox_delivery(str(outbox_id), schema_name, countdown=delay_secs)
                )
            return InvitationDeliveryStatus.RETRYING

        with transaction.atomic():
            locked = InvitationOutbox.objects.select_for_update().get(id=outbox_id)
            locked.status = InvitationDeliveryStatus.FAILED
            locked.error_code = err_code[:100]
            locked.error_message = err_msg[:1000]
            locked.version = (locked.version or 1) + 1
            locked.save(update_fields=['status', 'error_code', 'error_message', 'version', 'updated_at'])
            _sync_guest_status_after_send(
                outbox=locked,
                whatsapp_status=WhatsAppStatus.FAILED,
                error_message=err_msg,
                failed_at=now,
            )
            _sync_campaign_progress(locked.campaign_id)
        check_error_rate_and_alert(schema_name)
        return InvitationDeliveryStatus.FAILED


def _find_guest_for_rsvp_event(ev: IncomingWebhookEvent) -> Optional[EventGuest]:
    if ev.rsvp_token:
        guest = EventGuest.objects.select_related('event', 'event__venue', 'table').filter(
            rsvp_token=ev.rsvp_token
        ).first()
        if guest:
            return guest

    if ev.context_message_id:
        outbox = InvitationOutbox.objects.select_related(
            'event_guest', 'event_guest__event', 'event_guest__event__venue', 'event_guest__table'
        ).filter(provider_message_id=ev.context_message_id).first()
        if outbox and outbox.event_guest:
            return outbox.event_guest

    if ev.sender_phone:
        digits = ''.join(ch for ch in ev.sender_phone if ch.isdigit())
        if digits:
            guest = EventGuest.objects.select_related('event', 'event__venue', 'table').filter(
                snapshot_phone__endswith=digits[-8:]
            ).order_by('-updated_at').first()
            if guest:
                return guest
    return None


def _apply_status_event(ev: IncomingWebhookEvent) -> int:
    if not ev.provider_message_id:
        return 0
    outbox = InvitationOutbox.objects.select_for_update().filter(
        provider_message_id=ev.provider_message_id
    ).first()
    if not outbox:
        return 0

    status_map = {
        'sent': InvitationDeliveryStatus.SENT,
        'delivered': InvitationDeliveryStatus.DELIVERED,
        'read': InvitationDeliveryStatus.READ,
        'failed': InvitationDeliveryStatus.FAILED,
    }
    target = status_map.get(ev.delivery_status)
    if not target:
        return 0

    now = ev.timestamp or timezone.now()
    current_rank = _STATUS_ORDER.get(outbox.status, 0)
    next_rank = _STATUS_ORDER.get(target, 0)
    if target != InvitationDeliveryStatus.FAILED and next_rank <= current_rank:
        return 0

    outbox.status = target
    update_fields = ['status', 'version', 'updated_at']
    if target == InvitationDeliveryStatus.DELIVERED:
        outbox.delivered_at = outbox.delivered_at or now
        update_fields.append('delivered_at')
    elif target == InvitationDeliveryStatus.READ:
        outbox.delivered_at = outbox.delivered_at or now
        outbox.read_at = outbox.read_at or now
        update_fields.extend(['delivered_at', 'read_at'])
    elif target == InvitationDeliveryStatus.FAILED:
        outbox.error_code = (ev.error_code or 'provider_failed')[:100]
        outbox.error_message = (ev.error_message or 'Delivery failed')[:1000]
        update_fields.extend(['error_code', 'error_message'])
    outbox.version = (outbox.version or 1) + 1
    outbox.save(update_fields=update_fields)

    guest = EventGuest.objects.select_for_update().filter(id=outbox.event_guest_id).first()
    if guest:
        guest_wa_map = {
            InvitationDeliveryStatus.SENT: WhatsAppStatus.SENT,
            InvitationDeliveryStatus.DELIVERED: WhatsAppStatus.DELIVERED,
            InvitationDeliveryStatus.READ: WhatsAppStatus.READ,
            InvitationDeliveryStatus.FAILED: WhatsAppStatus.FAILED,
        }
        new_wa = guest_wa_map.get(target)
        if new_wa and guest.whatsapp_status != new_wa:
            guest.whatsapp_status = new_wa
            guest.whatsapp_error = outbox.error_message if target == InvitationDeliveryStatus.FAILED else ''
            guest_fields = ['whatsapp_status', 'whatsapp_error', 'version', 'updated_at']
            if target == InvitationDeliveryStatus.DELIVERED:
                guest.whatsapp_delivered_at = guest.whatsapp_delivered_at or now
                guest_fields.append('whatsapp_delivered_at')
            elif target == InvitationDeliveryStatus.READ:
                guest.whatsapp_delivered_at = guest.whatsapp_delivered_at or now
                guest.whatsapp_read_at = guest.whatsapp_read_at or now
                guest_fields.extend(['whatsapp_delivered_at', 'whatsapp_read_at'])
            elif target == InvitationDeliveryStatus.FAILED:
                guest.whatsapp_failed_at = guest.whatsapp_failed_at or now
                guest_fields.append('whatsapp_failed_at')
            guest.version = (guest.version or 1) + 1
            guest.save(update_fields=guest_fields)
            record_change(
                entity='event_guests',
                object_id=guest.id,
                op=ChangeLog.Operation.UPSERT,
                version=guest.version,
                parent_event_id=guest.event_id,
            )
    _sync_campaign_progress(outbox.campaign_id)
    if target == InvitationDeliveryStatus.FAILED:
        check_error_rate_and_alert(connection.schema_name)
    return 1


def _apply_opt_out_event(ev: IncomingWebhookEvent) -> int:
    """Marks matching EventGuest, linked Directory Guest, and active EventGuests as do_not_message=True."""
    guest = _find_guest_for_rsvp_event(ev)
    now = ev.timestamp or timezone.now()
    updated_count = 0
    touched_guest_ids = set()

    if guest:
        guest = EventGuest.objects.select_for_update(of=('self',)).get(id=guest.id)
        if not guest.do_not_message:
            guest.do_not_message = True
            guest.opted_out_at = guest.opted_out_at or now
            guest.version = (guest.version or 1) + 1
            guest.save(update_fields=['do_not_message', 'opted_out_at', 'version', 'updated_at'])
            record_change(
                entity='event_guests',
                object_id=guest.id,
                op=ChangeLog.Operation.UPSERT,
                version=guest.version,
                parent_event_id=guest.event_id,
            )
            updated_count += 1
        touched_guest_ids.add(guest.id)

        dir_q = Q()
        if guest.guest_id:
            dir_q = Q(id=guest.guest_id)
        if guest.snapshot_phone:
            dir_q = dir_q | Q(phone=guest.snapshot_phone)
        if dir_q:
            for dir_g in DirectoryGuest.objects.select_for_update().filter(dir_q):
                if not dir_g.do_not_message:
                    dir_g.do_not_message = True
                    dir_g.opted_out_at = dir_g.opted_out_at or now
                    dir_g.version = (getattr(dir_g, 'version', 0) or 1) + 1
                    dir_g.save(update_fields=['do_not_message', 'opted_out_at', 'version', 'updated_at'])
                    record_change(
                        entity='guests',
                        object_id=dir_g.id,
                        op=ChangeLog.Operation.UPSERT,
                        version=dir_g.version,
                    )
                for extra_eg in EventGuest.objects.select_for_update().filter(
                    Q(guest=dir_g) | (Q(snapshot_phone=dir_g.phone) if dir_g.phone else Q(pk__isnull=True)),
                    do_not_message=False,
                    event__status__in=[EventStatus.DRAFT, EventStatus.UPCOMING, EventStatus.LIVE],
                ):
                    extra_eg.do_not_message = True
                    extra_eg.opted_out_at = extra_eg.opted_out_at or now
                    extra_eg.version = (extra_eg.version or 1) + 1
                    extra_eg.save(update_fields=['do_not_message', 'opted_out_at', 'version', 'updated_at'])
                    record_change(
                        entity='event_guests',
                        object_id=extra_eg.id,
                        op=ChangeLog.Operation.UPSERT,
                        version=extra_eg.version,
                        parent_event_id=extra_eg.event_id,
                    )
                    touched_guest_ids.add(extra_eg.id)
                    updated_count += 1
    elif ev.sender_phone:
        digits = ''.join(ch for ch in ev.sender_phone if ch.isdigit())
        if digits:
            for dir_g in DirectoryGuest.objects.select_for_update().filter(phone__endswith=digits[-8:], do_not_message=False):
                dir_g.do_not_message = True
                dir_g.opted_out_at = dir_g.opted_out_at or now
                dir_g.version = (getattr(dir_g, 'version', 0) or 1) + 1
                dir_g.save(update_fields=['do_not_message', 'opted_out_at', 'version', 'updated_at'])
                record_change(entity='guests', object_id=dir_g.id, op=ChangeLog.Operation.UPSERT, version=dir_g.version)
            for extra_eg in EventGuest.objects.select_for_update().filter(snapshot_phone__endswith=digits[-8:], do_not_message=False):
                extra_eg.do_not_message = True
                extra_eg.opted_out_at = extra_eg.opted_out_at or now
                extra_eg.version = (extra_eg.version or 1) + 1
                extra_eg.save(update_fields=['do_not_message', 'opted_out_at', 'version', 'updated_at'])
                record_change(
                    entity='event_guests',
                    object_id=extra_eg.id,
                    op=ChangeLog.Operation.UPSERT,
                    version=extra_eg.version,
                    parent_event_id=extra_eg.event_id,
                )
                touched_guest_ids.add(extra_eg.id)
                updated_count += 1

    if touched_guest_ids:
        pending = list(
            InvitationOutbox.objects.select_for_update().filter(
                event_guest_id__in=touched_guest_ids,
                status__in=[InvitationDeliveryStatus.QUEUED, InvitationDeliveryStatus.RETRYING],
            )
        )
        if pending:
            camp_ids = {p.campaign_id for p in pending if p.campaign_id}
            InvitationOutbox.objects.filter(id__in=[p.id for p in pending]).update(
                status=InvitationDeliveryStatus.CANCELLED,
                error_code='opted_out',
                updated_at=now,
            )
            for cid in camp_ids:
                _sync_campaign_progress(cid)

    return max(updated_count, 1 if touched_guest_ids else 0)


def _apply_account_update_event(ev: IncomingWebhookEvent) -> int:
    t_settings, _ = TenantMessagingSettings.objects.get_or_create(defaults={'provider': 'placeholder'})
    changed = False
    update_fields = ['updated_at']
    if ev.quality_rating and ev.quality_rating.upper() in ('GREEN', 'YELLOW', 'RED'):
        t_settings.quality_rating = ev.quality_rating.upper()
        update_fields.append('quality_rating')
        changed = True
    if ev.messaging_tier:
        t_settings.messaging_tier = ev.messaging_tier[:32]
        update_fields.append('messaging_tier')
        changed = True
    if changed:
        t_settings.save(update_fields=update_fields)
        return 1
    return 0


def _apply_rsvp_reply_event(ev: IncomingWebhookEvent, schema_name: str, config: TenantMessagingConfig) -> Tuple[int, Optional[str]]:
    guest = _find_guest_for_rsvp_event(ev)
    if not guest or ev.action not in ('confirm', 'decline'):
        return 0, None

    guest = EventGuest.objects.select_for_update(of=('self',)).select_related('event', 'event__venue', 'table').get(id=guest.id)
    now = ev.timestamp or timezone.now()
    new_rsvp = RSVPStatus.CONFIRMED if ev.action == 'confirm' else RSVPStatus.DECLINED

    guest.rsvp_status = new_rsvp
    guest.rsvp_source = RSVPSource.WHATSAPP
    guest.rsvp_responded_at = now
    if new_rsvp == RSVPStatus.CONFIRMED and guest.confirmed_companions == 0 and guest.allowed_companions > 0:
        guest.confirmed_companions = guest.allowed_companions
    if new_rsvp == RSVPStatus.DECLINED:
        guest.confirmed_companions = 0
    guest.version = (guest.version or 1) + 1
    guest.save(
        update_fields=[
            'rsvp_status',
            'rsvp_source',
            'rsvp_responded_at',
            'confirmed_companions',
            'version',
            'updated_at',
        ]
    )
    record_change(
        entity='event_guests',
        object_id=guest.id,
        op=ChangeLog.Operation.UPSERT,
        version=guest.version,
        parent_event_id=guest.event_id,
    )

    session_expires = now + timedelta(hours=config.session_window_hours or 24)
    InvitationOutbox.objects.filter(event_guest=guest).update(session_window_expires_at=session_expires)

    qr_outbox_id = None
    if new_rsvp == RSVPStatus.CONFIRMED:
        inv_cfg = dict(getattr(guest.event, 'invitation_config', None) or {})
        lang = (inv_cfg.get('message_lang') or config.template_lang or 'ar').strip()
        idem_key = f'qr_card:{schema_name}:{guest.id}:{guest.rsvp_token}'
        qr_outbox, created = InvitationOutbox.objects.get_or_create(
            idempotency_key=idem_key,
            defaults={
                'event': guest.event,
                'event_guest': guest,
                'message_kind': InvitationMessageKind.QR_SESSION_CARD,
                'provider_name': config.provider_type or 'placeholder_whatsapp',
                'recipient_phone': guest.snapshot_phone,
                'language_code': lang,
                'payload_snapshot': {
                    'guest_name': guest.name,
                    'table_id': guest.table_id,
                    'auto_24h_session': True,
                },
                'status': InvitationDeliveryStatus.QUEUED,
                'next_retry_at': now,
                'session_window_expires_at': session_expires,
            },
        )
        if created:
            qr_outbox_id = str(qr_outbox.id)
            transaction.on_commit(lambda oid=qr_outbox_id: _schedule_outbox_delivery(oid, schema_name))

    return 1, qr_outbox_id


def apply_webhook_events(
    events: List[IncomingWebhookEvent],
    *,
    schema_name: Optional[str] = None,
    provider_name: str = 'placeholder_whatsapp',
) -> Dict[str, Any]:
    """
    Applies normalized webhook events idempotently inside the resolved tenant schema.
    Updates delivery status, RSVP status, opens the 24h session window, and queues
    personalized 1080x1620 QR card messages on confirmation.
    """
    target_schema = schema_name or connection.schema_name
    config = resolve_tenant_messaging_config(target_schema)
    applied = 0
    duplicates = 0
    qr_dispatched: List[str] = []

    with schema_context(target_schema):
        for ev in events:
            try:
                with transaction.atomic():
                    inbox_row, created = WebhookInboxEvent.objects.get_or_create(
                        provider_event_id=ev.provider_event_id,
                        defaults={
                            'provider_name': provider_name,
                            'event_type': ev.event_type,
                            'provider_message_id': ev.provider_message_id or ev.context_message_id,
                            'payload': ev.raw_payload,
                        },
                    )
                    if not created and inbox_row.processed:
                        duplicates += 1
                        continue

                    if ev.event_type == 'delivery_status':
                        applied += _apply_status_event(ev)
                    elif ev.event_type == 'opt_out' or ev.action == 'opt_out':
                        applied += _apply_opt_out_event(ev)
                    elif ev.event_type == 'account_update':
                        applied += _apply_account_update_event(ev)
                    elif ev.event_type == 'rsvp_reply':
                        cnt, qr_id = _apply_rsvp_reply_event(ev, target_schema, config)
                        applied += cnt
                        if qr_id:
                            qr_dispatched.append(qr_id)

                    inbox_row.processed = True
                    inbox_row.processed_at = timezone.now()
                    inbox_row.save(update_fields=['processed', 'processed_at'])
            except IntegrityError:
                duplicates += 1

    return {
        'applied': applied,
        'duplicates': duplicates,
        'qr_outbox_ids': qr_dispatched,
    }


def resolve_webhook_tenant(events: List[IncomingWebhookEvent]) -> Optional[str]:
    """Resolves target tenant schema from public-schema routing tables."""
    with schema_context(get_public_schema_name()):
        for ev in events:
            if ev.phone_number_id:
                ep = TenantMessagingEndpoint.objects.select_related('tenant').filter(
                    phone_number_id=ev.phone_number_id,
                    is_active=True,
                ).first()
                if ep and ep.tenant:
                    return ep.tenant.schema_name

            lookup_id = ev.context_message_id or ev.provider_message_id
            if lookup_id:
                idx = MessagingDeliveryIndex.objects.filter(provider_message_id=lookup_id).first()
                if idx:
                    return idx.schema_name
    return None


def evaluate_messaging_readiness(event: Optional[Event] = None) -> Dict[str, Any]:
    """
    Evaluates readiness checklist items & server pacing for MARASAM WhatsApp campaigns.
    """
    config = resolve_tenant_messaging_config()
    provider = get_messaging_provider(config)
    pacing_secs = float(getattr(settings, 'WHATSAPP_PACING_SECONDS', 1.5))

    provider_ok = provider.is_placeholder or config.has_cloud_credentials
    template_configured = bool((config.template_name or '').strip())
    card_designed = bool(event and isinstance(getattr(event, 'invitation_config', None), dict) and event.invitation_config.get('template_id'))

    unsent_count = 0
    no_reply_count = 0
    failed_count = 0
    opted_out_count = 0
    valid_phone_count = 0
    total_guests = 0
    has_location = True

    if event is not None:
        guests_qs = EventGuest.objects.filter(event=event)
        aggs = guests_qs.aggregate(
            total=Count('id'),
            opted_out=Count('id', filter=Q(do_not_message=True)),
            valid_phones=Count('id', filter=Q(snapshot_phone__gt='', do_not_message=False)),
            unsent=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.NOT_SENT, snapshot_phone__gt='', do_not_message=False)),
            no_reply=Count('id', filter=Q(rsvp_status=RSVPStatus.PENDING, snapshot_phone__gt='', do_not_message=False)),
            failed=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.FAILED, snapshot_phone__gt='', do_not_message=False)),
        )
        total_guests = aggs['total'] or 0
        opted_out_count = aggs['opted_out'] or 0
        valid_phone_count = aggs['valid_phones'] or 0
        unsent_count = aggs['unsent'] or 0
        no_reply_count = aggs['no_reply'] or 0
        failed_count = aggs['failed'] or 0
        has_location = bool(
            (event.effective_latitude is not None and event.effective_longitude is not None)
            or (event.effective_maps_url or '').strip()
        )

    usage_stats = get_daily_usage_stats()
    unit_cost = float(getattr(settings, 'WHATSAPP_TEMPLATE_UNIT_COST_USD', 0.035) or 0.0)
    est_cost = 0.0 if provider.is_placeholder else round(unsent_count * unit_cost, 2)
    quiet_delay, quiet_next = compute_send_delay_seconds(event) if event is not None else (0, None)

    checks = [
        {
            'key': 'provider_channel',
            'ok': provider_ok,
            'label_ar': 'قناة الإرسال جاهزة (وضع التجربة)' if provider.is_placeholder else 'قناة واتساب متصلة',
            'label_en': 'Sandbox channel ready (Placeholder until WAAPI)' if provider.is_placeholder else 'WhatsApp channel connected',
            'required': True,
        },
        {
            'key': 'invitation_design',
            'ok': card_designed if event is not None else template_configured,
            'label_ar': 'تصميم بطاقة الدعوة',
            'label_en': 'Invitation card design configured',
            'required': False,
        },
        {
            'key': 'recipients_phones',
            'ok': valid_phone_count > 0 if event is not None else True,
            'label_ar': f'أرقام هواتف صالحة ({valid_phone_count}/{total_guests})',
            'label_en': f'Valid recipient phones ({valid_phone_count}/{total_guests})',
            'required': True,
        },
        {
            'key': 'venue_directions',
            'ok': has_location,
            'label_ar': 'موقع القاعة على الخريطة',
            'label_en': 'Venue map directions link',
            'required': False,
        },
    ]

    ready = all(c['ok'] for c in checks if c['required'])
    return {
        'ready': ready,
        'provider': provider.provider_name,
        'is_placeholder': provider.is_placeholder,
        'template_name': config.template_name,
        'reminder_template_name': usage_stats['reminder_template_name'],
        'template_approved': True,
        'pacing_seconds_per_message': pacing_secs,
        'estimated_seconds': round(unsent_count * pacing_secs),
        'unit_cost_usd': unit_cost,
        'estimated_cost_usd': est_cost,
        'estimated_live_cost_usd': round(unsent_count * unit_cost, 2),
        'daily_cap': usage_stats['daily_cap'],
        'used_today': usage_stats['used_today'],
        'remaining_today': usage_stats['remaining_today'],
        'messaging_tier': usage_stats['messaging_tier'],
        'quality_rating': usage_stats['quality_rating'],
        'in_quiet_hours': quiet_delay > 0,
        'next_send_window_at': quiet_next.isoformat() if quiet_next else None,
        'send_window': {
            'start': event.send_window_start.strftime('%H:%M') if event and event.send_window_start else '09:00',
            'end': event.send_window_end.strftime('%H:%M') if event and event.send_window_end else '22:00',
            'timezone': event.send_timezone if event and event.send_timezone else DEFAULT_SEND_TIMEZONE,
        },
        'counts': {
            'total_guests': total_guests,
            'valid_phones': valid_phone_count,
            'unsent': unsent_count,
            'no_reply': no_reply_count,
            'failed': failed_count,
            'opted_out': opted_out_count,
        },
        'checks': checks,
    }


def serialize_campaign(campaign: InvitationCampaign) -> Dict[str, Any]:
    remaining = max(0, (campaign.total_targets or 0) - (campaign.sent_count or 0) - (campaign.failed_count or 0))
    return {
        'id': str(campaign.id),
        'event_id': campaign.event_id,
        'name': campaign.name,
        'campaign_kind': campaign.campaign_kind,
        'reminder_after_days': campaign.reminder_after_days,
        'target_filter': campaign.target_filter,
        'message_lang': campaign.message_lang,
        'status': campaign.status,
        'scheduled_at': campaign.scheduled_at.isoformat() if campaign.scheduled_at else None,
        'deferred_until': campaign.deferred_until.isoformat() if campaign.deferred_until else None,
        'consent_accepted': campaign.consent_accepted,
        'pacing_seconds': campaign.pacing_seconds,
        'estimated_remaining_seconds': round(remaining * (campaign.pacing_seconds or 1.5)),
        'total_targets': campaign.total_targets,
        'queued_count': campaign.queued_count,
        'sent_count': campaign.sent_count,
        'delivered_count': campaign.delivered_count,
        'read_count': campaign.read_count,
        'failed_count': campaign.failed_count,
        'started_at': campaign.started_at.isoformat() if campaign.started_at else None,
        'completed_at': campaign.completed_at.isoformat() if campaign.completed_at else None,
        'created_at': campaign.created_at.isoformat() if campaign.created_at else None,
    }


def _resolve_message_kind_for_campaign_kind(campaign_kind: str) -> str:
    if campaign_kind == InvitationMessageKind.REMINDER_NO_REPLY:
        return InvitationMessageKind.REMINDER_NO_REPLY
    if campaign_kind == InvitationMessageKind.REMINDER_DAY_BEFORE:
        return InvitationMessageKind.REMINDER_DAY_BEFORE
    return InvitationMessageKind.RSVP_TEMPLATE


def create_or_launch_campaign(
    *,
    event: Event,
    user,
    action_mode: str = 'send_now',
    filter_mode: str = 'unsent',
    guest_ids: Optional[List[int]] = None,
    scheduled_at=None,
    consent_accepted: bool = False,
    message_lang: Optional[str] = None,
    name: str = '',
    campaign_kind: str = 'initial',
    reminder_after_days: int = 3,
    defer_over_cap: bool = True,
) -> Dict[str, Any]:
    if event.access_mode == AccessMode.EVENT_PASS:
        raise ValueError('Event Pass mode does not support personal invitation campaigns.')
    if action_mode not in ('send_now', 'schedule', 'draft'):
        raise ValueError('action_mode must be send_now, schedule, or draft.')
    if campaign_kind not in ('initial', InvitationMessageKind.REMINDER_NO_REPLY, InvitationMessageKind.REMINDER_DAY_BEFORE):
        raise ValueError('campaign_kind must be initial, reminder_no_reply, or reminder_day_before.')
    if action_mode in ('send_now', 'schedule') and not consent_accepted:
        raise ValueError('Recipient consent confirmation is required before sending or scheduling.')
    if action_mode == 'schedule' and scheduled_at is None:
        raise ValueError('scheduled_at timestamp is required when scheduling a campaign.')

    config = resolve_tenant_messaging_config()
    inv_cfg = dict(getattr(event, 'invitation_config', None) or {})
    lang = (message_lang or inv_cfg.get('message_lang') or config.template_lang or 'ar').strip()
    pacing_secs = float(getattr(settings, 'WHATSAPP_PACING_SECONDS', 1.5))
    msg_kind = _resolve_message_kind_for_campaign_kind(campaign_kind)

    if guest_ids:
        qs = EventGuest.objects.filter(event=event, snapshot_phone__gt='', do_not_message=False, id__in=guest_ids)
    elif msg_kind == InvitationMessageKind.REMINDER_NO_REPLY:
        qs = select_no_reply_reminder_candidates(event, after_days=reminder_after_days)
    elif msg_kind == InvitationMessageKind.REMINDER_DAY_BEFORE:
        qs = select_day_before_reminder_candidates(event)
    else:
        qs = EventGuest.objects.filter(event=event, snapshot_phone__gt='', do_not_message=False)
        if filter_mode == 'failed':
            qs = qs.filter(whatsapp_status=WhatsAppStatus.FAILED)
        elif filter_mode == 'no_reply':
            qs = qs.filter(rsvp_status=RSVPStatus.PENDING)
        elif filter_mode == 'unsent':
            qs = qs.filter(whatsapp_status=WhatsAppStatus.NOT_SENT)
    target_count = min(qs.count(), MAX_BATCH_INVITE_SIZE)

    now = timezone.now()
    status_map = {
        'send_now': CampaignStatus.SENDING,
        'schedule': CampaignStatus.SCHEDULED,
        'draft': CampaignStatus.DRAFT,
    }
    campaign = InvitationCampaign.objects.create(
        event=event,
        name=(name or event.title)[:160],
        campaign_kind=campaign_kind,
        reminder_after_days=max(0, int(reminder_after_days)),
        target_filter=filter_mode,
        target_guest_ids=list(guest_ids or []),
        message_lang=lang,
        status=status_map[action_mode],
        scheduled_at=scheduled_at if action_mode == 'schedule' else None,
        consent_accepted=consent_accepted,
        pacing_seconds=pacing_secs,
        total_targets=target_count,
        started_at=now if action_mode == 'send_now' else None,
        created_by=user if getattr(user, 'is_authenticated', False) else None,
    )

    if action_mode == 'send_now':
        try:
            envelope = enqueue_event_invitations(
                event=event,
                user=user,
                guest_ids=guest_ids,
                filter_mode=filter_mode,
                message_lang=lang,
                campaign=campaign,
                message_kind=msg_kind,
                reminder_after_days=reminder_after_days,
                defer_over_cap=defer_over_cap,
            )
        except DailyCapExceededError:
            campaign.delete()
            raise
        campaign.refresh_from_db()
        campaign.queued_count = envelope.get('queued_count', 0)
        if campaign.queued_count == 0:
            campaign.status = CampaignStatus.COMPLETED
            campaign.completed_at = timezone.now()
            campaign.save(update_fields=['queued_count', 'status', 'completed_at', 'updated_at'])
        else:
            campaign.save(update_fields=['queued_count', 'updated_at'])
        return {'campaign': serialize_campaign(campaign), **envelope}

    return {
        'campaign': serialize_campaign(campaign),
        'queued_count': 0,
        'skipped_count': 0,
        'provider': config.provider_type,
        'is_placeholder': get_messaging_provider(config).is_placeholder,
        'changes': {},
        'deleted': {},
    }


def pause_campaign(campaign: InvitationCampaign) -> Dict[str, Any]:
    with transaction.atomic():
        locked = InvitationCampaign.objects.select_for_update().get(id=campaign.id)
        if locked.status not in (CampaignStatus.SENDING, CampaignStatus.SCHEDULED):
            raise ValueError(f'Cannot pause campaign in status "{locked.status}".')
        locked.status = CampaignStatus.PAUSED
        locked.save(update_fields=['status', 'updated_at'])
    return {'campaign': serialize_campaign(locked), 'changes': {}, 'deleted': {}}


def resume_campaign(campaign: InvitationCampaign, user) -> Dict[str, Any]:
    schema_name = connection.schema_name
    with transaction.atomic():
        locked = InvitationCampaign.objects.select_for_update().select_related('event').get(id=campaign.id)
        if locked.status not in (CampaignStatus.PAUSED, CampaignStatus.DRAFT, CampaignStatus.SCHEDULED):
            raise ValueError(f'Cannot resume campaign in status "{locked.status}".')

        locked.status = CampaignStatus.SENDING
        locked.started_at = locked.started_at or timezone.now()
        locked.save(update_fields=['status', 'started_at', 'updated_at'])

        pending_ids = list(
            locked.outbox_items.filter(
                status__in=[InvitationDeliveryStatus.QUEUED, InvitationDeliveryStatus.RETRYING]
            ).values_list('id', flat=True)
        )
        if pending_ids:
            str_ids = [str(x) for x in pending_ids]
            transaction.on_commit(lambda: [_schedule_outbox_delivery(oid, schema_name) for oid in str_ids])
            return {'campaign': serialize_campaign(locked), 'queued_count': len(str_ids), 'changes': {}, 'deleted': {}}

    # Draft / Scheduled launch with no outbox items yet
    msg_kind = _resolve_message_kind_for_campaign_kind(locked.campaign_kind)
    envelope = enqueue_event_invitations(
        event=locked.event,
        user=user,
        guest_ids=locked.target_guest_ids or None,
        filter_mode=locked.target_filter,
        message_lang=locked.message_lang,
        campaign=locked,
        message_kind=msg_kind,
        reminder_after_days=locked.reminder_after_days,
        defer_over_cap=True,
    )
    locked.refresh_from_db()
    locked.queued_count = envelope.get('queued_count', 0)
    if locked.queued_count == 0:
        locked.status = CampaignStatus.COMPLETED
        locked.completed_at = timezone.now()
        locked.save(update_fields=['queued_count', 'status', 'completed_at', 'updated_at'])
    else:
        locked.save(update_fields=['queued_count', 'updated_at'])
    return {'campaign': serialize_campaign(locked), **envelope}


def cancel_campaign(campaign: InvitationCampaign, user) -> Dict[str, Any]:
    now = timezone.now()
    updated_guests = []
    with transaction.atomic():
        locked = InvitationCampaign.objects.select_for_update().get(id=campaign.id)
        if locked.status in (CampaignStatus.COMPLETED, CampaignStatus.CANCELLED):
            raise ValueError(f'Campaign is already "{locked.status}".')

        pending_items = list(
            locked.outbox_items.select_for_update().filter(
                status__in=[InvitationDeliveryStatus.QUEUED, InvitationDeliveryStatus.RETRYING]
            )
        )
        guest_ids = [item.event_guest_id for item in pending_items]
        if pending_items:
            locked.outbox_items.filter(id__in=[p.id for p in pending_items]).update(
                status=InvitationDeliveryStatus.CANCELLED,
                updated_at=now,
            )
        if guest_ids:
            for g in EventGuest.objects.select_for_update().filter(id__in=guest_ids, whatsapp_status=WhatsAppStatus.QUEUED):
                g.whatsapp_status = WhatsAppStatus.NOT_SENT
                g.version = (g.version or 1) + 1
                g.save(update_fields=['whatsapp_status', 'version', 'updated_at'])
                updated_guests.append(g)

        locked.status = CampaignStatus.CANCELLED
        locked.queued_count = 0
        locked.completed_at = now
        locked.save(update_fields=['status', 'queued_count', 'completed_at', 'updated_at'])

        envelope = create_mutation_envelope_for_instances(
            data={'campaign': serialize_campaign(locked)},
            upserted_instances=updated_guests,
            user=user,
            parent_event_id=locked.event_id,
        )
    return envelope


def cancel_active_campaigns_for_event(event: Event, user=None) -> List[EventGuest]:
    """
    Cascades event cancellation cleanly: cancels all non-terminal InvitationCampaign
    and queued/retrying InvitationOutbox rows, reverting queued EventGuest statuses.
    """
    now = timezone.now()
    active_campaigns = list(
        InvitationCampaign.objects.select_for_update().filter(
            event=event,
            status__in=[
                CampaignStatus.DRAFT,
                CampaignStatus.SCHEDULED,
                CampaignStatus.SENDING,
                CampaignStatus.PAUSED,
            ],
        )
    )
    for camp in active_campaigns:
        camp.status = CampaignStatus.CANCELLED
        camp.queued_count = 0
        camp.completed_at = now
        camp.save(update_fields=['status', 'queued_count', 'completed_at', 'updated_at'])

    pending_outbox = list(
        InvitationOutbox.objects.select_for_update().filter(
            event=event,
            status__in=[InvitationDeliveryStatus.QUEUED, InvitationDeliveryStatus.RETRYING],
        )
    )
    guest_ids = [o.event_guest_id for o in pending_outbox]
    if pending_outbox:
        InvitationOutbox.objects.filter(id__in=[o.id for o in pending_outbox]).update(
            status=InvitationDeliveryStatus.CANCELLED,
            error_code='event_cancelled',
            updated_at=now,
        )

    reverted_guests: List[EventGuest] = []
    if guest_ids:
        for g in EventGuest.objects.select_for_update().filter(id__in=guest_ids, whatsapp_status=WhatsAppStatus.QUEUED):
            g.whatsapp_status = WhatsAppStatus.NOT_SENT
            g.version = (g.version or 1) + 1
            g.save(update_fields=['whatsapp_status', 'version', 'updated_at'])
            reverted_guests.append(g)

    return reverted_guests
