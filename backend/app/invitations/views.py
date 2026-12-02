import hashlib
import hmac
import json
import uuid
from datetime import datetime, timezone as dt_timezone

from django.conf import settings
from django.core.cache import cache
from django.db.models import Count, Q
from django.http import HttpResponse
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import UserRateThrottle
from rest_framework.views import APIView

from events.models import AccessMode, Event, EventGuest, EventPass, RSVPStatus, WhatsAppStatus
from events.permissions import IsOrganizerOrOwner
from integrations.adapters.whatsapp_cloud.webhook_parser import parse_meta_webhook_payload
from integrations.factory import build_default_messaging_config, get_messaging_provider
from sync.envelope import create_mutation_envelope_for_instances
from sync.idempotency import check_idempotency, record_idempotency

from .assets_service import get_or_render_card_asset, resolve_render_params
from .catalog import (
    TEMPLATES_DIR,
    TemplateNotFoundError,
    get_catalog,
    get_catalog_etag,
    get_template_layout,
)
from .message_composer import event_to_render_context, render_message_with_warnings
from .messaging_service import (
    apply_webhook_events,
    cancel_campaign,
    create_or_launch_campaign,
    enqueue_event_invitations,
    enqueue_single_guest_resend,
    evaluate_messaging_readiness,
    pause_campaign,
    resolve_tenant_messaging_config,
    resolve_webhook_tenant,
    resume_campaign,
    serialize_campaign,
)
from .models import (
    InvitationCampaign,
    InvitationDeliveryStatus,
    InvitationOutbox,
    TenantMessagingSettings,
)
from .ports import EventRenderContext
from .renderer import PillowCardRenderer
from .validators import validate_invitation_config


class PreviewRateThrottle(UserRateThrottle):
    scope = 'invitations_preview'


class GuestCardRateThrottle(UserRateThrottle):
    scope = 'invitations_guest_card'


def _get_owning_organizer_id(user) -> int:
    if getattr(user, 'is_staff_role', False) and getattr(user, 'created_by_id', None):
        return user.created_by_id
    return user.id


