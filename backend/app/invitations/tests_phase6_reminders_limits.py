import uuid
from datetime import datetime, time as dt_time, timedelta, timezone as dt_timezone
from unittest.mock import patch
from zoneinfo import ZoneInfo

from django.contrib.auth import get_user_model
from django.test import override_settings
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.utils import schema_context
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import AccessMode, Event, EventGuest, EventPass, EventStatus, RSVPStatus, Table, Venue, WhatsAppStatus
from events.views import EventViewSet
from guests.models import Guest as DirectoryGuest
from guests.views import GuestViewSet
from invitations.messaging_service import (
    DailyCapExceededError,
    apply_webhook_events,
    create_or_launch_campaign,
    enqueue_single_guest_resend,
    evaluate_messaging_readiness,
    process_outbox_item,
)
from invitations.models import (
    CampaignStatus,
    DailyMessagingUsage,
    InvitationCampaign,
    InvitationCardAsset,
    InvitationDeliveryStatus,
    InvitationMessageKind,
    InvitationOutbox,
    TenantMessagingSettings,
    WebhookInboxEvent,
)
from invitations.reminders import (
    build_reminder_message_params,
    compute_send_delay_seconds,
    select_day_before_reminder_candidates,
    select_no_reply_reminder_candidates,
)
from invitations.tasks import (
    cleanup_expired_assets_for_current_schema,
    cleanup_old_webhook_logs_task,
    dispatch_day_before_reminders_task,
    purge_expired_tombstones_task,
)
from invitations.views import EventCampaignListCreateView, SimulateWebhookView
from integrations.adapters.whatsapp_cloud.webhook_parser import parse_meta_webhook_payload
from sync.models import ChangeLog
from sync.service import record_change
from tenants.admin_views import AdminWhatsAppMonitoringView, AdminWhatsAppTenantSettingsView
from tenants.models import MessagingDeliveryIndex, PlatformAuditLog

User = get_user_model()
TRIPOLI_TZ = ZoneInfo('Africa/Tripoli')


