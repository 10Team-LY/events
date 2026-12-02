import hashlib
import hmac
import json
import uuid
from datetime import timedelta
from unittest.mock import MagicMock, patch

import requests
from django.contrib.auth import get_user_model
from django.db import connection
from django.test import override_settings
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.utils import get_public_schema_name, schema_context
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import AccessMode, Event, EventGuest, EventStatus, RSVPStatus, Table, Venue, WhatsAppStatus
from integrations.adapters.placeholder_whatsapp.adapter import PlaceholderWhatsAppAdapter
from integrations.adapters.whatsapp_cloud.adapter import WhatsAppCloudAPIAdapter
from integrations.contracts import (
    MessagingConfigurationError,
    MessagingProvider,
    SessionMediaRequest,
    TemplateMessageRequest,
    TenantMessagingConfig,
)
from integrations.factory import get_messaging_provider, register_messaging_provider
from invitations.messaging_service import process_outbox_item
from invitations.models import (
    InvitationDeliveryStatus,
    InvitationMessageKind,
    InvitationOutbox,
    TenantMessagingSettings,
    WebhookInboxEvent,
)
from invitations.views import (
    EventDeliveryStatsView,
    ResendGuestInvitationView,
    SendEventInvitationsView,
    SimulateWebhookView,
    TenantMessagingConfigView,
    WhatsAppPublicWebhookView,
)
from sync.models import ChangeLog
from tenants.models import MessagingDeliveryIndex, TenantMessagingEndpoint

User = get_user_model()


def _sign_meta_payload(raw_bytes: bytes, secret: str) -> str:
    digest = hmac.new(secret.encode('utf-8'), raw_bytes, hashlib.sha256).hexdigest()
    return f'sha256={digest}'