class TemplatesCatalogView(APIView):
    """
    GET /api/invitations/templates/
    Organizer/Owner-only catalog endpoint with strong ETag caching (0 DB queries).
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def get(self, request):
        etag = get_catalog_etag()
        if request.META.get('HTTP_IF_NONE_MATCH') == etag:
            resp = HttpResponse(status=status.HTTP_304_NOT_MODIFIED)
            resp['ETag'] = etag
            resp['Cache-Control'] = 'private, max-age=3600'
            return resp

        raw_catalog = get_catalog()
        templates = []
        for tmpl in raw_catalog.get('templates', []):
            entry = dict(tmpl)
            entry['thumb_url'] = f"/api/invitations/templates/{tmpl['id']}/thumb/"
            templates.append(entry)

        payload = {
            'schema': raw_catalog.get('schema', 1),
            'categories': raw_catalog.get('categories', []),
            'templates': templates,
        }
        resp = Response(payload, status=status.HTTP_200_OK)
        resp['ETag'] = etag
        resp['Cache-Control'] = 'private, max-age=3600'
        return resp


class TemplateThumbView(APIView):
    """GET /api/invitations/templates/{template_id}/thumb/"""
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def get(self, request, template_id: str):
        try:
            get_template_layout(template_id)
        except TemplateNotFoundError:
            return Response({'detail': 'Template not found.'}, status=status.HTTP_404_NOT_FOUND)

        thumb_path = TEMPLATES_DIR / template_id / 'thumb.png'
        if not thumb_path.is_file():
            return Response({'detail': 'Thumbnail not found.'}, status=status.HTTP_404_NOT_FOUND)

        data = thumb_path.read_bytes()
        etag = f'"{hashlib.sha256(data).hexdigest()[:16]}"'
        if request.META.get('HTTP_IF_NONE_MATCH') == etag:
            resp = HttpResponse(status=status.HTTP_304_NOT_MODIFIED)
            resp['ETag'] = etag
            return resp

        resp = HttpResponse(data, content_type='image/png', status=status.HTTP_200_OK)
        resp['ETag'] = etag
        resp['Cache-Control'] = 'private, max-age=86400'
        return resp


class CardPreviewView(APIView):
    """
    POST /api/invitations/preview/
    Renders a fast 540px PNG preview cached in Django cache by hash (10 min),
    rate-limited to 30/min per organizer user.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]
    throttle_classes = [PreviewRateThrottle]

    def post(self, request):
        data = request.data if isinstance(request.data, dict) else {}
        template_id = data.get('template_id')
        palette_id = data.get('palette_id')
        fields = data.get('fields') if data.get('fields') is not None else {}
        event_id = data.get('event_id')
        sample_guest_name = data.get('sample_guest_name')
        message_lang = data.get('message_lang') or 'ar'

        if not template_id:
            return Response(
                {'template_id': 'This field is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        config_candidate = {
            'template_id': template_id,
            **({'palette_id': palette_id} if palette_id else {}),
            'fields': fields,
            'message_lang': message_lang,
        }
        try:
            validated = validate_invitation_config(config_candidate)
        except ValueError as exc:
            return Response({'detail': str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        layout = get_template_layout(validated['template_id'])
        eff_palette = validated.get('palette_id') or layout['palettes'][0]['id']
        eff_fields = validated.get('fields') or {}

        if event_id is not None:
            event = get_object_or_404(
                Event.objects.select_related('venue'),
                id=event_id,
                organizer_id=_get_owning_organizer_id(request.user),
            )
            ctx = event_to_render_context(event, lang=message_lang)
        else:
            ctx = EventRenderContext(
                event_id=0,
                title=eff_fields.get('eventTitle') or eff_fields.get('exhibitionTitle') or 'معاينة الدعوة',
                date=datetime(2026, 12, 18, 19, 30, tzinfo=dt_timezone.utc),
                venue_name='قاعة الفعالية',
                venue_address='العنوان',
                city='',
                lang=message_lang,
            )

        cache_payload = json.dumps(
            {
                't': validated['template_id'],
                'p': eff_palette,
                'f': eff_fields,
                'g': sample_guest_name or '',
                'l': message_lang,
                'title': ctx.title,
                'date': ctx.date.isoformat(),
                'venue': ctx.venue_name,
                'addr': ctx.venue_address,
            },
            sort_keys=True,
            ensure_ascii=False,
        )
        preview_hash = hashlib.sha256(cache_payload.encode('utf-8')).hexdigest()
        cache_key = f'inv:preview:540:{preview_hash}'

        png_bytes = cache.get(cache_key)
        if png_bytes is None:
            png_bytes = PillowCardRenderer().render_card(
                template_id=validated['template_id'],
                palette_id=eff_palette,
                fields=eff_fields,
                event=ctx,
                qr_payload='GFP1:00000000-0000-0000-0000-000000000000',
                guest_name=sample_guest_name,
                scale=0.5,
            )
            cache.set(cache_key, png_bytes, timeout=600)

        resp = HttpResponse(png_bytes, content_type='image/png', status=status.HTTP_200_OK)
        resp['ETag'] = f'"{preview_hash[:24]}"'
        resp['Cache-Control'] = 'private, max-age=600'
        return resp


class EventPassCardView(APIView):
    """
    GET /api/invitations/events/{id}/pass-card/?pass_id=
    Returns 1080px Event Pass PNG (QR = GFP1:<token>; generic honorific, zero guest PII).
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]
    throttle_classes = [GuestCardRateThrottle]

    def get(self, request, event_id: int):
        event = get_object_or_404(
            Event.objects.select_related('venue'),
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        pass_id = request.query_params.get('pass_id')
        if pass_id:
            event_pass = get_object_or_404(EventPass, id=pass_id, event=event)
        else:
            event_pass = event.passes.filter(revoked_at__isnull=True).order_by('id').first()
            if event_pass is None:
                event_pass = event.passes.order_by('id').first()
            if event_pass is None:
                return Response(
                    {'detail': 'No EventPass exists for this event.'},
                    status=status.HTTP_404_NOT_FOUND,
                )

        png_bytes, config_hash, _ = get_or_render_card_asset(
            event=event,
            qr_payload=event_pass.qr_payload,
            event_pass=event_pass,
            guest_name=None,
        )
        etag = f'"{config_hash[:24]}"'
        if request.META.get('HTTP_IF_NONE_MATCH') == etag:
            resp = HttpResponse(status=status.HTTP_304_NOT_MODIFIED)
            resp['ETag'] = etag
            return resp

        resp = HttpResponse(png_bytes, content_type='image/png', status=status.HTTP_200_OK)
        resp['ETag'] = etag
        resp['Cache-Control'] = 'private, max-age=3600'
        return resp


class EventGuestCardView(APIView):
    """
    GET /api/invitations/events/{id}/guest-cards/{event_guest_id}/
    Returns 1080px per-guest PNG (guest name + guest QR token).
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]
    throttle_classes = [GuestCardRateThrottle]

    def get(self, request, event_id: int, event_guest_id: int):
        event_guest = get_object_or_404(
            EventGuest.objects.select_related('event', 'event__venue'),
            id=event_guest_id,
            event_id=event_id,
            event__organizer_id=_get_owning_organizer_id(request.user),
        )
        event = event_guest.event
        qr_payload = str(event_guest.qr_token)
        png_bytes, config_hash, _ = get_or_render_card_asset(
            event=event,
            qr_payload=qr_payload,
            event_guest=event_guest,
            guest_name=event_guest.name,
        )
        etag = f'"{config_hash[:24]}"'
        if request.META.get('HTTP_IF_NONE_MATCH') == etag:
            resp = HttpResponse(status=status.HTTP_304_NOT_MODIFIED)
            resp['ETag'] = etag
            return resp

        resp = HttpResponse(png_bytes, content_type='image/png', status=status.HTTP_200_OK)
        resp['ETag'] = etag
        resp['Cache-Control'] = 'private, max-age=3600'
        return resp


class MessagePreviewView(APIView):
    """
    POST /api/invitations/message-preview/
    Validates placeholders and returns server-rendered message text + warnings.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def post(self, request):
        data = request.data if isinstance(request.data, dict) else {}
        event_id = data.get('event_id')
        event_guest_id = data.get('event_guest_id')
        sample_guest_name = data.get('sample_guest_name')

        if event_id is not None:
            event = get_object_or_404(
                Event.objects.select_related('venue'),
                id=event_id,
                organizer_id=_get_owning_organizer_id(request.user),
            )
            base_cfg = dict(getattr(event, 'invitation_config', None) or {})
        else:
            event = EventRenderContext(
                event_id=0,
                title=data.get('event_title') or 'معاينة الفعالية',
                date=datetime(2026, 12, 18, 19, 30, tzinfo=dt_timezone.utc),
                venue_name=data.get('venue_name') or 'قاعة الفعالية',
                venue_address=data.get('venue_address') or '',
                city=data.get('city') or '',
                latitude=data.get('latitude'),
                longitude=data.get('longitude'),
                lang=data.get('message_lang') or 'ar',
            )
            base_cfg = {}

        for k in ('template_id', 'palette_id', 'fields', 'message_text', 'message_lang'):
            if k in data and data[k] is not None:
                base_cfg[k] = data[k]

        try:
            validated_cfg = validate_invitation_config(base_cfg)
        except ValueError as exc:
            return Response({'detail': str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        guest = None
        if event_guest_id is not None and isinstance(event, Event):
            guest = get_object_or_404(EventGuest, id=event_guest_id, event=event)

        text, warnings = render_message_with_warnings(
            event,
            guest=guest,
            config=validated_cfg,
            sample_guest_name=sample_guest_name,
        )
        return Response({'text': text, 'warnings': warnings}, status=status.HTTP_200_OK)


class SendEventInvitationsView(APIView):
    """
    POST /api/invitations/events/{event_id}/send/
    Bulk-enqueues WhatsApp invitation templates for personal_invites events via
    the Transactional Outbox and Celery 'whatsapp' queue.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def post(self, request, event_id: int):
        cached = check_idempotency(request)
        if cached:
            return cached

        event = get_object_or_404(
            Event.objects.select_related('venue'),
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        if event.access_mode == AccessMode.EVENT_PASS:
            return Response(
                {'detail': 'Event Pass mode shares a single card with the host rather than per-guest WhatsApp invites.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        data = request.data if isinstance(request.data, dict) else {}
        guest_ids = data.get('guest_ids')
        if guest_ids is not None and (not isinstance(guest_ids, list) or not all(isinstance(x, int) for x in guest_ids)):
            return Response({'guest_ids': ['Expected a list of integer guest IDs.']}, status=status.HTTP_400_BAD_REQUEST)

        filter_mode = str(data.get('filter') or 'unsent').strip().lower()
        message_lang = data.get('message_lang')

        try:
            envelope = enqueue_event_invitations(
                event=event,
                user=request.user,
                guest_ids=guest_ids,
                filter_mode=filter_mode,
                message_lang=message_lang,
                defer_over_cap=bool(data.get('defer_over_cap', True)),
            )
        except ValueError as exc:
            if getattr(exc, 'code', None) == 'daily_recipient_cap_reached':
                return Response(
                    {
                        'detail': str(exc),
                        'code': 'daily_recipient_cap_reached',
                        'used_today': getattr(exc, 'used_today', 0),
                        'daily_cap': getattr(exc, 'daily_cap', 250),
                    },
                    status=status.HTTP_429_TOO_MANY_REQUESTS,
                )
            return Response({'detail': str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class ResendGuestInvitationView(APIView):
    """
    POST /api/invitations/events/{event_id}/guests/{event_guest_id}/resend/
    Resends RSVP template or 24h session QR card for a single guest.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def post(self, request, event_id: int, event_guest_id: int):
        cached = check_idempotency(request)
        if cached:
            return cached

        event = get_object_or_404(
            Event.objects.select_related('venue'),
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        guest = get_object_or_404(
            EventGuest.objects.select_related('table'),
            id=event_guest_id,
            event=event,
        )
        try:
            envelope = enqueue_single_guest_resend(event=event, event_guest=guest, user=request.user)
        except ValueError as exc:
            return Response({'detail': str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class EventDeliveryStatsView(APIView):
    """
    GET /api/invitations/events/{event_id}/delivery-stats/
    Returns live RSVP + WhatsApp delivery statistics and recent outbox rows.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def get(self, request, event_id: int):
        event = get_object_or_404(
            Event,
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        config = resolve_tenant_messaging_config()
        provider = get_messaging_provider(config)

        guest_stats = EventGuest.objects.filter(event=event).aggregate(
            total_guests=Count('id'),
            not_sent=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.NOT_SENT)),
            queued=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.QUEUED)),
            sent=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.SENT)),
            delivered=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.DELIVERED)),
            read=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.READ)),
            failed=Count('id', filter=Q(whatsapp_status=WhatsAppStatus.FAILED)),
            confirmed=Count('id', filter=Q(rsvp_status=RSVPStatus.CONFIRMED)),
            declined=Count('id', filter=Q(rsvp_status=RSVPStatus.DECLINED)),
            pending=Count('id', filter=Q(rsvp_status=RSVPStatus.PENDING)),
        )

        outbox_qs = InvitationOutbox.objects.filter(event=event).select_related('event_guest')
        recent_deliveries = [
            {
                'id': str(item.id),
                'event_guest_id': item.event_guest_id,
                'guest_name': item.event_guest.name if item.event_guest else '',
                'message_kind': item.message_kind,
                'provider_name': item.provider_name,
                'provider_message_id': item.provider_message_id,
                'status': item.status,
                'attempts': item.attempts,
                'error_code': item.error_code,
                'error_message': item.error_message,
                'sent_at': item.sent_at.isoformat() if item.sent_at else None,
                'delivered_at': item.delivered_at.isoformat() if item.delivered_at else None,
                'read_at': item.read_at.isoformat() if item.read_at else None,
                'session_window_expires_at': (
                    item.session_window_expires_at.isoformat() if item.session_window_expires_at else None
                ),
            }
            for item in outbox_qs[:25]
        ]

        return Response(
            {
                'event_id': event.id,
                'access_mode': event.access_mode,
                'provider': provider.provider_name,
                'is_placeholder': provider.is_placeholder,
                'summary': guest_stats,
                'deliveries': recent_deliveries,
            },
            status=status.HTTP_200_OK,
        )


