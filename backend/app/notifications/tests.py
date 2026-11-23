from unittest.mock import patch, MagicMock
from datetime import timedelta
from django.contrib.auth import get_user_model
from django_tenants.test.cases import TenantTestCase
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from accounts.models import User
from events.models import Event, Venue, EventStatus, RSVPStatus
from sync.models import ChangeLog, SyncSequence
from sync.views import BootstrapSyncView, ChangesSyncView

from notifications.models import Device, Notification, NotificationPreference
from notifications.types import NotificationCategory, NotificationPriority
from notifications.providers.base import NotificationProvider, MulticastResult
from notifications.providers.noop import NoopNotificationProvider
from notifications.services import notify
from notifications.tasks import (
    deliver_notifications_task,
    rsvp_digest_periodic_task,
    cleanup_old_notifications_task,
)
from notifications.views import (
    DeviceRegistrationView,
    DeviceUnregisterView,
    MarkReadView,
    MarkAllReadView,
    NotificationPreferenceView,
)

UserModel = get_user_model()


class NotificationBaseTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.organizer = UserModel.objects.create_user(
            username='org_user',
            email='org@example.com',
            role=User.Role.ORGANIZER,
            password='password123',
        )
        self.staff1 = UserModel.objects.create_user(
            username='staff_1',
            email='staff1@example.com',
            role=User.Role.STAFF,
            password='password123',
        )
        self.staff2 = UserModel.objects.create_user(
            username='staff_2',
            email='staff2@example.com',
            role=User.Role.STAFF,
            password='password123',
        )
        self.venue = Venue.objects.create(
            name='Grand Hall',
            city='Tripoli',
            address='Main St',
            capacity=200,
        )
        self.event = Event.objects.create(
            title='Tech Gala',
            organizer=self.organizer,
            venue=self.venue,
            date=timezone.now() + timedelta(days=2),
            ends_at=timezone.now() + timedelta(days=2, hours=4),
            status=EventStatus.UPCOMING,
        )


class DeviceRegistrationTestCase(NotificationBaseTestCase):
    def test_register_device_token(self):
        request = self.factory.post(
            '/api/notifications/devices/',
            {
                'token': 'fcm_token_12345',
                'platform': 'android',
                'locale': 'ar',
                'app_version': '1.0.0',
            },
            format='json',
        )
        force_authenticate(request, user=self.staff1)
        response = DeviceRegistrationView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('data', response.data)
        self.assertEqual(response.data['data']['token'], 'fcm_token_12345')

        device = Device.objects.get(token='fcm_token_12345')
        self.assertEqual(device.user, self.staff1)
        self.assertEqual(device.platform, 'android')

    def test_reassign_token_to_new_user(self):
        # Register on staff1
        Device.register_or_reassign(
            user=self.staff1,
            token='shared_token_abc',
            platform='android',
        )
        device = Device.objects.get(token='shared_token_abc')
        self.assertEqual(device.user, self.staff1)
        self.assertEqual(device.version, 1)

        # Login as staff2 and register same token
        request = self.factory.post(
            '/api/notifications/devices/',
            {
                'token': 'shared_token_abc',
                'platform': 'android',
                'locale': 'en',
            },
            format='json',
        )
        force_authenticate(request, user=self.staff2)
        response = DeviceRegistrationView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        device.refresh_from_db()
        self.assertEqual(device.user, self.staff2)
        self.assertEqual(device.locale, 'en')
        self.assertEqual(device.version, 2)

    def test_unregister_device_token(self):
        Device.objects.create(user=self.staff1, token='token_to_remove')
        self.assertTrue(Device.objects.filter(token='token_to_remove').exists())

        request = self.factory.post(
            '/api/notifications/devices/unregister/',
            {'token': 'token_to_remove'},
            format='json',
        )
        force_authenticate(request, user=self.staff1)
        response = DeviceUnregisterView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(Device.objects.filter(token='token_to_remove').exists())