class WhatsAppPhase4IntegrationTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()
        self.organizer = User.objects.create_user(
            username='wa_org',
            email='wa_org@example.com',
            phone_number='+218910009911',
            password='Password123!',
            role='organizer',
        )
        self.staff = User.objects.create_user(
            username='wa_staff',
            email='wa_staff@example.com',
            phone_number='+218910009922',
            password='Password123!',
            role='staff',
            created_by=self.organizer,
        )
        self.venue = Venue.objects.create(
            name='Al-Mahary Hall',
            address='Tripoli Corniche',
            latitude='32.887200',
            longitude='13.191300',
            capacity=300,
        )
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='MARASAM Royal Gala',
            date=self.now + timedelta(days=3),
            ends_at=self.now + timedelta(days=3, hours=4),
            venue=self.venue,
            venue_name='Al-Mahary Hall',
            status=EventStatus.UPCOMING,
            access_mode=AccessMode.PERSONAL_INVITES,
            invitation_config={
                'template_id': 'wedding_royal_arch',
                'palette_id': 'ivory_gold',
                'fields': {'headline': 'دعوة خاصة', 'groomName': 'أحمد', 'brideName': 'سارة'},
                'message_lang': 'ar',
            },
        )
        self.table = Table.objects.create(
            event=self.event,
            table_number='VIP-1',
            name='Royal Table 1',
            capacity=8,
        )
        self.guest1 = EventGuest.objects.create(
            event=self.event,
            table=self.table,
            snapshot_name='كريم بنغازي',
            snapshot_phone='+218912345678',
            allowed_companions=2,
        )
        self.guest2 = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Salma Tripoli',
            snapshot_phone='+218923456789',
            allowed_companions=1,
        )

    def test_factory_defaults_and_cloud_adapter_contract(self):
        # Default placeholder adapter active cleanly
        default_provider = get_messaging_provider(TenantMessagingConfig(provider_type='placeholder'))
        self.assertIsInstance(default_provider, PlaceholderWhatsAppAdapter)
        self.assertTrue(default_provider.is_placeholder)

        # Fallback when whatsapp_cloud lacks credentials
        fallback = get_messaging_provider(
            TenantMessagingConfig(provider_type='whatsapp_cloud', allow_placeholder_fallback=True)
        )
        self.assertTrue(fallback.is_placeholder)

        # Strict whatsapp_cloud raises MessagingConfigurationError without credentials
        strict_cloud = get_messaging_provider(
            TenantMessagingConfig(provider_type='whatsapp_cloud'),
            strict=True,
        )
        self.assertIsInstance(strict_cloud, WhatsAppCloudAPIAdapter)
        with self.assertRaises(MessagingConfigurationError):
            strict_cloud.send_template_message(
                TemplateMessageRequest(recipient_phone='+218912345678', template_name='marasam_rsvp'),
                config=TenantMessagingConfig(provider_type='whatsapp_cloud'),
            )

        # Mocked HTTP 200, 429 transient, 400 permanent classification
        mock_session = MagicMock()
        ok_resp = MagicMock(status_code=200, content=b'{"messages":[{"id":"wamid.cloud.1"}]}')
        ok_resp.json.return_value = {'messages': [{'id': 'wamid.cloud.1'}]}
        mock_session.post.return_value = ok_resp

        cloud_cfg = TenantMessagingConfig(
            provider_type='whatsapp_cloud',
            phone_number_id='10987654321',
            access_token='test-bearer-token',
            webhook_secret='top-secret',
        )
        adapter = WhatsAppCloudAPIAdapter(session=mock_session)
        res = adapter.send_template_message(
            TemplateMessageRequest(
                recipient_phone='+218912345678',
                template_name='marasam_invitation_rsvp',
                body_parameters=['Karim'],
                accept_button_payload='RSVP_ACCEPT:123',
                decline_button_payload='RSVP_DECLINE:123',
            ),
            config=cloud_cfg,
        )
        self.assertTrue(res.success)
        self.assertEqual(res.provider_message_id, 'wamid.cloud.1')

        rate_resp = MagicMock(status_code=429, content=b'{"error":{"code":130429,"message":"Rate limit"}}')
        rate_resp.json.return_value = {'error': {'code': 130429, 'message': 'Rate limit'}}
        mock_session.post.return_value = rate_resp
        transient_res = adapter.send_session_media_message(
            SessionMediaRequest(recipient_phone='+218912345678', media_id='m1', caption='QR'),
            config=cloud_cfg,
        )
        self.assertFalse(transient_res.success)
        self.assertTrue(transient_res.transient_failure)

        bad_resp = MagicMock(status_code=400, content=b'{"error":{"code":131026,"message":"Invalid number"}}')
        bad_resp.json.return_value = {'error': {'code': 131026, 'message': 'Invalid number'}}
        mock_session.post.return_value = bad_resp
        perm_res = adapter.send_session_media_message(
            SessionMediaRequest(recipient_phone='+218912345678', media_id='m1', caption='QR'),
            config=cloud_cfg,
        )
        self.assertFalse(perm_res.success)
        self.assertFalse(perm_res.transient_failure)

        # Network timeout classified transient
        mock_session.post.side_effect = requests.Timeout('Read timed out')
        timeout_res = adapter.send_session_media_message(
            SessionMediaRequest(recipient_phone='+218912345678', media_id='m1'),
            config=cloud_cfg,
        )
        self.assertFalse(timeout_res.success)
        self.assertTrue(timeout_res.transient_failure)

        # Future provider (WAAPI) dynamic registration hook
        class _DummyWaapiAdapter(PlaceholderWhatsAppAdapter):
            provider_name = 'waapi'
            is_placeholder = False

        register_messaging_provider('waapi', _DummyWaapiAdapter)
        waapi = get_messaging_provider(TenantMessagingConfig(provider_type='waapi'))
        self.assertEqual(waapi.provider_name, 'waapi')

    @override_settings(CELERY_TASK_ALWAYS_EAGER=True, CELERY_TASK_EAGER_PROPAGATES=True)
    def test_bulk_send_outbox_sync_envelope_and_permissions(self):
        # Gate staff blocked
        staff_req = self.factory.post(f'/api/invitations/events/{self.event.id}/send/', {}, format='json')
        force_authenticate(staff_req, user=self.staff)
        staff_resp = SendEventInvitationsView.as_view()(staff_req, event_id=self.event.id)
        self.assertEqual(staff_resp.status_code, status.HTTP_403_FORBIDDEN)

        # Event Pass event rejected
        pass_event = Event.objects.create(
            organizer=self.organizer,
            title='Pass Only Event',
            date=self.now + timedelta(days=5),
            access_mode=AccessMode.EVENT_PASS,
        )
        pass_req = self.factory.post(f'/api/invitations/events/{pass_event.id}/send/', {}, format='json')
        force_authenticate(pass_req, user=self.organizer)
        pass_resp = SendEventInvitationsView.as_view()(pass_req, event_id=pass_event.id)
        self.assertEqual(pass_resp.status_code, status.HTTP_400_BAD_REQUEST)

        # Organizer bulk send with Idempotency-Key + transaction.on_commit eager task execution
        idem = str(uuid.uuid4())
        with self.captureOnCommitCallbacks(execute=True):
            req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/send/',
                {'filter': 'unsent', 'message_lang': 'ar'},
                format='json',
                HTTP_IDEMPOTENCY_KEY=idem,
            )
            force_authenticate(req, user=self.organizer)
            resp = SendEventInvitationsView.as_view()(req, event_id=self.event.id)

        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['queued_count'], 2)
        self.assertTrue(resp.data['is_placeholder'])
        self.assertIn('event_guests', resp.data['changes'])

        # Duplicate Idempotency-Key returns cached response without creating extra outbox items
        req_dup = self.factory.post(
            f'/api/invitations/events/{self.event.id}/send/',
            {'filter': 'unsent', 'message_lang': 'ar'},
            format='json',
            HTTP_IDEMPOTENCY_KEY=idem,
        )
        force_authenticate(req_dup, user=self.organizer)
        dup_resp = SendEventInvitationsView.as_view()(req_dup, event_id=self.event.id)
        self.assertEqual(dup_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(InvitationOutbox.objects.filter(event=self.event).count(), 2)

        # Eager placeholder delivery updated EventGuest, Outbox, ChangeLog, and public DeliveryIndex
        self.guest1.refresh_from_db()
        self.assertEqual(self.guest1.whatsapp_status, WhatsAppStatus.SENT)
        self.assertIsNotNone(self.guest1.rsvp_sent_at)

        outbox1 = InvitationOutbox.objects.get(event_guest=self.guest1)
        self.assertEqual(outbox1.status, InvitationDeliveryStatus.SENT)
        self.assertTrue(outbox1.provider_message_id.startswith('wamid.placeholder.'))

        with schema_context(get_public_schema_name()):
            idx = MessagingDeliveryIndex.objects.filter(provider_message_id=outbox1.provider_message_id).first()
            self.assertIsNotNone(idx)
            self.assertEqual(idx.schema_name, self.tenant.schema_name)

        self.assertTrue(ChangeLog.objects.filter(entity='event_guests', object_id=self.guest1.id).exists())

    @override_settings(
        CELERY_TASK_ALWAYS_EAGER=True,
        CELERY_TASK_EAGER_PROPAGATES=True,
        WHATSAPP_VERIFY_TOKEN='verify-secret-123',
        WHATSAPP_APP_SECRET='hmac-app-secret',
    )
    def test_public_webhook_routing_dedupe_and_auto_24h_qr_card(self):
        schema = connection.schema_name
        with schema_context(get_public_schema_name()):
            TenantMessagingEndpoint.objects.create(
                tenant=self.tenant,
                provider='placeholder',
                phone_number_id='99887766',
            )

        # Hub challenge GET
        bad_get = self.factory.get('/api/public/webhooks/whatsapp/', {'hub.mode': 'subscribe', 'hub.verify_token': 'wrong', 'hub.challenge': 'abc'})
        self.assertEqual(WhatsAppPublicWebhookView.as_view()(bad_get).status_code, status.HTTP_403_FORBIDDEN)

        ok_get = self.factory.get('/api/public/webhooks/whatsapp/', {'hub.mode': 'subscribe', 'hub.verify_token': 'verify-secret-123', 'hub.challenge': 'challenge-999'})
        ok_resp = WhatsAppPublicWebhookView.as_view()(ok_get)
        self.assertEqual(ok_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(ok_resp.content.decode('utf-8'), 'challenge-999')

        # Seed sent invitation outbox item for guest1
        outbox = InvitationOutbox.objects.create(
            event=self.event,
            event_guest=self.guest1,
            message_kind=InvitationMessageKind.RSVP_TEMPLATE,
            provider_name='placeholder_whatsapp',
            provider_message_id='wamid.initial.guest1',
            recipient_phone=self.guest1.snapshot_phone,
            status=InvitationDeliveryStatus.SENT,
            idempotency_key=f'seed:{uuid.uuid4().hex}',
        )

        # Delivery status + interactive RSVP Accept webhook payload (Meta format)
        webhook_body = {
            'object': 'whatsapp_business_account',
            'entry': [
                {
                    'changes': [
                        {
                            'value': {
                                'metadata': {'phone_number_id': '99887766'},
                                'statuses': [
                                    {
                                        'id': 'wamid.initial.guest1',
                                        'status': 'delivered',
                                        'timestamp': str(int(self.now.timestamp())),
                                        'recipient_id': '218912345678',
                                    }
                                ],
                                'messages': [
                                    {
                                        'from': '218912345678',
                                        'id': 'wamid.reply.accept.1',
                                        'timestamp': str(int(self.now.timestamp())),
                                        'type': 'interactive',
                                        'context': {'id': 'wamid.initial.guest1'},
                                        'interactive': {
                                            'type': 'button_reply',
                                            'button_reply': {
                                                'id': f'RSVP_ACCEPT:{self.guest1.rsvp_token}',
                                                'title': 'قبول',
                                            },
                                        },
                                    }
                                ],
                            }
                        }
                    ]
                }
            ],
        }
        raw_json = json.dumps(webhook_body).encode('utf-8')

        # Invalid HMAC signature rejected
        bad_sig_req = self.factory.post(
            '/api/public/webhooks/whatsapp/',
            raw_json,
            content_type='application/json',
            HTTP_X_HUB_SIGNATURE_256='sha256=deadbeef',
        )
        self.assertEqual(WhatsAppPublicWebhookView.as_view()(bad_sig_req).status_code, status.HTTP_403_FORBIDDEN)

        # Valid HMAC signature accepted and triggers 24h session QR card dispatch
        with self.captureOnCommitCallbacks(execute=True):
            sig = _sign_meta_payload(raw_json, 'hmac-app-secret')
            good_req = self.factory.post(
                '/api/public/webhooks/whatsapp/',
                raw_json,
                content_type='application/json',
                HTTP_X_HUB_SIGNATURE_256=sig,
            )
            with patch('invitations.tasks.process_whatsapp_webhook_task.apply_async') as mock_async:
                from invitations.tasks import process_whatsapp_webhook_task
                mock_async.side_effect = lambda args, queue=None: process_whatsapp_webhook_task(*args)
                hook_resp = WhatsAppPublicWebhookView.as_view()(good_req)
            self.assertEqual(hook_resp.status_code, status.HTTP_202_ACCEPTED)
            self.assertEqual(hook_resp.data['schema'], schema)

        self.guest1.refresh_from_db()
        self.assertEqual(self.guest1.rsvp_status, RSVPStatus.CONFIRMED)
        self.assertEqual(self.guest1.confirmed_companions, 2)
        self.assertEqual(self.guest1.whatsapp_status, WhatsAppStatus.SENT)

        outbox.refresh_from_db()
        self.assertEqual(outbox.status, InvitationDeliveryStatus.DELIVERED)
        self.assertIsNotNone(outbox.session_window_expires_at)

        qr_items = InvitationOutbox.objects.filter(
            event_guest=self.guest1,
            message_kind=InvitationMessageKind.QR_SESSION_CARD,
        )
        self.assertEqual(qr_items.count(), 1)
        self.assertEqual(qr_items.first().status, InvitationDeliveryStatus.SENT)
        self.assertTrue(qr_items.first().provider_message_id.startswith('wamid.placeholder.qr.'))

        # Replaying identical webhook is deduplicated idempotently
        replay_req = self.factory.post(
            '/api/public/webhooks/whatsapp/',
            raw_json,
            content_type='application/json',
            HTTP_X_HUB_SIGNATURE_256=sig,
        )
        with patch('invitations.tasks.process_whatsapp_webhook_task.apply_async') as mock_async:
            from invitations.tasks import process_whatsapp_webhook_task
            mock_async.side_effect = lambda args, queue=None: process_whatsapp_webhook_task(*args)
            WhatsAppPublicWebhookView.as_view()(replay_req)
        self.assertEqual(qr_items.count(), 1)
        self.assertEqual(WebhookInboxEvent.objects.filter(provider_event_id='wamid.reply.accept.1').count(), 1)

        # Regressive delivery status ('sent' after 'delivered') must NOT downgrade outbox
        stale_body = json.dumps({
            'object': 'whatsapp_business_account',
            'entry': [{
                'changes': [{
                    'value': {
                        'metadata': {'phone_number_id': '99887766'},
                        'statuses': [{
                            'id': 'wamid.initial.guest1',
                            'status': 'sent',
                            'timestamp': str(int(self.now.timestamp()) - 30),
                        }],
                    }
                }]
            }],
        }).encode('utf-8')
        stale_sig = _sign_meta_payload(stale_body, 'hmac-app-secret')
        stale_req = self.factory.post(
            '/api/public/webhooks/whatsapp/',
            stale_body,
            content_type='application/json',
            HTTP_X_HUB_SIGNATURE_256=stale_sig,
        )
        with patch('invitations.tasks.process_whatsapp_webhook_task.apply_async') as mock_async:
            from invitations.tasks import process_whatsapp_webhook_task
            mock_async.side_effect = lambda args, queue=None: process_whatsapp_webhook_task(*args)
            WhatsAppPublicWebhookView.as_view()(stale_req)
        outbox.refresh_from_db()
        self.assertEqual(outbox.status, InvitationDeliveryStatus.DELIVERED)

        # Single resend uses QR_SESSION_CARD when confirmed inside active 24h window
        with self.captureOnCommitCallbacks(execute=True):
            resend_req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/guests/{self.guest1.id}/resend/',
                {},
                format='json',
            )
            force_authenticate(resend_req, user=self.organizer)
            resend_resp = ResendGuestInvitationView.as_view()(
                resend_req, event_id=self.event.id, event_guest_id=self.guest1.id
            )
        self.assertEqual(resend_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resend_resp.data['message_kind'], InvitationMessageKind.QR_SESSION_CARD)

    @override_settings(CELERY_TASK_ALWAYS_EAGER=True, DEBUG=False)
    def test_sandbox_simulator_stats_and_retry_classification(self):
        # Delivery stats & messaging config endpoints
        cfg_req = self.factory.get('/api/invitations/messaging-config/')
        force_authenticate(cfg_req, user=self.organizer)
        cfg_resp = TenantMessagingConfigView.as_view()(cfg_req)
        self.assertEqual(cfg_resp.status_code, status.HTTP_200_OK)
        self.assertTrue(cfg_resp.data['is_placeholder'])

        # Simulate webhook decline on guest2 (no QR session card queued!)
        with self.captureOnCommitCallbacks(execute=True):
            sim_req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/simulate-webhook/',
                {'event_guest_id': self.guest2.id, 'action': 'decline'},
                format='json',
            )
            force_authenticate(sim_req, user=self.organizer)
            sim_resp = SimulateWebhookView.as_view()(sim_req, event_id=self.event.id)
        self.assertEqual(sim_resp.status_code, status.HTTP_200_OK)
        self.guest2.refresh_from_db()
        self.assertEqual(self.guest2.rsvp_status, RSVPStatus.DECLINED)
        self.assertFalse(
            InvitationOutbox.objects.filter(
                event_guest=self.guest2, message_kind=InvitationMessageKind.QR_SESSION_CARD
            ).exists()
        )

        stats_req = self.factory.get(f'/api/invitations/events/{self.event.id}/delivery-stats/')
        force_authenticate(stats_req, user=self.organizer)
        stats_resp = EventDeliveryStatsView.as_view()(stats_req, event_id=self.event.id)
        self.assertEqual(stats_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(stats_resp.data['summary']['declined'], 1)

        # Invalid phone permanent failure stops immediately without retry
        bad_guest = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Bad Phone',
            snapshot_phone='not-a-phone',
        )
        bad_outbox = InvitationOutbox.objects.create(
            event=self.event,
            event_guest=bad_guest,
            recipient_phone='not-a-phone',
            idempotency_key=f'bad:{uuid.uuid4().hex}',
        )
        res_status = process_outbox_item(str(bad_outbox.id), connection.schema_name)
        self.assertEqual(res_status, InvitationDeliveryStatus.FAILED)
        bad_outbox.refresh_from_db()
        self.assertEqual(bad_outbox.error_code, 'invalid_phone')
        bad_guest.refresh_from_db()
        self.assertEqual(bad_guest.whatsapp_status, WhatsAppStatus.FAILED)

        # Switch to live provider blocks simulator when DEBUG=False
        TenantMessagingSettings.objects.create(
            provider='whatsapp_cloud',
            phone_number_id='123456',
            template_name='marasam_invitation_rsvp',
            template_lang='ar',
        )
        with override_settings(WHATSAPP_ACCESS_TOKEN='live-token', WHATSAPP_ALLOW_PLACEHOLDER_FALLBACK=False):
            blocked_req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/simulate-webhook/',
                {'event_guest_id': self.guest2.id, 'action': 'confirm'},
                format='json',
            )
            force_authenticate(blocked_req, user=self.organizer)
            blocked_resp = SimulateWebhookView.as_view()(blocked_req, event_id=self.event.id)
            self.assertEqual(blocked_resp.status_code, status.HTTP_403_FORBIDDEN)