class TenantMessagingConfigView(APIView):
    """
    GET / POST /api/invitations/messaging-config/
    Reads or updates tenant messaging provider preferences (non-secret metadata only).
    Allows switching cleanly from placeholder to whatsapp_cloud or waapi once assigned.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def _serialize(self) -> dict:
        config = resolve_tenant_messaging_config()
        provider = get_messaging_provider(config)
        return {
            'configured_provider': config.provider_type,
            'active_provider': provider.provider_name,
            'is_placeholder': provider.is_placeholder,
            'has_cloud_credentials': config.has_cloud_credentials,
            'phone_number_id': config.phone_number_id,
            'waba_id': config.waba_id,
            'template_name': config.template_name,
            'template_lang': config.template_lang,
            'supported_providers': ['placeholder', 'whatsapp_cloud'],
        }

    def get(self, request):
        return Response(self._serialize(), status=status.HTTP_200_OK)

    def post(self, request):
        data = request.data if isinstance(request.data, dict) else {}
        allowed_providers = {'placeholder', 'placeholder_whatsapp', 'whatsapp_cloud', 'waapi'}
        provider_val = str(data.get('provider') or 'placeholder').strip().lower()
        if provider_val not in allowed_providers:
            return Response(
                {'provider': [f'Unsupported provider "{provider_val}".']},
                status=status.HTTP_400_BAD_REQUEST,
            )

        obj = TenantMessagingSettings.objects.order_by('-updated_at').first() or TenantMessagingSettings()
        obj.provider = provider_val
        if 'template_name' in data and data['template_name']:
            obj.template_name = str(data['template_name']).strip()[:128]
        if 'template_lang' in data and data['template_lang'] in ('ar', 'en'):
            obj.template_lang = data['template_lang']
        if 'phone_number_id' in data:
            obj.phone_number_id = str(data['phone_number_id'] or '').strip()[:128]
        if 'waba_id' in data:
            obj.waba_id = str(data['waba_id'] or '').strip()[:128]
        obj.save()
        return Response(self._serialize(), status=status.HTTP_200_OK)


class SimulateWebhookView(APIView):
    """
    POST /api/invitations/events/{event_id}/simulate-webhook/
    Sandbox helper available strictly while using the Placeholder adapter (or DEBUG=True)
    so organizers can verify RSVP Quick Reply -> 24h QR card dispatch end-to-end before
    WAAPI / Meta Cloud credentials are assigned.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def post(self, request, event_id: int):
        config = resolve_tenant_messaging_config()
        provider = get_messaging_provider(config)
        if not provider.is_placeholder and not settings.DEBUG:
            return Response(
                {'detail': 'Webhook simulation is disabled when a live provider is active.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        event = get_object_or_404(
            Event,
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        data = request.data if isinstance(request.data, dict) else {}
        guest = get_object_or_404(
            EventGuest,
            id=data.get('event_guest_id'),
            event=event,
        )
        action_val = str(data.get('action') or '').strip().lower()
        if action_val not in ('confirm', 'decline', 'delivered', 'read', 'failed', 'opt_out'):
            return Response(
                {'action': ['Expected one of: confirm, decline, delivered, read, failed, opt_out.']},
                status=status.HTTP_400_BAD_REQUEST,
            )

        now_ts = int(timezone.now().timestamp())
        latest_outbox = InvitationOutbox.objects.filter(event_guest=guest).order_by('-created_at').first()
        wamid = str(data.get('provider_message_id') or (latest_outbox.provider_message_id if latest_outbox else '') or f'wamid.sim.{uuid.uuid4().hex[:10]}')

        if action_val in ('confirm', 'decline'):
            sim_payload = {
                'event_id': f'sim:{uuid.uuid4().hex}',
                'type': 'rsvp_reply',
                'rsvp_token': str(guest.rsvp_token),
                'action': action_val,
                'context_message_id': wamid,
                'timestamp': now_ts,
            }
        elif action_val == 'opt_out':
            sim_payload = {
                'event_id': f'sim:{uuid.uuid4().hex}',
                'type': 'opt_out',
                'rsvp_token': str(guest.rsvp_token),
                'sender_phone': guest.snapshot_phone,
                'action': 'opt_out',
                'context_message_id': wamid,
                'timestamp': now_ts,
            }
        else:
            sim_payload = {
                'event_id': f'sim:{uuid.uuid4().hex}',
                'type': 'delivery_status',
                'provider_message_id': wamid,
                'status': action_val,
                'error_code': 'sim_failed' if action_val == 'failed' else '',
                'error_message': 'Simulated delivery failure' if action_val == 'failed' else '',
                'timestamp': now_ts,
            }

        events = provider.parse_webhook(sim_payload)
        result = apply_webhook_events(events, provider_name=provider.provider_name)
        guest.refresh_from_db()
        envelope = create_mutation_envelope_for_instances(
            data={**result, 'guest_id': guest.id, 'rsvp_status': guest.rsvp_status, 'whatsapp_status': guest.whatsapp_status},
            upserted_instances=[guest],
            user=request.user,
            parent_event_id=event.id,
        )
        return Response(envelope, status=status.HTTP_200_OK)


class WhatsAppPublicWebhookView(APIView):
    """
    Public webhook endpoint on core/urls_public.py:
      GET  /api/public/webhooks/whatsapp/  -> Hub challenge verification
      POST /api/public/webhooks/whatsapp/  -> Signature check, tenant routing, async Celery ingest
    """
    permission_classes = [AllowAny]
    authentication_classes = []

    def get(self, request):
        mode = request.query_params.get('hub.mode')
        token = request.query_params.get('hub.verify_token') or ''
        challenge = request.query_params.get('hub.challenge') or ''
        expected = getattr(settings, 'WHATSAPP_VERIFY_TOKEN', '') or ''
        if mode == 'subscribe' and expected and hmac.compare_digest(token, expected):
            return HttpResponse(challenge, content_type='text/plain', status=status.HTTP_200_OK)
        return HttpResponse('Forbidden', status=status.HTTP_403_FORBIDDEN)

    def post(self, request):
        raw_body = request.body or b''
        try:
            payload = json.loads(raw_body.decode('utf-8')) if raw_body else {}
        except (ValueError, UnicodeDecodeError):
            return Response({'detail': 'Invalid JSON payload.'}, status=status.HTTP_400_BAD_REQUEST)

        events = parse_meta_webhook_payload(payload)
        schema_name = resolve_webhook_tenant(events)

        if schema_name:
            config = resolve_tenant_messaging_config(schema_name)
        else:
            config = build_default_messaging_config()

        provider = get_messaging_provider(config)
        if not provider.verify_webhook(request.headers, raw_body, config=config):
            return Response({'detail': 'Invalid webhook signature.'}, status=status.HTTP_403_FORBIDDEN)

        replay_window = int(getattr(settings, 'WHATSAPP_WEBHOOK_REPLAY_WINDOW_SECONDS', 300) or 300)
        if replay_window > 0 and events:
            now_utc = timezone.now()
            for ev in events:
                if ev.timestamp is not None:
                    delta_sec = abs((now_utc - ev.timestamp).total_seconds())
                    if delta_sec > replay_window:
                        return Response(
                            {'detail': 'Webhook timestamp outside replay tolerance window.'},
                            status=status.HTTP_403_FORBIDDEN,
                        )

        if not schema_name or not events:
            return Response({'received': len(events), 'routed': False}, status=status.HTTP_200_OK)

        from .tasks import process_whatsapp_webhook_task
        process_whatsapp_webhook_task.apply_async(
            args=[schema_name, payload, provider.provider_name],
            queue='whatsapp',
        )
        return Response(
            {'received': len(events), 'routed': True, 'schema': schema_name},
            status=status.HTTP_202_ACCEPTED,
        )


class MessagingReadinessView(APIView):
    """
    GET /api/invitations/messaging/readiness/?event_id=<id>
    Returns pre-send readiness checklist, pacing rate, and recipient estimates.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def get(self, request):
        event_id = request.query_params.get('event_id')
        event = None
        if event_id:
            event = get_object_or_404(
                Event.objects.select_related('venue'),
                id=event_id,
                organizer_id=_get_owning_organizer_id(request.user),
            )
        return Response(evaluate_messaging_readiness(event), status=status.HTTP_200_OK)


class EventCampaignListCreateView(APIView):
    """
    GET  /api/invitations/events/{event_id}/campaigns/
    POST /api/invitations/events/{event_id}/campaigns/
         Supports action_mode='send_now' | 'schedule' | 'draft'.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def get(self, request, event_id: int):
        event = get_object_or_404(
            Event,
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        campaigns = InvitationCampaign.objects.filter(event=event)[:20]
        return Response(
            {'results': [serialize_campaign(c) for c in campaigns]},
            status=status.HTTP_200_OK,
        )

    def post(self, request, event_id: int):
        cached = check_idempotency(request)
        if cached:
            return cached

        event = get_object_or_404(
            Event.objects.select_related('venue'),
            id=event_id,
            organizer_id=_get_owning_organizer_id(request.user),
        )
        data = request.data if isinstance(request.data, dict) else {}
        action_mode = str(data.get('action_mode') or 'send_now').strip().lower()
        filter_mode = str(data.get('filter') or 'unsent').strip().lower()
        guest_ids = data.get('guest_ids')
        if guest_ids is not None and (not isinstance(guest_ids, list) or not all(isinstance(x, int) for x in guest_ids)):
            return Response({'guest_ids': ['Expected a list of integer guest IDs.']}, status=status.HTTP_400_BAD_REQUEST)

        scheduled_at = None
        raw_sched = data.get('scheduled_at')
        if raw_sched:
            from django.utils.dateparse import parse_datetime
            scheduled_at = parse_datetime(str(raw_sched))
            if scheduled_at is None:
                return Response({'scheduled_at': ['Invalid ISO-8601 datetime.']}, status=status.HTTP_400_BAD_REQUEST)
            if timezone.is_naive(scheduled_at):
                scheduled_at = timezone.make_aware(scheduled_at, dt_timezone.utc)

        try:
            envelope = create_or_launch_campaign(
                event=event,
                user=request.user,
                action_mode=action_mode,
                filter_mode=filter_mode,
                guest_ids=guest_ids,
                scheduled_at=scheduled_at,
                consent_accepted=bool(data.get('consent_accepted', False)),
                message_lang=data.get('message_lang'),
                name=str(data.get('name') or ''),
                campaign_kind=str(data.get('campaign_kind') or 'initial').strip().lower(),
                reminder_after_days=int(data.get('reminder_after_days') or 3),
                defer_over_cap=bool(data.get('defer_over_cap', True)),
            )
        except ValueError as exc:
            if getattr(exc, 'code', None) == 'daily_recipient_cap_reached':
                return Response(
                    {
                        'detail': str(exc),
                        'code': 'daily_recipient_cap_reached',
                        'used_today': getattr(exc, 'used_today', 0),
                        'daily_cap': getattr(exc, 'daily_cap', 250),
                    },
                    status=status.HTTP_429_TOO_MANY_REQUESTS,
                )
            return Response({'detail': str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        resp_status = status.HTTP_201_CREATED if action_mode in ('draft', 'schedule') else status.HTTP_200_OK
        record_idempotency(request, resp_status, envelope)
        return Response(envelope, status=resp_status)


class EventCampaignDetailView(APIView):
    """GET /api/invitations/events/{event_id}/campaigns/{campaign_id}/"""
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]

    def get(self, request, event_id: int, campaign_id: str):
        campaign = get_object_or_404(
            InvitationCampaign,
            id=campaign_id,
            event_id=event_id,
            event__organizer_id=_get_owning_organizer_id(request.user),
        )
        return Response(serialize_campaign(campaign), status=status.HTTP_200_OK)


class EventCampaignActionView(APIView):
    """POST /api/invitations/events/{event_id}/campaigns/{campaign_id}/<pause|resume|cancel>/"""
    permission_classes = [IsAuthenticated, IsOrganizerOrOwner]
    action_type = 'pause'

    def post(self, request, event_id: int, campaign_id: str):
        campaign = get_object_or_404(
            InvitationCampaign,
            id=campaign_id,
            event_id=event_id,
            event__organizer_id=_get_owning_organizer_id(request.user),
        )
        try:
            if self.action_type == 'pause':
                payload = pause_campaign(campaign)
            elif self.action_type == 'resume':
                payload = resume_campaign(campaign, request.user)
            else:
                payload = cancel_campaign(campaign, request.user)
        except ValueError as exc:
            return Response({'detail': str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        return Response(payload, status=status.HTTP_200_OK)