class Phase6RemindersLimitsTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.organizer = User.objects.create_user(
            username='p6_org',
            password='pw',
            role='organizer',
        )
        self.admin_user = User.objects.create_user(
            username='p6_admin',
            password='pw',
            role='admin',
            is_superuser=True,
            is_staff=True,
        )
        self.venue = Venue.objects.create(
            name='Al-Waha Hall',
            city='Tripoli',
            capacity=400,
            latitude=32.8872,
            longitude=13.1913,
        )
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Tripoli Annual Forum',
            date=timezone.now() + timedelta(hours=24),
            venue=self.venue,
            access_mode=AccessMode.PERSONAL_INVITES,
            status=EventStatus.UPCOMING,
            send_window_start=dt_time(9, 0),
            send_window_end=dt_time(22, 0),
            send_timezone='Africa/Tripoli',
            invitation_config={'template_id': 'royal_navy'},
        )
        self.table7 = Table.objects.create(event=self.event, table_number='7', capacity=10)

    def test_quiet_hours_calculation_and_worker_requeue(self):
        # 11:30 Tripoli -> inside window (0 delay)
        noon_tripoli = datetime(2026, 12, 1, 11, 30, tzinfo=TRIPOLI_TZ)
        delay, next_dt = compute_send_delay_seconds(self.event, now=noon_tripoli)
        self.assertEqual(delay, 0)
        self.assertIsNone(next_dt)

        # 23:15 Tripoli -> deferred to 09:00 next morning
        late_tripoli = datetime(2026, 12, 1, 23, 15, tzinfo=TRIPOLI_TZ)
        delay_late, next_late = compute_send_delay_seconds(self.event, now=late_tripoli)
        self.assertGreater(delay_late, 34000)
        self.assertEqual(next_late.astimezone(TRIPOLI_TZ).hour, 9)
        self.assertEqual(next_late.astimezone(TRIPOLI_TZ).day, 2)

        # Worker processing at 23:15 Tripoli re-queues instead of sending immediately
        g = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Quiet Guest',
            snapshot_phone='+218910000001',
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        outbox = InvitationOutbox.objects.create(
            event=self.event,
            event_guest=g,
            message_kind=InvitationMessageKind.RSVP_TEMPLATE,
            recipient_phone=g.snapshot_phone,
            template_name='marasam_invitation_rsvp',
            status=InvitationDeliveryStatus.QUEUED,
        )
        with patch('invitations.reminders.timezone.now', return_value=late_tripoli), \
             patch('invitations.messaging_service._schedule_outbox_delivery') as mock_sched, \
             self.captureOnCommitCallbacks(execute=True):
            res = process_outbox_item(str(outbox.id), self.tenant.schema_name)
        self.assertEqual(res, 'deferred_quiet_hours')
        outbox.refresh_from_db()
        self.assertEqual(outbox.status, InvitationDeliveryStatus.QUEUED)
        self.assertEqual(outbox.attempts, 0)
        mock_sched.assert_called_once()

    @override_settings(WHATSAPP_ENFORCE_QUIET_HOURS=False)
    def test_reminder_candidates_params_and_day_before_beat(self):
        # Pending 4 days ago -> eligible for reminder_no_reply
        g_pending_old = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Old Pending',
            snapshot_phone='+218910000011',
            rsvp_status=RSVPStatus.PENDING,
            whatsapp_status=WhatsAppStatus.SENT,
            whatsapp_sent_at=timezone.now() - timedelta(days=4),
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        # Confirmed with table -> eligible for reminder_day_before
        g_confirmed = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Confirmed VIP',
            snapshot_phone='+218910000012',
            rsvp_status=RSVPStatus.CONFIRMED,
            table=self.table7,
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        # Opted-out -> excluded from BOTH reminder queries
        g_optout = EventGuest.objects.create(
            event=self.event,
            snapshot_name='OptOut Guest',
            snapshot_phone='+218910000013',
            rsvp_status=RSVPStatus.PENDING,
            whatsapp_sent_at=timezone.now() - timedelta(days=5),
            do_not_message=True,
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )

        no_reply_ids = list(select_no_reply_reminder_candidates(self.event, after_days=3).values_list('id', flat=True))
        self.assertEqual(no_reply_ids, [g_pending_old.id])
        self.assertNotIn(g_optout.id, no_reply_ids)

        day_before_ids = list(select_day_before_reminder_candidates(self.event).values_list('id', flat=True))
        self.assertEqual(day_before_ids, [g_confirmed.id])

        params, preview, meta = build_reminder_message_params(
            self.event, g_confirmed, kind=InvitationMessageKind.REMINDER_DAY_BEFORE, lang='ar'
        )
        self.assertIn('7', preview)
        self.assertIn('http', meta['map_url'])
        self.assertEqual(meta['table_number'], '7')
        self.assertTrue(len(params) >= 4)

        daytime_utc = datetime(2026, 12, 1, 10, 0, tzinfo=dt_timezone.utc)
        self.event.date = daytime_utc + timedelta(hours=24)
        self.event.save(update_fields=['date'])

        # Beat task dispatches day-before reminder once
        with patch('invitations.tasks.timezone.now', return_value=daytime_utc), \
             patch('invitations.reminders.timezone.now', return_value=daytime_utc), \
             patch('invitations.messaging_service.timezone.now', return_value=daytime_utc), \
             patch('invitations.messaging_service._schedule_outbox_delivery'):
            launched = dispatch_day_before_reminders_task()
        self.assertEqual(launched, 1)
        self.assertTrue(
            InvitationCampaign.objects.filter(
                event=self.event,
                campaign_kind=InvitationMessageKind.REMINDER_DAY_BEFORE,
            ).exists()
        )
        # Second Beat run does not duplicate campaign
        with patch('invitations.tasks.timezone.now', return_value=daytime_utc + timedelta(hours=1)), \
             patch('invitations.reminders.timezone.now', return_value=daytime_utc + timedelta(hours=1)), \
             patch('invitations.messaging_service.timezone.now', return_value=daytime_utc + timedelta(hours=1)), \
             patch('invitations.messaging_service._schedule_outbox_delivery'):
            launched_again = dispatch_day_before_reminders_task()
        self.assertEqual(launched_again, 0)

    @override_settings(WHATSAPP_ENFORCE_QUIET_HOURS=False)
    def test_daily_unique_recipient_cap_block_and_defer(self):
        TenantMessagingSettings.objects.create(provider='placeholder', daily_recipient_cap=2, messaging_tier='TIER_250')
        guests = [
            EventGuest.objects.create(
                event=self.event,
                snapshot_name=f'Cap Guest {i}',
                snapshot_phone=f'+21891111110{i}',
                qr_token=uuid.uuid4(),
                rsvp_token=uuid.uuid4(),
            )
            for i in range(3)
        ]

        # Strict block (`defer_over_cap=False`) returns 429
        req = self.factory.post(
            f'/api/invitations/events/{self.event.id}/campaigns/',
            {
                'action_mode': 'send_now',
                'filter': 'unsent',
                'consent_accepted': True,
                'defer_over_cap': False,
            },
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            resp = EventCampaignListCreateView.as_view()(req, event_id=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
        self.assertEqual(resp.data['code'], 'daily_recipient_cap_reached')

        # Auto-defer (`defer_over_cap=True`) sends 2 today & creates tomorrow SCHEDULED campaign for 3rd
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            res = create_or_launch_campaign(
                event=self.event,
                user=self.organizer,
                action_mode='send_now',
                filter_mode='unsent',
                consent_accepted=True,
                defer_over_cap=True,
            )
        self.assertEqual(res['queued_count'], 2)
        self.assertEqual(res['deferred_count'], 1)
        self.assertIsNotNone(res['deferred_campaign_id'])
        self.assertEqual(DailyMessagingUsage.objects.count(), 2)

        # Resending to an already-counted phone today succeeds without consuming another unique slot
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            resend_env = enqueue_single_guest_resend(event=self.event, event_guest=guests[0], user=self.organizer)
        self.assertEqual(resend_env['queued_count'], 1)
        self.assertEqual(DailyMessagingUsage.objects.count(), 2)

    @override_settings(WHATSAPP_ENFORCE_QUIET_HOURS=False)
    def test_error_rate_spike_triggers_audit_log_and_admin_telemetry(self):
        g = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Spike Guest',
            snapshot_phone='+218912222222',
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        # Seed 8 sent + 2 failed outbox items (20% error rate across 10 samples >= 15%)
        for i in range(8):
            InvitationOutbox.objects.create(
                event=self.event,
                event_guest=g,
                recipient_phone=g.snapshot_phone,
                idempotency_key=f'spike-ok-{i}',
                status=InvitationDeliveryStatus.DELIVERED,
            )
        InvitationOutbox.objects.create(
            event=self.event,
            event_guest=g,
            recipient_phone=g.snapshot_phone,
            idempotency_key='spike-fail-0',
            status=InvitationDeliveryStatus.FAILED,
        )
        failing_item = InvitationOutbox.objects.create(
            event=self.event,
            event_guest=g,
            recipient_phone=g.snapshot_phone,
            idempotency_key='spike-fail-1',
            provider_message_id='wamid.spike.fail',
            status=InvitationDeliveryStatus.SENT,
        )
        events = parse_meta_webhook_payload({
            'event_id': 'ev-spike-1',
            'type': 'delivery_status',
            'provider_message_id': 'wamid.spike.fail',
            'status': 'failed',
            'error_code': '131026',
            'error_message': 'Undeliverable',
        })
        apply_webhook_events(events, schema_name=self.tenant.schema_name)

        t_settings = TenantMessagingSettings.objects.first()
        self.assertIsNotNone(t_settings)
        self.assertIsNotNone(t_settings.last_spike_alert_at)
        self.assertIn(t_settings.quality_rating, ('YELLOW', 'RED'))
        with schema_context('public'):
            self.assertTrue(
                PlatformAuditLog.objects.filter(
                    action='whatsapp_error_spike',
                    target_id=self.tenant.schema_name,
                ).exists()
            )

        # Admin telemetry returns tier_limits, per_tenant, and recent_alerts
        admin_req = self.factory.get('/api/public/admin/communication/whatsapp/')
        force_authenticate(admin_req, user=self.admin_user)
        with schema_context('public'):
            mon_resp = AdminWhatsAppMonitoringView.as_view()(admin_req)
        self.assertEqual(mon_resp.status_code, status.HTTP_200_OK)
        self.assertIn('tier_limits', mon_resp.data)
        self.assertIn('per_tenant', mon_resp.data)
        self.assertGreaterEqual(len(mon_resp.data['recent_alerts']), 1)

        # Admin can patch tenant cap & quality rating
        patch_req = self.factory.patch(
            f'/api/public/admin/communication/whatsapp/tenants/{self.tenant.schema_name}/',
            {'daily_recipient_cap': 1000, 'messaging_tier': 'TIER_1K'},
            format='json',
        )
        force_authenticate(patch_req, user=self.admin_user)
        with schema_context('public'):
            patch_resp = AdminWhatsAppTenantSettingsView.as_view()(patch_req, schema_name=self.tenant.schema_name)
        self.assertEqual(patch_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(patch_resp.data['daily_recipient_cap'], 1000)

    def test_opt_out_via_webhook_and_directory_propagation(self):
        dir_g = DirectoryGuest.objects.create(
            name='Stop Guest',
            phone='+218913333333',
            created_by=self.organizer,
        )
        eg = EventGuest.objects.create(
            event=self.event,
            guest=dir_g,
            snapshot_name='Stop Guest',
            snapshot_phone='+218913333333',
            whatsapp_status=WhatsAppStatus.QUEUED,
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        queued_out = InvitationOutbox.objects.create(
            event=self.event,
            event_guest=eg,
            recipient_phone=eg.snapshot_phone,
            status=InvitationDeliveryStatus.QUEUED,
        )

        # 1. Arabic STOP webhook triggers opt-out across EventGuest, DirectoryGuest, and queued outbox
        stop_events = parse_meta_webhook_payload({
            'entry': [
                {
                    'changes': [
                        {
                            'value': {
                                'metadata': {'phone_number_id': ''},
                                'messages': [
                                    {
                                        'id': 'wamid.stop.1',
                                        'from': '218913333333',
                                        'timestamp': str(int(timezone.now().timestamp())),
                                        'type': 'text',
                                        'text': {'body': 'إيقاف'},
                                    }
                                ],
                            }
                        }
                    ]
                }
            ]
        })
        self.assertEqual(stop_events[0].event_type, 'opt_out')
        apply_webhook_events(stop_events, schema_name=self.tenant.schema_name)

        eg.refresh_from_db()
        dir_g.refresh_from_db()
        queued_out.refresh_from_db()
        self.assertTrue(eg.do_not_message)
        self.assertTrue(dir_g.do_not_message)
        self.assertEqual(queued_out.status, InvitationDeliveryStatus.CANCELLED)
        self.assertEqual(queued_out.error_code, 'opted_out')

        # Readiness reports opted_out and resend raises ValueError
        readiness = evaluate_messaging_readiness(self.event)
        self.assertEqual(readiness['counts']['opted_out'], 1)
        with self.assertRaises(ValueError):
            enqueue_single_guest_resend(event=self.event, event_guest=eg, user=self.organizer)

        # 2. Directory Guest PATCH toggles do_not_message back off & propagates to active EventGuest
        dir_view = GuestViewSet.as_view({'patch': 'partial_update'})
        req = self.factory.patch(
            f'/api/directory/guests/{dir_g.id}/',
            {'do_not_message': False},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = dir_view(req, pk=dir_g.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        eg.refresh_from_db()
        self.assertFalse(eg.do_not_message)

    @override_settings(WHATSAPP_ENFORCE_QUIET_HOURS=False)
    def test_event_cancel_cascades_campaigns_and_lifecycle_cleanup(self):
        g = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Cancel Guest',
            snapshot_phone='+218914444444',
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            res = create_or_launch_campaign(
                event=self.event,
                user=self.organizer,
                action_mode='send_now',
                filter_mode='unsent',
                consent_accepted=True,
            )
        camp_id = res['campaign']['id']

        # Cancel event via EventViewSet.cancel -> cascades to campaign & queued outbox & guests
        cancel_view = EventViewSet.as_view({'post': 'cancel'})
        req = self.factory.post(f'/api/events/{self.event.id}/cancel/', {'reason': 'Postponed'}, format='json')
        force_authenticate(req, user=self.organizer)
        resp = cancel_view(req, pk=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        camp = InvitationCampaign.objects.get(id=camp_id)
        self.assertEqual(camp.status, CampaignStatus.CANCELLED)
        g.refresh_from_db()
        self.assertEqual(g.whatsapp_status, WhatsAppStatus.NOT_SENT)
        self.assertTrue(
            InvitationOutbox.objects.filter(campaign=camp, status=InvitationDeliveryStatus.CANCELLED).exists()
        )

        # Retention cleanup deletes old assets, old webhook logs, and old tombstones
        old_event = Event.objects.create(
            organizer=self.organizer,
            title='Old Finished',
            date=timezone.now() - timedelta(days=45),
            ends_at=timezone.now() - timedelta(days=45),
            venue=self.venue,
            access_mode=AccessMode.EVENT_PASS,
            status=EventStatus.FINISHED,
        )
        old_pass = EventPass.objects.create(event=old_event, label='Old Pass', quota=50)
        InvitationCardAsset.objects.create(
            event=old_event,
            event_pass=old_pass,
            config_hash='h' * 64,
            file_path='invitations/cards/nonexistent_old.png',
        )
        old_inbox = WebhookInboxEvent.objects.create(
            provider_event_id='old-ev-1',
            provider_name='placeholder',
            event_type='delivery_status',
            processed=True,
        )
        WebhookInboxEvent.objects.filter(id=old_inbox.id).update(created_at=timezone.now() - timedelta(days=45))
        record_change(entity='event_guests', object_id=99999, op=ChangeLog.Operation.DELETE, version=1)
        ChangeLog.objects.filter(entity='event_guests', object_id=99999).update(
            created_at=timezone.now() - timedelta(days=45)
        )

        self.assertEqual(cleanup_expired_assets_for_current_schema(retention_days=30), 1)
        self.assertGreaterEqual(cleanup_old_webhook_logs_task(retention_days=30), 1)
        self.assertGreaterEqual(purge_expired_tombstones_task(retention_days=30), 1)

        # Event pre_delete cleans MessagingDeliveryIndex in public schema
        draft_ev = Event.objects.create(
            organizer=self.organizer,
            title='Draft Cleanup',
            date=timezone.now() + timedelta(days=3),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )
        draft_g = EventGuest.objects.create(
            event=draft_ev,
            snapshot_name='Draft G',
            snapshot_phone='+218915555555',
            qr_token=uuid.uuid4(),
            rsvp_token=uuid.uuid4(),
        )
        draft_out = InvitationOutbox.objects.create(
            event=draft_ev,
            event_guest=draft_g,
            recipient_phone=draft_g.snapshot_phone,
        )
        with schema_context('public'):
            MessagingDeliveryIndex.objects.create(
                provider_message_id='wamid.draft.del',
                schema_name=self.tenant.schema_name,
                outbox_id=draft_out.id,
                event_guest_id=draft_g.id,
            )
        with self.captureOnCommitCallbacks(execute=True):
            draft_ev.delete()
        with schema_context('public'):
            self.assertFalse(MessagingDeliveryIndex.objects.filter(provider_message_id='wamid.draft.del').exists())
