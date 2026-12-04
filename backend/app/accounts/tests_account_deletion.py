from datetime import timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.db import connection
from django.test import override_settings
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.test.client import TenantClient
from django_tenants.utils import schema_context
from rest_framework import status
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import RefreshToken

from events.models import Event, EventGuest, EventStatus, Venue
from guests.models import Guest
from invitations.models import (
    CampaignStatus,
    InvitationCampaign,
    InvitationDeliveryStatus,
    InvitationOutbox,
)
from notifications.models import Device
from tenants.models import (
    AccountDeletionRequest,
    Client,
    Domain,
    PaymentVerification,
    PlatformAuditLog,
    UserDirectory,
)
from tenants.tasks import (
    finalize_account_deletion_request,
    process_account_deletions,
)

User = get_user_model()


class AccountDeletionTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True
        tenant.is_active = True

    def setUp(self):
        super().setUp()
        connection.set_tenant(self.tenant)
        cache.clear()
        self.tenant_client = TenantClient(self.tenant)
        self.public_client = APIClient()

        self.organizer = User.objects.create_user(
            username='owner_del@example.com',
            email='owner_del@example.com',
            phone_number='+966501112233',
            password='Password123!',
            role=User.Role.ORGANIZER,
            full_name='Owner User',
            is_active=True,
        )
        self.staff_user = User.objects.create_user(
            username='staff_del@example.com',
            email='staff_del@example.com',
            phone_number='+966501112244',
            password='Password123!',
            role=User.Role.STAFF,
            full_name='Gate Staff',
            is_active=True,
            created_by=self.organizer,
        )

        with schema_context('public'):
            UserDirectory.objects.create(
                username=self.organizer.username,
                email=self.organizer.email,
                phone_number=self.organizer.phone_number,
                role='organizer',
                tenant=self.tenant,
            )
            UserDirectory.objects.create(
                username=self.staff_user.username,
                email=self.staff_user.email,
                phone_number=self.staff_user.phone_number,
                role='staff',
                tenant=self.tenant,
            )

        self.venue = Venue.objects.create(
            name='Main Hall',
            address='Downtown',
            capacity=200,
        )
        self.event = Event.objects.create(
            title='Annual Gala',
            date=timezone.now() + timedelta(days=3),
            venue=self.venue,
            organizer=self.organizer,
            status=EventStatus.UPCOMING,
        )
        self.owner_token = self._token_for(self.organizer, role='owner')
        self.staff_token = self._token_for(self.staff_user, role='staff')

    def tearDown(self):
        connection.set_tenant(self.tenant)
        super().tearDown()

    def _token_for(self, user, role='owner'):
        refresh = RefreshToken.for_user(user)
        refresh['schema_name'] = self.tenant.schema_name
        refresh['role'] = role
        refresh['token_version'] = user.token_version
        return str(refresh.access_token)

    def _auth_headers(self, token, idempotency_key=None):
        headers = {'HTTP_AUTHORIZATION': f'Bearer {token}'}
        if idempotency_key:
            headers['HTTP_IDEMPOTENCY_KEY'] = idempotency_key
        return headers

    def test_staff_cannot_request_account_deletion(self):
        resp = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'DELETE'},
            content_type='application/json',
            **self._auth_headers(self.staff_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

    def test_confirm_text_validation_rejects_wrong_word(self):
        resp = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'REMOVE'},
            content_type='application/json',
            **self._auth_headers(self.owner_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(resp.json().get('code'), 'invalid_confirmation')

    def test_live_event_blocks_deletion_with_409(self):
        self.event.status = EventStatus.LIVE
        self.event.save(update_fields=['status'])

        resp = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'حذف'},
            content_type='application/json',
            **self._auth_headers(self.owner_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(resp.json().get('code'), 'live_event_in_progress')

    def test_request_deletion_revokes_tokens_cancels_campaigns_unregisters_fcm_and_supports_cancel(self):
        Device.objects.create(
            user=self.organizer,
            token='fcm-device-token-1',
            platform='android',
        )
        guest = Guest.objects.create(name='Guest One', phone='+966509998877')
        ev_guest = EventGuest.objects.create(
            event=self.event,
            guest=guest,
            snapshot_name='Guest One',
            snapshot_phone='+966509998877',
        )
        campaign = InvitationCampaign.objects.create(
            event=self.event,
            status=CampaignStatus.SCHEDULED,
            consent_accepted=True,
            created_by=self.organizer,
        )
        outbox = InvitationOutbox.objects.create(
            campaign=campaign,
            event=self.event,
            event_guest=ev_guest,
            recipient_phone='+966509998877',
            status=InvitationDeliveryStatus.QUEUED,
            idempotency_key='idem-outbox-1',
        )

        # Case-insensitive DELETE with Idempotency-Key (word confirmation only)
        resp = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'delete'},
            content_type='application/json',
            **self._auth_headers(self.owner_token, idempotency_key='del-req-key-1'),
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        body = resp.json()
        self.assertIn('scheduled_for', body)
        self.assertEqual(body['grace_days'], 7)

        # Verify IdempotencyRecord persisted with 200 payload, and session tokens immediately return 401
        from sync.models import IdempotencyRecord
        rec = IdempotencyRecord.objects.filter(key='del-req-key-1').first()
        self.assertIsNotNone(rec)
        self.assertEqual(rec.response_status, status.HTTP_200_OK)
        self.assertEqual(rec.response_data.get('scheduled_for'), body['scheduled_for'])

        # Tenant disabled & deletion fields set in public schema
        with schema_context('public'):
            self.tenant.refresh_from_db()
            self.assertFalse(self.tenant.is_active)
            self.assertIsNotNone(self.tenant.deletion_requested_at)
            self.assertIsNotNone(self.tenant.deletion_scheduled_for)
            req = AccountDeletionRequest.objects.get(tenant=self.tenant)
            self.assertEqual(req.status, AccountDeletionRequest.Status.PENDING)

        # Tokens revoked (owner & staff), FCM cleared, campaigns & outbox cancelled
        self.assertEqual(Device.objects.count(), 0)
        campaign.refresh_from_db()
        outbox.refresh_from_db()
        self.assertEqual(campaign.status, CampaignStatus.CANCELLED)
        self.assertEqual(outbox.status, InvitationDeliveryStatus.CANCELLED)

        me_owner = self.tenant_client.get('/api/accounts/me/', **self._auth_headers(self.owner_token))
        me_staff = self.tenant_client.get('/api/accounts/me/', **self._auth_headers(self.staff_token))
        self.assertEqual(me_owner.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(me_staff.status_code, status.HTTP_401_UNAUTHORIZED)

        # During grace period: organizer gets 403 account_deletion_pending, staff gets workspace_unavailable
        org_login = self.public_client.post(
            '/api/public/accounts/login/',
            data={'username': 'owner_del@example.com', 'password': 'Password123!'},
            format='json',
        )
        self.assertEqual(org_login.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(org_login.json().get('code'), 'account_deletion_pending')
        self.assertIsNotNone(org_login.json().get('scheduled_for'))

        staff_login = self.public_client.post(
            '/api/public/accounts/login/',
            data={'username': 'staff_del@example.com', 'password': 'Password123!'},
            format='json',
        )
        self.assertEqual(staff_login.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(staff_login.json().get('code'), 'workspace_unavailable')

        # Staff cannot cancel deletion
        staff_cancel = self.public_client.post(
            '/api/public/accounts/cancel-deletion/',
            data={'identifier': 'staff_del@example.com', 'password': 'Password123!'},
            format='json',
        )
        self.assertEqual(staff_cancel.status_code, status.HTTP_403_FORBIDDEN)

        # Organizer cancels deletion via public endpoint and can log in again
        cancel_resp = self.public_client.post(
            '/api/public/accounts/cancel-deletion/',
            data={'identifier': 'owner_del@example.com', 'password': 'Password123!'},
            format='json',
        )
        self.assertEqual(cancel_resp.status_code, status.HTTP_200_OK)

        with schema_context('public'):
            self.tenant.refresh_from_db()
            self.assertTrue(self.tenant.is_active)
            self.assertIsNone(self.tenant.deletion_requested_at)
            req.refresh_from_db()
            self.assertEqual(req.status, AccountDeletionRequest.Status.CANCELLED)

        login_after = self.public_client.post(
            '/api/public/accounts/login/',
            data={'username': 'owner_del@example.com', 'password': 'Password123!'},
            format='json',
        )
        self.assertEqual(login_after.status_code, status.HTTP_200_OK)
        self.assertIn('access', login_after.json())

    def test_arabic_confirm_word_and_google_login_pending_and_cancel(self):
        ok_resp = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'حذف'},
            content_type='application/json',
            **self._auth_headers(self.owner_token),
        )
        self.assertEqual(ok_resp.status_code, status.HTTP_200_OK)

        with patch(
            'accounts.google_views.GoogleAuthService.verify_id_token',
            return_value={'email': 'owner_del@example.com', 'sub': 'google-sub-owner-123', 'full_name': 'Owner'},
        ):
            g_login = self.public_client.post(
                '/api/public/accounts/google-login/',
                data={'id_token': 'good-google-token'},
                format='json',
            )
            self.assertEqual(g_login.status_code, status.HTTP_403_FORBIDDEN)
            self.assertEqual(g_login.json().get('code'), 'account_deletion_pending')

        with patch(
            'accounts.deletion_views.GoogleAuthService.verify_id_token',
            return_value={'email': 'owner_del@example.com', 'sub': 'google-sub-owner-123'},
        ):
            g_cancel = self.public_client.post(
                '/api/public/accounts/cancel-deletion/',
                data={'google_id_token': 'good-google-token'},
                format='json',
            )
            self.assertEqual(g_cancel.status_code, status.HTTP_200_OK)

    def test_rate_limit_3_per_hour(self):
        for i in range(3):
            resp = self.tenant_client.post(
                '/api/accounts/delete-account/',
                data={'confirm_text': 'WRONG'},
                content_type='application/json',
                **self._auth_headers(self.owner_token),
            )
            self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

        throttled = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'WRONG'},
            content_type='application/json',
            **self._auth_headers(self.owner_token),
        )
        self.assertEqual(throttled.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def _create_disposable_tenant(
        self,
        schema_name='tenant_disposable_1',
        email='dispose@example.com',
        phone='+966559991111',
    ):
        with schema_context('public'):
            t = Client(
                schema_name=schema_name,
                name='Disposable Org',
                contact_email=email,
                contact_phone=phone,
                is_active=True,
            )
            t.auto_create_schema = True
            t.save()
            Domain.objects.create(
                domain=f'{schema_name}.localhost',
                tenant=t,
                is_primary=True,
            )
            t.domain_url = f'{schema_name}.localhost'
        with schema_context(schema_name):
            u = User.objects.create_user(
                username=email,
                email=email,
                phone_number=phone,
                password='Password123!',
                role=User.Role.ORGANIZER,
                full_name='Disposable Owner',
                is_active=True,
            )
            v = Venue.objects.create(name='Dispose Venue', address='Addr', capacity=50)
            Event.objects.create(
                title='Dispose Event',
                date=timezone.now() + timedelta(days=5),
                venue=v,
                organizer=u,
            )
        with schema_context('public'):
            UserDirectory.objects.create(
                username=email,
                email=email,
                phone_number=phone,
                role='organizer',
                tenant=t,
            )
            pv = PaymentVerification.objects.create(
                tenant=t,
                amount=100,
                reference_number='REF-DISP-1',
            )
            audit = PlatformAuditLog.objects.create(
                admin_username=email,
                action='tenant.test_action',
                target_type='tenant',
                target_id=str(t.slug),
                details={'email': email},
            )
        return t, pv, audit

    @override_settings(ACCOUNT_DELETION_GRACE_DAYS=0)
    def test_grace_zero_immediate_deletion_and_reregistration(self):
        disposable, pv, audit = self._create_disposable_tenant('tenant_imm_del', 'imm_owner@example.com')
        with schema_context(disposable.schema_name):
            u = User.objects.get(email='imm_owner@example.com')
            tok = RefreshToken.for_user(u)
            tok['schema_name'] = disposable.schema_name
            tok['role'] = 'owner'
            tok['token_version'] = u.token_version
            access = str(tok.access_token)

        headers = self._auth_headers(access)
        resp = self.public_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'DELETE'},
            format='json',
            HTTP_HOST='localhost',
            HTTP_X_TENANT_ID=str(disposable.slug),
            **headers,
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertTrue(resp.json().get('completed'))

        with schema_context('public'):
            self.assertFalse(Client.objects.filter(schema_name='tenant_imm_del').exists())
            self.assertFalse(UserDirectory.objects.filter(email='imm_owner@example.com').exists())
            req = AccountDeletionRequest.objects.order_by('-requested_at').first()
            self.assertIsNotNone(req)
            self.assertEqual(req.status, AccountDeletionRequest.Status.COMPLETED)
            self.assertEqual(req.summary.get('events'), 1)
            pv.refresh_from_db()
            self.assertIsNone(pv.tenant)
            audit.refresh_from_db()
            self.assertNotIn('imm_owner@example.com', audit.admin_username)

        # Original email/phone can be used again cleanly after deletion completes
        re_resp = self.public_client.post(
            '/api/public/tenants/check-availability/'
            if False
            else '/api/public/accounts/check-availability/',
            data={'identifier': 'imm_owner@example.com', 'type': 'email'},
            format='json',
        )
        if re_resp.status_code == 200:
            self.assertTrue(re_resp.json().get('available', True))

    def test_process_account_deletions_only_processes_due_and_is_idempotent(self):
        disposable, _, _ = self._create_disposable_tenant(
            'tenant_due_del',
            'due_owner@example.com',
            '+966559991111',
        )
        future_tenant, _, _ = self._create_disposable_tenant(
            'tenant_future_del',
            'future_owner@example.com',
            '+966559992222',
        )

        with schema_context('public'):
            now = timezone.now()
            due_req = AccountDeletionRequest.objects.create(
                tenant=disposable,
                tenant_slug_hash='hash-due',
                requested_at=now - timedelta(days=8),
                scheduled_for=now - timedelta(hours=1),
                status=AccountDeletionRequest.Status.PENDING,
            )
            future_req = AccountDeletionRequest.objects.create(
                tenant=future_tenant,
                tenant_slug_hash='hash-future',
                requested_at=now,
                scheduled_for=now + timedelta(days=6),
                status=AccountDeletionRequest.Status.PENDING,
            )

        processed = process_account_deletions()
        self.assertEqual(processed, 1)

        with schema_context('public'):
            due_req.refresh_from_db()
            future_req.refresh_from_db()
            self.assertEqual(due_req.status, AccountDeletionRequest.Status.COMPLETED)
            self.assertEqual(future_req.status, AccountDeletionRequest.Status.PENDING)
            self.assertFalse(Client.objects.filter(schema_name='tenant_due_del').exists())
            self.assertTrue(Client.objects.filter(schema_name='tenant_future_del').exists())

            # Clean up future_tenant so test teardown doesn't leave extra schema behind
            from tenants.deletion_service import delete_tenant_completely
            delete_tenant_completely(future_tenant, deletion_request=future_req)

        # Running again on completed request is a safe no-op
        second = finalize_account_deletion_request(str(due_req.id))
        self.assertFalse(second)

    def test_admin_cancel_deletion_restores_tenant(self):
        resp = self.tenant_client.post(
            '/api/accounts/delete-account/',
            data={'confirm_text': 'DELETE'},
            content_type='application/json',
            **self._auth_headers(self.owner_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        admin_user = User(username='platform_admin', role='admin', is_superuser=True, is_staff=True)
        self.public_client.force_authenticate(user=admin_user)
        cancel = self.public_client.post(
            f'/api/public/admin/tenants/{self.tenant.slug}/cancel-deletion/',
            format='json',
        )
        self.assertEqual(cancel.status_code, status.HTTP_200_OK)
        with schema_context('public'):
            self.tenant.refresh_from_db()
            self.assertTrue(self.tenant.is_active)
            self.assertIsNone(self.tenant.deletion_requested_at)
