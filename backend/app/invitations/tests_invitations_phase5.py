import uuid
from datetime import timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.db import connection
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import (
    AccessMode,
    Event,
    EventGuest,
    EventStatus,
    RSVPSource,
    RSVPStatus,
    Venue,
    WhatsAppStatus,
)
from events.serializers import EventSerializer
from invitations.messaging_service import process_outbox_item
from invitations.models import (
    CampaignStatus,
    InvitationCampaign,
    InvitationDeliveryStatus,
    InvitationOutbox,
)
from invitations.tasks import dispatch_scheduled_campaigns_task
from invitations.views import (
    EventCampaignActionView,
    EventCampaignDetailView,
    EventCampaignListCreateView,
    EventDeliveryStatsView,
    MessagingReadinessView,
    SendEventInvitationsView,
    SimulateWebhookView,
)
from sync.serializers import SyncEventGuestSerializer, SyncEventSerializer

User = get_user_model()


class InvitationsPhase5TestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()
        self.organizer = User.objects.create_user(
            username='p5_org',
            email='p5_org@example.com',
            phone_number='+218910008811',
            password='Password123!',
            role='organizer',
        )
        self.venue = Venue.objects.create(
            name='Dar Al-Salam Hall',
            address='Benghazi Waterfront',
            latitude='32.119400',
            longitude='20.086800',
            capacity=250,
        )
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Marasim Autumn Gala',
            date=self.now + timedelta(days=5),
            ends_at=self.now + timedelta(days=5, hours=4),
            venue=self.venue,
            venue_name='Dar Al-Salam Hall',
            status=EventStatus.UPCOMING,
            access_mode=AccessMode.PERSONAL_INVITES,
            invitation_config={
                'template_id': 'wedding_royal_arch',
                'palette_id': 'ivory_gold',
                'fields': {'headline': 'دعوة خاصة'},
                'message_lang': 'ar',
            },
        )
        self.guest_unsent = EventGuest.objects.create(
            event=self.event,
            name='Salma Omar',
            snapshot_phone='+218911112233',
            rsvp_status=RSVPStatus.PENDING,
            whatsapp_status=WhatsAppStatus.NOT_SENT,
        )
        self.guest_confirmed = EventGuest.objects.create(
            event=self.event,
            name='Tariq Ali',
            snapshot_phone='+218912223344',
            rsvp_status=RSVPStatus.CONFIRMED,
            whatsapp_status=WhatsAppStatus.DELIVERED,
        )
        self.guest_failed = EventGuest.objects.create(
            event=self.event,
            name='Huda Salem',
            snapshot_phone='+218913334455',
            rsvp_status=RSVPStatus.PENDING,
            whatsapp_status=WhatsAppStatus.FAILED,
            whatsapp_error='Recipient unavailable',
        )

    def test_messaging_readiness_checklist_and_no_phones_gate(self):
        view = MessagingReadinessView.as_view()
        req = self.factory.get(f'/api/invitations/messaging/readiness/?event_id={self.event.id}')
        force_authenticate(req, user=self.organizer)
        resp = view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertTrue(resp.data['ready'])
        self.assertTrue(resp.data['is_placeholder'])
        self.assertGreater(resp.data['pacing_seconds_per_message'], 0)
        self.assertEqual(resp.data['counts']['total_guests'], 3)
        self.assertEqual(resp.data['counts']['unsent'], 1)
        self.assertEqual(resp.data['counts']['no_reply'], 2)
        self.assertEqual(resp.data['counts']['failed'], 1)
        self.assertEqual(len(resp.data['checks']), 4)

        empty_event = Event.objects.create(
            organizer=self.organizer,
            title='Empty Event',
            date=self.now + timedelta(days=6),
            access_mode=AccessMode.PERSONAL_INVITES,
        )
        req2 = self.factory.get(f'/api/invitations/messaging/readiness/?event_id={empty_event.id}')
        force_authenticate(req2, user=self.organizer)
        resp2 = view(req2)
        self.assertEqual(resp2.status_code, status.HTTP_200_OK)
        self.assertFalse(resp2.data['ready'])

    def test_campaign_consent_schedule_draft_pause_resume_cancel(self):
        list_create_view = EventCampaignListCreateView.as_view()
        detail_view = EventCampaignDetailView.as_view()
        pause_view = EventCampaignActionView.as_view(action_type='pause')
        resume_view = EventCampaignActionView.as_view(action_type='resume')
        cancel_view = EventCampaignActionView.as_view(action_type='cancel')

        # 1. send_now requires consent_accepted
        req = self.factory.post(
            f'/api/invitations/events/{self.event.id}/campaigns/',
            {'action_mode': 'send_now', 'filter': 'unsent', 'consent_accepted': False},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = list_create_view(req, event_id=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

        # 2. schedule requires scheduled_at
        req = self.factory.post(
            f'/api/invitations/events/{self.event.id}/campaigns/',
            {'action_mode': 'schedule', 'filter': 'unsent', 'consent_accepted': True},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = list_create_view(req, event_id=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

        # 3. draft succeeds cleanly
        req = self.factory.post(
            f'/api/invitations/events/{self.event.id}/campaigns/',
            {'action_mode': 'draft', 'filter': 'unsent', 'name': 'Wave 1 Draft'},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = list_create_view(req, event_id=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        self.assertEqual(resp.data['campaign']['status'], CampaignStatus.DRAFT)
        self.assertEqual(resp.data['queued_count'], 0)

        # 4. send_now launches campaign, creates outbox item, pauses, resumes, and cancels
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/campaigns/',
                {
                    'action_mode': 'send_now',
                    'filter': 'unsent',
                    'consent_accepted': True,
                    'name': 'Main Blast',
                },
                format='json',
                HTTP_IDEMPOTENCY_KEY=str(uuid.uuid4()),
            )
            force_authenticate(req, user=self.organizer)
            resp = list_create_view(req, event_id=self.event.id)
            self.assertEqual(resp.status_code, status.HTTP_200_OK)
            campaign_id = resp.data['campaign']['id']
            self.assertEqual(resp.data['campaign']['status'], CampaignStatus.SENDING)
            self.assertEqual(resp.data['queued_count'], 1)

        self.guest_unsent.refresh_from_db()
        self.assertEqual(self.guest_unsent.whatsapp_status, WhatsAppStatus.QUEUED)

        # Pause
        req = self.factory.post(f'/api/invitations/events/{self.event.id}/campaigns/{campaign_id}/pause/', {}, format='json')
        force_authenticate(req, user=self.organizer)
        resp = pause_view(req, event_id=self.event.id, campaign_id=campaign_id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['campaign']['status'], CampaignStatus.PAUSED)

        # Resume
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            req = self.factory.post(f'/api/invitations/events/{self.event.id}/campaigns/{campaign_id}/resume/', {}, format='json')
            force_authenticate(req, user=self.organizer)
            resp = resume_view(req, event_id=self.event.id, campaign_id=campaign_id)
            self.assertEqual(resp.status_code, status.HTTP_200_OK)
            self.assertEqual(resp.data['campaign']['status'], CampaignStatus.SENDING)

        # Cancel reverts queued guest to not_sent & marks outbox cancelled
        req = self.factory.post(f'/api/invitations/events/{self.event.id}/campaigns/{campaign_id}/cancel/', {}, format='json')
        force_authenticate(req, user=self.organizer)
        resp = cancel_view(req, event_id=self.event.id, campaign_id=campaign_id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['campaign']['status'], CampaignStatus.CANCELLED)

        self.guest_unsent.refresh_from_db()
        self.assertEqual(self.guest_unsent.whatsapp_status, WhatsAppStatus.NOT_SENT)
        self.assertEqual(
            InvitationOutbox.objects.filter(campaign_id=campaign_id, status=InvitationDeliveryStatus.CANCELLED).count(),
            1,
        )

        # GET detail returns serialized campaign
        req = self.factory.get(f'/api/invitations/events/{self.event.id}/campaigns/{campaign_id}/')
        force_authenticate(req, user=self.organizer)
        resp = detail_view(req, event_id=self.event.id, campaign_id=campaign_id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['status'], CampaignStatus.CANCELLED)

    def test_scheduled_campaign_beat_dispatcher(self):
        campaign = InvitationCampaign.objects.create(
            event=self.event,
            name='Scheduled Blast',
            target_filter='unsent',
            status=CampaignStatus.SCHEDULED,
            scheduled_at=self.now - timedelta(minutes=2),
            consent_accepted=True,
            total_targets=1,
            created_by=self.organizer,
        )
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            result = dispatch_scheduled_campaigns_task()

        campaign.refresh_from_db()
        self.assertGreaterEqual(result, 1)
        self.assertEqual(campaign.status, CampaignStatus.SENDING)
        self.assertEqual(campaign.queued_count, 1)

    def test_filter_no_reply_and_read_timestamps_rsvp_source_and_fcm_notify(self):
        send_view = SendEventInvitationsView.as_view()
        req = self.factory.post(
            f'/api/invitations/events/{self.event.id}/send/',
            {'filter': 'no_reply'},
            format='json',
            HTTP_IDEMPOTENCY_KEY=str(uuid.uuid4()),
        )
        force_authenticate(req, user=self.organizer)
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            resp = send_view(req, event_id=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        # guest_unsent + guest_failed have RSVPStatus.PENDING; guest_confirmed is excluded
        self.assertEqual(resp.data['queued_count'], 2)

        # Launch a single-guest campaign and process outbox -> check completion FCM notification
        self.guest_unsent.whatsapp_status = WhatsAppStatus.NOT_SENT
        self.guest_unsent.save(update_fields=['whatsapp_status'])
        list_create_view = EventCampaignListCreateView.as_view()
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/campaigns/',
                {
                    'action_mode': 'send_now',
                    'guest_ids': [self.guest_unsent.id],
                    'consent_accepted': True,
                    'name': 'Solo Push Check',
                },
                format='json',
                HTTP_IDEMPOTENCY_KEY=str(uuid.uuid4()),
            )
            force_authenticate(req, user=self.organizer)
            resp = list_create_view(req, event_id=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        camp_id = resp.data['campaign']['id']
        outbox_row = InvitationOutbox.objects.filter(campaign_id=camp_id).first()
        self.assertIsNotNone(outbox_row)

        with patch('notifications.services.notify') as mock_notify:
            res = process_outbox_item(str(outbox_row.id), schema_name=connection.schema_name)
            self.assertEqual(res, 'sent')
            camp = InvitationCampaign.objects.get(id=camp_id)
            self.assertEqual(camp.status, CampaignStatus.COMPLETED)
            self.assertTrue(mock_notify.called)
            self.assertEqual(mock_notify.call_args.args[0], 'invitation_campaign_completed')

        # Simulate read + confirm via SimulateWebhookView -> verify timestamps, rsvp_source & serializer fields
        sim_view = SimulateWebhookView.as_view()
        for action in ('read', 'confirm'):
            req = self.factory.post(
                f'/api/invitations/events/{self.event.id}/simulate-webhook/',
                {'event_guest_id': self.guest_unsent.id, 'action': action},
                format='json',
            )
            force_authenticate(req, user=self.organizer)
            with patch('invitations.messaging_service._schedule_outbox_delivery'):
                sim_resp = sim_view(req, event_id=self.event.id)
            self.assertEqual(sim_resp.status_code, status.HTTP_200_OK)

        self.guest_unsent.refresh_from_db()
        self.assertEqual(self.guest_unsent.whatsapp_status, WhatsAppStatus.READ)
        self.assertIsNotNone(self.guest_unsent.whatsapp_sent_at)
        self.assertIsNotNone(self.guest_unsent.whatsapp_delivered_at)
        self.assertIsNotNone(self.guest_unsent.whatsapp_read_at)
        self.assertEqual(self.guest_unsent.rsvp_status, RSVPStatus.CONFIRMED)
        self.assertEqual(self.guest_unsent.rsvp_source, RSVPSource.WHATSAPP)

        # Delivery stats view includes read count
        stats_view = EventDeliveryStatsView.as_view()
        req = self.factory.get(f'/api/invitations/events/{self.event.id}/delivery-stats/')
        force_authenticate(req, user=self.organizer)
        stats_resp = stats_view(req, event_id=self.event.id)
        self.assertEqual(stats_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(stats_resp.data['summary']['read'], 1)

        # Serializers expose sent count and delivery timestamp fields
        ev_data = EventSerializer(self.event).data
        sync_ev_data = SyncEventSerializer(self.event).data
        self.assertIn('sent', ev_data['guest_summary'])
        self.assertIn('sent', sync_ev_data['guest_summary'])
        sync_guest_data = SyncEventGuestSerializer(self.guest_unsent).data
        self.assertEqual(sync_guest_data['rsvp_source'], RSVPSource.WHATSAPP)
        self.assertIsNotNone(sync_guest_data['whatsapp_read_at'])
        self.assertIsNotNone(sync_guest_data['whatsapp_delivered_at'])