class NotificationPreferencesTestCase(NotificationBaseTestCase):
    def test_get_preferences_returns_all_categories(self):
        request = self.factory.get('/api/notifications/preferences/')
        force_authenticate(request, user=self.organizer)
        response = NotificationPreferenceView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.data['data']
        categories = [p['category'] for p in data]
        self.assertIn(NotificationCategory.EVENTS, categories)
        self.assertIn(NotificationCategory.GUESTS, categories)
        self.assertIn(NotificationCategory.GATE, categories)

    def test_critical_categories_cannot_be_disabled(self):
        request = self.factory.patch(
            '/api/notifications/preferences/',
            {'category': NotificationCategory.EVENTS, 'enabled': False},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = NotificationPreferenceView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data.get('code'), 'category_immutable')

    def test_mutable_category_can_be_disabled(self):
        request = self.factory.patch(
            '/api/notifications/preferences/',
            {'category': NotificationCategory.GUESTS, 'enabled': False},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = NotificationPreferenceView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        pref = NotificationPreference.objects.get(user=self.organizer, category=NotificationCategory.GUESTS)
        self.assertFalse(pref.enabled)

    def test_notify_respects_preferences_for_mutable_and_ignores_for_critical(self):
        # Mute guests
        NotificationPreference.objects.create(
            user=self.organizer,
            category=NotificationCategory.GUESTS,
            enabled=False,
        )

        # rsvp_digest is in GUESTS (mutable) -> muted
        created = notify(
            notification_type='rsvp_digest',
            recipients=self.organizer,
            params={'confirmed_count': 5, 'declined_count': 1},
            event=self.event,
        )
        self.assertEqual(len(created), 0)

        # staff_assigned is in GATE (critical) -> delivered even if preference exists
        NotificationPreference.objects.create(
            user=self.staff1,
            category=NotificationCategory.GATE,
            enabled=False,
        )
        created_critical = notify(
            notification_type='staff_assigned',
            recipients=self.staff1,
            event=self.event,
        )
        self.assertEqual(len(created_critical), 1)


class NotificationServiceAndDedupeTestCase(NotificationBaseTestCase):
    def test_notify_creates_inbox_and_changelog(self):
        initial_cl_count = ChangeLog.objects.filter(entity='notifications').count()

        created = notify(
            notification_type='event_cancelled',
            recipients=[self.staff1, self.staff2],
            event=self.event,
            params={'reason': 'Bad weather'},
        )
        self.assertEqual(len(created), 2)
        self.assertEqual(Notification.objects.filter(type='event_cancelled').count(), 2)

        # Verify ChangeLog recorded
        new_cl_count = ChangeLog.objects.filter(entity='notifications').count()
        self.assertEqual(new_cl_count, initial_cl_count + 2)

    def test_notify_dedupes_identical_notifications_within_window(self):
        first = notify(
            notification_type='staff_assigned',
            recipients=self.staff1,
            event=self.event,
        )
        self.assertEqual(len(first), 1)

        # Immediate second call is deduped
        second = notify(
            notification_type='staff_assigned',
            recipients=self.staff1,
            event=self.event,
        )
        self.assertEqual(len(second), 0)


class DeliveryTaskAndChunkingTestCase(NotificationBaseTestCase):
    @patch('notifications.tasks.get_notification_provider')
    def test_deliver_task_sends_to_devices_and_prunes_unregistered(self, mock_get_provider):
        mock_provider = MagicMock(spec=NotificationProvider)
        mock_provider.send_multicast.return_value = MulticastResult(
            success_count=1,
            failure_count=1,
            unregistered_tokens=['dead_token_999'],
        )
        mock_get_provider.return_value = mock_provider

        Device.objects.create(user=self.staff1, token='live_token_111')
        Device.objects.create(user=self.staff1, token='dead_token_999')

        notif = Notification.objects.create(
            recipient=self.staff1,
            type='staff_assigned',
            event=self.event,
        )

        deliver_notifications_task(
            notification_ids=[notif.id],
            schema_name=self.tenant.schema_name,
        )

        mock_provider.send_multicast.assert_called_once()
        # Verify stale token was pruned
        self.assertFalse(Device.objects.filter(token='dead_token_999').exists())
        self.assertTrue(Device.objects.filter(token='live_token_111').exists())

    def test_noop_provider_runs_cleanly(self):
        noop = NoopNotificationProvider()
        spec = MagicMock()
        spec.name = 'test_spec'
        spec.is_data_only = False
        res = noop.send_multicast(
            tokens=['tok1', 'tok2'],
            spec=spec,
            params={'event_id': 1},
        )
        self.assertEqual(res.success_count, 2)
        self.assertEqual(res.failure_count, 0)


class SyncIntegrationTestCase(NotificationBaseTestCase):
    def test_sync_bootstrap_and_changes_scope_strictly_to_recipient(self):
        # Create notifications for organizer, staff1, and staff2
        n_org = Notification.objects.create(recipient=self.organizer, type='rsvp_digest', event=self.event)
        n_staff1 = Notification.objects.create(recipient=self.staff1, type='staff_assigned', event=self.event)
        n_staff2 = Notification.objects.create(recipient=self.staff2, type='staff_assigned', event=self.event)

        # 1. Staff 1 bootstrap
        req_staff1 = self.factory.get('/api/sync/bootstrap/')
        force_authenticate(req_staff1, user=self.staff1)
        resp_staff1 = BootstrapSyncView.as_view()(req_staff1)
        self.assertEqual(resp_staff1.status_code, status.HTTP_200_OK)
        staff1_notifs = resp_staff1.data['data'].get('notifications', [])
        staff1_ids = [n['id'] for n in staff1_notifs]
        self.assertIn(n_staff1.id, staff1_ids)
        self.assertNotIn(n_org.id, staff1_ids)
        self.assertNotIn(n_staff2.id, staff1_ids)

        # 2. Organizer bootstrap
        req_org = self.factory.get('/api/sync/bootstrap/')
        force_authenticate(req_org, user=self.organizer)
        resp_org = BootstrapSyncView.as_view()(req_org)
        org_notifs = resp_org.data['data'].get('notifications', [])
        org_ids = [n['id'] for n in org_notifs]
        self.assertIn(n_org.id, org_ids)
        self.assertNotIn(n_staff1.id, org_ids)

        # 3. Delta changes scoping
        cursor = get_current_cursor() - 3
        if cursor < 0:
            cursor = 0
        req_changes = self.factory.get(f'/api/sync/changes/?since={cursor}')
        force_authenticate(req_changes, user=self.staff2)
        resp_changes = ChangesSyncView.as_view()(req_changes)
        self.assertEqual(resp_changes.status_code, status.HTTP_200_OK)
        delta_notifs = resp_changes.data.get('changes', {}).get('notifications', [])
        delta_ids = [n['id'] for n in delta_notifs]
        self.assertNotIn(n_staff1.id, delta_ids)
        self.assertNotIn(n_org.id, delta_ids)


class BulkMarkReadTestCase(NotificationBaseTestCase):
    def test_bulk_mark_read_single_request(self):
        n1 = Notification.objects.create(recipient=self.staff1, type='staff_assigned', is_read=False)
        n2 = Notification.objects.create(recipient=self.staff1, type='event_updated', is_read=False)
        n_other = Notification.objects.create(recipient=self.staff2, type='staff_assigned', is_read=False)

        request = self.factory.post(
            '/api/notifications/mark-read/',
            {'ids': [n1.id, n2.id, n_other.id]},
            format='json',
        )
        force_authenticate(request, user=self.staff1)
        response = MarkReadView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.data['data']
        self.assertEqual(data['updated_count'], 2)
        self.assertEqual(set(data['updated_ids']), {n1.id, n2.id})

        n1.refresh_from_db()
        n2.refresh_from_db()
        n_other.refresh_from_db()
        self.assertTrue(n1.is_read)
        self.assertTrue(n2.is_read)
        self.assertFalse(n_other.is_read)

    def test_mark_all_read(self):
        Notification.objects.create(recipient=self.staff1, type='staff_assigned', is_read=False)
        Notification.objects.create(recipient=self.staff1, type='event_updated', is_read=False)

        request = self.factory.post('/api/notifications/mark-all-read/', {}, format='json')
        force_authenticate(request, user=self.staff1)
        response = MarkAllReadView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['data']['updated_count'], 2)
        self.assertEqual(Notification.objects.filter(recipient=self.staff1, is_read=False).count(), 0)


