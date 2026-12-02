import hashlib
import hmac
import json
import logging
import uuid
from datetime import timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.test import override_settings
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.utils import schema_context
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import AccessMode, Event, EventGuest, EventPass, EventStatus, Venue
from integrations.redaction import SensitiveDataFilter, redact_secrets
from invitations.views import (
    EventGuestCardView,
    EventPassCardView,
    GuestCardRateThrottle,
    MessagingReadinessView,
    WhatsAppPublicWebhookView,
)
from sync.serializers import SyncEventSerializer
from tenants.models import Client, Domain, MessagingDeliveryIndex, TenantMessagingEndpoint

User = get_user_model()


def _sign_meta(raw: bytes, secret: str) -> str:
    return 'sha256=' + hmac.new(secret.encode('utf-8'), raw, hashlib.sha256).hexdigest()


class Phase6SecurityTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.organizer = User.objects.create_user(
            username='sec_org',
            password='pw',
            role='organizer',
        )
        self.staff = User.objects.create_user(
            username='sec_staff',
            password='pw',
            role='staff',
            created_by=self.organizer,
        )
        self.venue = Venue.objects.create(name='Palace', city='Tripoli', capacity=500)
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Security Gala',
            date=timezone.now() + timedelta(days=5),
            venue=self.venue,
            access_mode=AccessMode.PERSONAL_INVITES,
            status=EventStatus.UPCOMING,
            invitation_config={'template_id': 'royal_navy', 'custom_message': 'Secret host note'},
        )
        self.guest = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Salma Sec',
            snapshot_phone='+218912345678',
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )

    @override_settings(
        WHATSAPP_PROVIDER='whatsapp_cloud',
        WHATSAPP_ALLOW_PLACEHOLDER_FALLBACK=False,
        WHATSAPP_PHONE_NUMBER_ID='pn_sec_1',
        WHATSAPP_ACCESS_TOKEN='EAAG_SECRET_TOKEN_XYZ',
        WHATSAPP_APP_SECRET='super_secret_hmac_key',
        WHATSAPP_WEBHOOK_REPLAY_WINDOW_SECONDS=300,
    )
    def test_webhook_rejects_bad_signature_and_stale_replay_timestamp(self):
        with schema_context('public'):
            TenantMessagingEndpoint.objects.create(
                tenant=self.tenant,
                phone_number_id='pn_sec_1',
                provider='whatsapp_cloud',
                is_active=True,
            )

        stale_ts = int((timezone.now() - timedelta(minutes=15)).timestamp())
        payload_dict = {
            'entry': [
                {
                    'changes': [
                        {
                            'value': {
                                'metadata': {'phone_number_id': 'pn_sec_1'},
                                'messages': [
                                    {
                                        'id': 'wamid.stale.1',
                                        'from': '218912345678',
                                        'timestamp': str(stale_ts),
                                        'type': 'text',
                                        'text': {'body': 'accept'},
                                    }
                                ],
                            }
                        }
                    ]
                }
            ]
        }
        raw = json.dumps(payload_dict).encode('utf-8')
        view = WhatsAppPublicWebhookView.as_view()

        # 1. Bad signature -> 403
        req_bad_sig = self.factory.post(
            '/api/public/webhooks/whatsapp/',
            data=raw,
            content_type='application/json',
            HTTP_X_HUB_SIGNATURE_256='sha256=deadbeef',
        )
        with schema_context('public'):
            resp_bad = view(req_bad_sig)
        self.assertEqual(resp_bad.status_code, status.HTTP_403_FORBIDDEN)

        # 2. Valid signature but outside 300s replay window -> 403
        req_stale = self.factory.post(
            '/api/public/webhooks/whatsapp/',
            data=raw,
            content_type='application/json',
            HTTP_X_HUB_SIGNATURE_256=_sign_meta(raw, 'super_secret_hmac_key'),
        )
        with schema_context('public'):
            resp_stale = view(req_stale)
        self.assertEqual(resp_stale.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('replay', resp_stale.data['detail'].lower())

        # 3. Valid signature and fresh timestamp -> 202
        fresh_ts = int(timezone.now().timestamp())
        payload_dict['entry'][0]['changes'][0]['value']['messages'][0]['timestamp'] = str(fresh_ts)
        fresh_raw = json.dumps(payload_dict).encode('utf-8')
        req_ok = self.factory.post(
            '/api/public/webhooks/whatsapp/',
            data=fresh_raw,
            content_type='application/json',
            HTTP_X_HUB_SIGNATURE_256=_sign_meta(fresh_raw, 'super_secret_hmac_key'),
        )
        with patch('invitations.tasks.process_whatsapp_webhook_task.apply_async') as mock_async, schema_context('public'):
            resp_ok = view(req_ok)
        self.assertEqual(resp_ok.status_code, status.HTTP_202_ACCEPTED)
        mock_async.assert_called_once()

    def test_sensitive_data_filter_redacts_secrets_and_phone_pii(self):
        flt = SensitiveDataFilter()
        record = logging.LogRecord(
            name='invitations',
            level=logging.INFO,
            pathname=__file__,
            lineno=1,
            msg='Auth=Bearer EAA1234567890SECRETTOKEN to=%s app_secret=%s',
            args=('+218912345678', 'my_secret_999'),
            exc_info=None,
        )
        flt.filter(record)
        formatted = record.getMessage()
        self.assertNotIn('EAA1234567890SECRETTOKEN', formatted)
        self.assertNotIn('+218912345678', formatted)
        self.assertIn('[REDACTED]', formatted)

        cleaned = redact_secrets(
            {
                'access_token': 'EAA_TOP_SECRET',
                'phone': '+218912345678',
                'qr_token': str(self.guest.qr_token),
            }
        )
        self.assertEqual(cleaned['access_token'], '[REDACTED]')
        self.assertNotIn('218912', cleaned['phone'])
        self.assertEqual(cleaned['qr_token'], str(self.guest.qr_token))

    def test_staff_blocked_from_invitations_and_sync_strips_config(self):
        # Staff -> 403 on readiness & guest card endpoints
        readiness_req = self.factory.get(f'/api/invitations/messaging/readiness/?event_id={self.event.id}')
        force_authenticate(readiness_req, user=self.staff)
        self.assertEqual(MessagingReadinessView.as_view()(readiness_req).status_code, status.HTTP_403_FORBIDDEN)

        card_req = self.factory.get(f'/api/invitations/events/{self.event.id}/guest-cards/{self.guest.id}/')
        force_authenticate(card_req, user=self.staff)
        self.assertEqual(
            EventGuestCardView.as_view()(card_req, event_id=self.event.id, event_guest_id=self.guest.id).status_code,
            status.HTTP_403_FORBIDDEN,
        )

        # Card views have GuestCardRateThrottle enabled
        self.assertIn(GuestCardRateThrottle, EventPassCardView.throttle_classes)
        self.assertIn(GuestCardRateThrottle, EventGuestCardView.throttle_classes)

        # Sync serializer strips invitation_config for staff, preserves for organizer
        staff_data = SyncEventSerializer(self.event, context={'user': self.staff}).data
        org_data = SyncEventSerializer(self.event, context={'user': self.organizer}).data
        self.assertEqual(staff_data['invitation_config'], {})
        self.assertEqual(org_data['invitation_config']['template_id'], 'royal_navy')

    def test_event_pass_mode_contains_zero_guest_pii(self):
        pass_event = Event.objects.create(
            organizer=self.organizer,
            title='Public Pass Event',
            date=timezone.now() + timedelta(days=2),
            venue=self.venue,
            access_mode=AccessMode.EVENT_PASS,
            status=EventStatus.UPCOMING,
        )
        ev_pass = EventPass.objects.create(
            event=pass_event,
            label='Host Only',
            quota=100,
        )
        req = self.factory.get(f'/api/invitations/events/{pass_event.id}/pass-card/?pass_id={ev_pass.id}')
        force_authenticate(req, user=self.organizer)
        resp = EventPassCardView.as_view()(req, event_id=pass_event.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp['Content-Type'], 'image/png')
        self.assertEqual(EventGuest.objects.filter(event=pass_event).count(), 0)

    def test_cross_tenant_messaging_isolation(self):
        # Create second tenant schema (auto_create_schema=True) & verify DeliveryIndex lookup isolates schemas
        with schema_context('public'):
            Client.objects.filter(schema_name='tenant_sec_b').delete()
            t2 = Client(schema_name='tenant_sec_b', name='Tenant B')
            t2.auto_create_schema = True
            t2.save()
            Domain.objects.create(domain='sec-b.localhost', tenant=t2, is_primary=True)
            MessagingDeliveryIndex.objects.create(
                provider_message_id='wamid.cross.b',
                schema_name='tenant_sec_b',
                outbox_id=uuid.uuid4(),
                event_guest_id=999,
            )

        try:
            with schema_context('tenant_sec_b'):
                self.assertFalse(Event.objects.filter(id=self.event.id, title='Security Gala').exists())
            with schema_context('public'):
                idx = MessagingDeliveryIndex.objects.get(provider_message_id='wamid.cross.b')
                self.assertEqual(idx.schema_name, 'tenant_sec_b')
                self.assertNotEqual(idx.schema_name, self.tenant.schema_name)
        finally:
            with schema_context('public'):
                MessagingDeliveryIndex.objects.filter(provider_message_id='wamid.cross.b').delete()
                Client.objects.filter(schema_name='tenant_sec_b').delete()