class TestSendEndpointTestCase(NotificationBaseTestCase):
    def test_test_send_endpoint_success(self):
        from notifications.views import TestSendNotificationView
        Device.objects.create(user=self.staff1, token='test_device_token_xyz')

        request = self.factory.post(
            '/api/notifications/test-send/',
            {
                'recipient_id': self.staff1.id,
                'type': 'staff_assigned',
                'event_title': 'Annual Gala',
            },
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = TestSendNotificationView.as_view()(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['success'])
        self.assertEqual(response.data['registered_devices_count'], 1)
        self.assertEqual(response.data['target_user']['id'], self.staff1.id)
        self.assertIsNotNone(response.data['inbox_notification_id'])


class OneDeviceTopologyTestCase(NotificationBaseTestCase):
    def test_single_active_device_prunes_prior_tokens(self):
        """Registering a new token for the user must prune older device tokens (1:1 active device)."""
        d1 = Device.register_or_reassign(
            user=self.staff1,
            token='token_device_phone_1',
            platform='android',
        )
        self.assertEqual(Device.objects.filter(user=self.staff1).count(), 1)
        self.assertEqual(Device.objects.filter(user=self.staff1).first().token, 'token_device_phone_1')

        # Register a second token for the same user
        d2 = Device.register_or_reassign(
            user=self.staff1,
            token='token_device_phone_2',
            platform='android',
        )
        self.assertEqual(Device.objects.filter(user=self.staff1).count(), 1)
        self.assertEqual(Device.objects.filter(user=self.staff1).first().token, 'token_device_phone_2')
        self.assertFalse(Device.objects.filter(token='token_device_phone_1').exists())

    def test_device_reassignment_on_user_switch(self):
        """When User B logs in on User A's phone, the token is reassigned to User B and removed from User A."""
        Device.register_or_reassign(
            user=self.staff1,
            token='shared_phone_fcm_token_999',
            platform='android',
        )
        self.assertEqual(Device.objects.filter(token='shared_phone_fcm_token_999').first().user, self.staff1)

        # Staff 2 logs in on the same phone
        Device.register_or_reassign(
            user=self.staff2,
            token='shared_phone_fcm_token_999',
            platform='android',
        )
        # Token must now belong strictly to Staff 2
        self.assertEqual(Device.objects.filter(token='shared_phone_fcm_token_999').first().user, self.staff2)
        # Staff 1 now has 0 devices
        self.assertEqual(Device.objects.filter(user=self.staff1).count(), 0)


class LiveUpdateScopesAndDoctorTestCase(NotificationBaseTestCase):
    def test_refresh_scopes_generation(self):
        from notifications.types import get_notification_spec
        spec_staff = get_notification_spec('staff_assigned')
        scopes_staff = spec_staff.get_refresh_scopes({'event_id': 55})
        self.assertIn('notifications', scopes_staff)
        self.assertIn('events', scopes_staff)
        self.assertIn('staff', scopes_staff)
        self.assertIn('event:55', scopes_staff)

        spec_event = get_notification_spec('event_updated')
        scopes_event = spec_event.get_refresh_scopes({'event_id': 77})
        self.assertIn('notifications', scopes_event)
        self.assertIn('events', scopes_event)
        self.assertIn('dashboard', scopes_event)
        self.assertIn('event:77', scopes_event)

        spec_custom = get_notification_spec('system_alert')
        scopes_custom = spec_custom.get_refresh_scopes({'refresh': 'custom_scope_a, custom_scope_b'})
        self.assertEqual(scopes_custom, ['custom_scope_a', 'custom_scope_b'])

    def test_notifications_doctor_management_command_skip_send(self):
        from io import StringIO
        from django.core.management import call_command
        out = StringIO()
        Device.register_or_reassign(user=self.staff1, token='doc_test_token_123', platform='android')

        # Run doctor command with --skip-send in test tenant
        call_command(
            'notifications_doctor',
            tenant=self.tenant.schema_name,
            user=self.staff1.username,
            skip_send=True,
            stdout=out,
        )
        output = out.getvalue()
        self.assertIn('Notifications Doctor', output)
        self.assertIn('[1/5]', output)
        self.assertIn('[2/5]', output)
        self.assertIn('[3/5]', output)
        self.assertIn('[4/5]', output)
        self.assertIn('[5/5]', output)
        self.assertIn('[SKIP] Live send skipped', output)


class TransactionalOutboxAndAsyncPushTestCase(NotificationBaseTestCase):
    """
    Test suite for the Asynchronous, Resilient & Offline-Tolerant Transactional Outbox
    FCM push architecture (Celery + RabbitMQ + NotificationDelivery).
    """

    def setUp(self):
        super().setUp()
        from tenants.models import UserDirectory
        from notifications.models import NotificationDelivery, DeliveryStatus

        self.device = Device.register_or_reassign(
            user=self.staff1,
            token='outbox_test_token_abc',
            platform='android',
            locale='ar',
        )

        # Ensure tenant is active for sweeper tasks
        self.tenant.is_active = True
        self.tenant.save()

        # Ensure directory entry exists in public schema
        self.user_dir, _ = UserDirectory.objects.get_or_create(
            username=self.staff1.username,
            tenant=self.tenant,
            defaults={'role': 'staff', 'email': 'staff1@test.com'},
        )

        self.admin_user = UserModel.objects.create_superuser(
            username='platform_superadmin',
            email='admin@platform.com',
            password='AdminPassword123!',
            role=User.Role.ADMIN,
        )

    @patch('notifications.tasks.send_push_notification.delay')
    def test_admin_test_endpoint_returns_202_accepted_and_creates_outbox_row(self, mock_task):
        from tenants.admin_views import AdminFCMSendTestView
        from notifications.models import NotificationDelivery, DeliveryStatus

        view = AdminFCMSendTestView.as_view()
        req = self.factory.post(
            '/api/public/admin/communication/fcm/send/',
            {
                'user_directory_id': self.user_dir.id,
                'type': 'staff_assigned',
                'event_title': 'Annual Gala',
            },
            format='json',
        )
        force_authenticate(req, user=self.admin_user)
        response = view(req)

        self.assertEqual(response.status_code, status.HTTP_202_ACCEPTED)
        self.assertTrue(response.data['success'])
        self.assertIsNotNone(response.data['delivery_id'])
        self.assertEqual(response.data['status'], 'queued')

        # Verify delivery row created in tenant schema
        delivery = NotificationDelivery.objects.filter(id=response.data['delivery_id']).first()
        self.assertIsNotNone(delivery)
        self.assertEqual(delivery.status, DeliveryStatus.QUEUED)
        self.assertEqual(delivery.device_token, 'outbox_test_token_abc')
        self.assertEqual(delivery.attempts, 0)
        self.assertIn('Annual Gala', delivery.body)

    @patch('notifications.tasks.get_push_provider')
    def test_send_push_notification_transient_failure_retries_with_backoff(self, mock_get_provider):
        from notifications.tasks import send_push_notification
        from notifications.providers.push_base import SendResult
        from notifications.models import NotificationDelivery, DeliveryStatus
        from celery.exceptions import Retry

        mock_provider = MagicMock()
        mock_provider.send.return_value = SendResult(
            success=False,
            error_code='UNAVAILABLE',
            error_message='FCM backend temporarily unavailable',
            is_transient=True,
        )
        mock_get_provider.return_value = mock_provider

        delivery = NotificationDelivery.objects.create(
            tenant_slug=str(self.tenant.slug),
            schema_name=self.tenant.schema_name,
            recipient=self.staff1,
            device_token=self.device.token,
            notification_type='staff_assigned',
            title='Test Title',
            body='Test Body',
            status=DeliveryStatus.QUEUED,
            expires_at=timezone.now() + timedelta(hours=24),
            idempotency_key='test:transient:1',
        )

        with self.assertRaises(Retry):
            send_push_notification(str(delivery.id), self.tenant.schema_name)

        delivery.refresh_from_db()
        self.assertEqual(delivery.status, DeliveryStatus.RETRYING)
        self.assertEqual(delivery.attempts, 1)
        self.assertEqual(delivery.last_error_code, 'UNAVAILABLE')
        self.assertIsNotNone(delivery.next_retry_at)

    @patch('notifications.tasks.get_push_provider')
    def test_send_push_notification_permanent_error_deactivates_token(self, mock_get_provider):
        from notifications.tasks import send_push_notification
        from notifications.providers.push_base import SendResult
        from notifications.models import NotificationDelivery, DeliveryStatus

        mock_provider = MagicMock()
        mock_provider.send.return_value = SendResult(
            success=False,
            error_code='UNREGISTERED',
            error_message='Device token has been unregistered from FCM',
            is_transient=False,
            should_deactivate_token=True,
        )
        mock_get_provider.return_value = mock_provider

        delivery = NotificationDelivery.objects.create(
            tenant_slug=str(self.tenant.slug),
            schema_name=self.tenant.schema_name,
            recipient=self.staff1,
            device_token=self.device.token,
            notification_type='staff_assigned',
            title='Test Title',
            body='Test Body',
            status=DeliveryStatus.QUEUED,
            expires_at=timezone.now() + timedelta(hours=24),
            idempotency_key='test:permanent:1',
        )

        send_push_notification(str(delivery.id), self.tenant.schema_name)

        delivery.refresh_from_db()
        self.assertEqual(delivery.status, DeliveryStatus.FAILED)
        self.assertEqual(delivery.last_error_code, 'UNREGISTERED')
        self.assertEqual(delivery.attempts, 1)

        # Device token must be deleted from database
        self.assertFalse(Device.objects.filter(token=self.device.token).exists())

    @patch('notifications.tasks.get_push_provider')
    def test_send_push_notification_expired_marks_expired_without_sending(self, mock_get_provider):
        from notifications.tasks import send_push_notification
        from notifications.models import NotificationDelivery, DeliveryStatus

        mock_provider = MagicMock()
        mock_get_provider.return_value = mock_provider

        delivery = NotificationDelivery.objects.create(
            tenant_slug=str(self.tenant.slug),
            schema_name=self.tenant.schema_name,
            recipient=self.staff1,
            device_token=self.device.token,
            notification_type='staff_assigned',
            status=DeliveryStatus.QUEUED,
            expires_at=timezone.now() - timedelta(minutes=10),
            idempotency_key='test:expired:1',
        )

        send_push_notification(str(delivery.id), self.tenant.schema_name)

        delivery.refresh_from_db()
        self.assertEqual(delivery.status, DeliveryStatus.EXPIRED)
        mock_provider.send.assert_not_called()

    @patch('notifications.tasks.get_push_provider')
    def test_send_push_notification_idempotency_exits_if_already_sent(self, mock_get_provider):
        from notifications.tasks import send_push_notification
        from notifications.models import NotificationDelivery, DeliveryStatus

        mock_provider = MagicMock()
        mock_get_provider.return_value = mock_provider

        delivery = NotificationDelivery.objects.create(
            tenant_slug=str(self.tenant.slug),
            schema_name=self.tenant.schema_name,
            recipient=self.staff1,
            device_token=self.device.token,
            notification_type='staff_assigned',
            status=DeliveryStatus.SENT,
            provider_message_id='msg_already_delivered_123',
            expires_at=timezone.now() + timedelta(hours=24),
            idempotency_key='test:idempotent:1',
        )

        send_push_notification(str(delivery.id), self.tenant.schema_name)

        delivery.refresh_from_db()
        self.assertEqual(delivery.status, DeliveryStatus.SENT)
        self.assertEqual(delivery.provider_message_id, 'msg_already_delivered_123')
        mock_provider.send.assert_not_called()

    @patch('notifications.tasks.send_push_notification.delay')
    def test_sweeper_task_reenqueues_stale_retrying_deliveries(self, mock_task_delay):
        from notifications.tasks import sweep_stuck_deliveries_task
        from notifications.models import NotificationDelivery, DeliveryStatus

        # Stale delivery whose next_retry_at has passed
        delivery = NotificationDelivery.objects.create(
            tenant_slug=str(self.tenant.slug),
            schema_name=self.tenant.schema_name,
            recipient=self.staff1,
            device_token=self.device.token,
            notification_type='staff_assigned',
            status=DeliveryStatus.RETRYING,
            attempts=1,
            next_retry_at=timezone.now() - timedelta(minutes=5),
            expires_at=timezone.now() + timedelta(hours=24),
            idempotency_key='test:sweep:1',
        )

        sweep_stuck_deliveries_task()

        delivery.refresh_from_db()
        self.assertEqual(delivery.status, DeliveryStatus.QUEUED)
        mock_task_delay.assert_called_with(str(delivery.id), self.tenant.schema_name)

    def test_delivery_status_and_manual_retry_endpoints(self):
        from tenants.admin_views import AdminFCMDeliveryStatusView, AdminFCMDeliveryRetryView
        from notifications.models import NotificationDelivery, DeliveryStatus

        delivery = NotificationDelivery.objects.create(
            tenant_slug=str(self.tenant.slug),
            schema_name=self.tenant.schema_name,
            recipient=self.staff1,
            device_token=self.device.token,
            notification_type='staff_assigned',
            status=DeliveryStatus.FAILED,
            attempts=5,
            last_error_code='MAX_RETRIES_EXCEEDED',
            last_error_message='FCM timeout',
            expires_at=timezone.now() + timedelta(hours=24),
            idempotency_key='test:endpoints:1',
        )

        # 1. Status View
        status_view = AdminFCMDeliveryStatusView.as_view()
        status_req = self.factory.get(
            f'/api/public/admin/communication/fcm/deliveries/{delivery.id}/?schema_name={self.tenant.schema_name}',
        )
        force_authenticate(status_req, user=self.admin_user)
        status_resp = status_view(status_req, delivery_id=str(delivery.id))

        self.assertEqual(status_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(status_resp.data['status'], 'failed')
        self.assertEqual(status_resp.data['attempts'], 5)
        self.assertEqual(status_resp.data['last_error_code'], 'MAX_RETRIES_EXCEEDED')

        # 2. Retry View
        retry_view = AdminFCMDeliveryRetryView.as_view()
        retry_req = self.factory.post(
            f'/api/public/admin/communication/fcm/deliveries/{delivery.id}/retry/?schema_name={self.tenant.schema_name}',
        )
        force_authenticate(retry_req, user=self.admin_user)
        retry_resp = retry_view(retry_req, delivery_id=str(delivery.id))

        self.assertEqual(retry_resp.status_code, status.HTTP_200_OK)
        self.assertTrue(retry_resp.data['success'])

        delivery.refresh_from_db()
        self.assertEqual(delivery.status, DeliveryStatus.QUEUED)
        self.assertEqual(delivery.attempts, 0)
        self.assertEqual(delivery.last_error_code, '')



def get_current_cursor():
    from sync.service import get_current_cursor as gcc
    return gcc()
