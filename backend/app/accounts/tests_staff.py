import json
from datetime import timedelta
from django.utils import timezone
from django.contrib.auth import get_user_model
from django_tenants.test.cases import TenantTestCase
from django_tenants.test.client import TenantClient
from rest_framework import status
from rest_framework_simplejwt.tokens import RefreshToken

from events.models import Event, Venue
from tenants.models import UserDirectory
from .models import User
from .staff_service import generate_temporary_password


class StaffManagementTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.client = TenantClient(self.tenant)

        # Create Organizer user
        self.organizer = User.objects.create_user(
            username='organizer@example.com',
            email='organizer@example.com',
            phone_number='+966500000001',
            password='Password123!',
            role=User.Role.ORGANIZER,
            full_name='Master Organizer',
            is_active=True,
        )

        # Generate JWT for Organizer
        refresh = RefreshToken.for_user(self.organizer)
        refresh['schema_name'] = self.tenant.schema_name
        refresh['role'] = 'owner'
        refresh['token_version'] = self.organizer.token_version
        self.organizer_token = str(refresh.access_token)

        # Create Venue & Event
        self.venue = Venue.objects.create(
            name='Grand Ballroom',
            address='King Fahd Road',
            city='Riyadh',
        )
        self.event1 = Event.objects.create(
            organizer=self.organizer,
            venue=self.venue,
            title='Tech Gala 2026',
            date=timezone.now() + timedelta(days=5),
        )
        self.event2 = Event.objects.create(
            organizer=self.organizer,
            venue=self.venue,
            title='Design Summit',
            date=timezone.now() + timedelta(days=10),
        )

    def auth_headers(self, token):
        return {'HTTP_AUTHORIZATION': f'Bearer {token}'}

    def test_temporary_password_generator_properties(self):
        pw = generate_temporary_password(10)
        self.assertEqual(len(pw), 10)
        # Check no ambiguous glyphs
        ambiguous = {'0', 'O', 'o', '1', 'l', 'I'}
        self.assertTrue(set(pw).isdisjoint(ambiguous))

    def test_create_staff_returns_temp_password_once_and_hashes(self):
        url = '/api/accounts/staff/'
        payload = {
            'full_name': 'Ahmad Gatekeeper',
            'phone_number': '0501112233',
            'email': 'ahmad.gate@example.com',
            'event_ids': [self.event1.id],
        }

        resp = self.client.post(
            url,
            data=json.dumps(payload),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )

        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        res_data = resp.json()
        raw_staff = res_data.get('data', res_data)

        self.assertIn('temporary_password', raw_staff)
        temp_pw = raw_staff['temporary_password']
        self.assertEqual(len(temp_pw), 10)

        # Verify staff exists in DB
        staff = User.objects.get(id=raw_staff['id'])
        self.assertEqual(staff.role, User.Role.STAFF)
        self.assertEqual(staff.phone_number, '+966501112233')  # E.164 normalized
        self.assertTrue(staff.must_change_password)
        self.assertTrue(staff.check_password(temp_pw))
        self.assertFalse(temp_pw in staff.password)  # Must be hashed, not plaintext

        # Verify assigned to event
        self.assertIn(self.event1, staff.assigned_events.all())

        # Verify retrieve endpoint NEVER exposes temporary_password
        detail_resp = self.client.get(
            f'/api/accounts/staff/{staff.id}/',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(detail_resp.status_code, status.HTTP_200_OK)
        self.assertNotIn('temporary_password', detail_resp.json())

    def test_staff_cannot_access_staff_management_endpoints(self):
        staff = User.objects.create_user(
            username='+966509998877',
            phone_number='+966509998877',
            password='StaffPassword1!',
            role=User.Role.STAFF,
            is_active=True,
        )
        refresh = RefreshToken.for_user(staff)
        refresh['schema_name'] = self.tenant.schema_name
        refresh['role'] = 'staff'
        refresh['token_version'] = staff.token_version
        staff_token = str(refresh.access_token)

        # List staff -> 403
        resp = self.client.get('/api/accounts/staff/', **self.auth_headers(staff_token))
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

        # Create staff -> 403
        resp = self.client.post(
            '/api/accounts/staff/',
            data=json.dumps({'full_name': 'Test', 'phone_number': '0509990000'}),
            content_type='application/json',
            **self.auth_headers(staff_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

    def test_assign_events_atomically(self):
        staff = User.objects.create_user(
            username='+966501234001',
            phone_number='+966501234001',
            password='Pw!',
            role=User.Role.STAFF,
            is_active=True,
        )

        url = f'/api/accounts/staff/{staff.id}/assign-events/'
        resp = self.client.post(
            url,
            data=json.dumps({'event_ids': [self.event1.id, self.event2.id]}),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(staff.assigned_events.count(), 2)

        # Remove event2
        resp = self.client.post(
            url,
            data=json.dumps({'event_ids': [self.event1.id]}),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(staff.assigned_events.count(), 1)
        self.assertEqual(staff.assigned_events.first().id, self.event1.id)

    def test_deactivate_and_session_revocation(self):
        staff = User.objects.create_user(
            username='+966507776655',
            phone_number='+966507776655',
            password='StaffPassword1!',
            role=User.Role.STAFF,
            is_active=True,
            token_version=1,
        )
        refresh = RefreshToken.for_user(staff)
        refresh['schema_name'] = self.tenant.schema_name
        refresh['role'] = 'staff'
        refresh['token_version'] = 1
        staff_token = str(refresh.access_token)

        # Deactivate staff
        deact_resp = self.client.post(
            f'/api/accounts/staff/{staff.id}/deactivate/',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(deact_resp.status_code, status.HTTP_200_OK)

        staff.refresh_from_db()
        self.assertFalse(staff.is_active)
        self.assertEqual(staff.token_version, 2)
        self.assertIsNotNone(staff.disabled_at)

        # Staff's next request using previous token is immediately rejected with 401
        test_resp = self.client.get('/api/accounts/me/', **self.auth_headers(staff_token))
        self.assertEqual(test_resp.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_reset_password_generates_temp_password_and_revokes(self):
        staff = User.objects.create_user(
            username='+966503332211',
            phone_number='+966503332211',
            password='InitialPassword1!',
            role=User.Role.STAFF,
            is_active=True,
            token_version=1,
        )
        refresh = RefreshToken.for_user(staff)
        refresh['schema_name'] = self.tenant.schema_name
        refresh['role'] = 'staff'
        refresh['token_version'] = 1
        old_token = str(refresh.access_token)

        reset_resp = self.client.post(
            f'/api/accounts/staff/{staff.id}/reset-password/',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(reset_resp.status_code, status.HTTP_200_OK)
        new_pw = reset_resp.json()['temporary_password']

        staff.refresh_from_db()
        self.assertTrue(staff.must_change_password)
        self.assertEqual(staff.token_version, 2)
        self.assertTrue(staff.check_password(new_pw))

        # Old token rejected
        auth_resp = self.client.get('/api/accounts/me/', **self.auth_headers(old_token))
        self.assertEqual(auth_resp.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_must_change_password_and_change_password_view(self):
        staff = User.objects.create_user(
            username='+966504443322',
            phone_number='+966504443322',
            password='TempPassword1!',
            role=User.Role.STAFF,
            is_active=True,
            must_change_password=True,
            token_version=1,
        )
        refresh = RefreshToken.for_user(staff)
        refresh['schema_name'] = self.tenant.schema_name
        refresh['role'] = 'staff'
        refresh['token_version'] = 1
        staff_token = str(refresh.access_token)

        # Call change-password with wrong old password
        bad_resp = self.client.post(
            '/api/accounts/change-password/',
            data=json.dumps({
                'old_password': 'WrongPassword123!',
                'new_password': 'BrandNewPassword123!',
            }),
            content_type='application/json',
            **self.auth_headers(staff_token),
        )
        self.assertEqual(bad_resp.status_code, status.HTTP_400_BAD_REQUEST)

        # Call with correct credentials
        good_resp = self.client.post(
            '/api/accounts/change-password/',
            data=json.dumps({
                'old_password': 'TempPassword1!',
                'new_password': 'BrandNewPassword123!',
            }),
            content_type='application/json',
            **self.auth_headers(staff_token),
        )
        self.assertEqual(good_resp.status_code, status.HTTP_200_OK)
        res_data = good_resp.json()
        self.assertIn('access', res_data)
        self.assertFalse(res_data['must_change_password'])

        staff.refresh_from_db()
        self.assertFalse(staff.must_change_password)
        self.assertTrue(staff.check_password('BrandNewPassword123!'))

    def test_destroy_returns_409_if_staff_has_history(self):
        # 1. Staff with assigned event cannot be deleted
        staff_assigned = User.objects.create_user(
            username='+966501110001',
            phone_number='+966501110001',
            password='Pw!',
            role=User.Role.STAFF,
            is_active=True,
        )
        staff_assigned.assigned_events.add(self.event1)

        del_resp = self.client.delete(
            f'/api/accounts/staff/{staff_assigned.id}/',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(del_resp.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(del_resp.json()['code'], 'staff_has_history')

        # 2. Staff who logged in cannot be deleted
        staff_logged_in = User.objects.create_user(
            username='+966501110002',
            phone_number='+966501110002',
            password='Pw!',
            role=User.Role.STAFF,
            is_active=True,
            last_login=timezone.now(),
        )
        del_resp = self.client.delete(
            f'/api/accounts/staff/{staff_logged_in.id}/',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(del_resp.status_code, status.HTTP_409_CONFLICT)

        # 3. Clean staff without history can be deleted
        staff_clean = User.objects.create_user(
            username='+966501110003',
            phone_number='+966501110003',
            password='Pw!',
            role=User.Role.STAFF,
            is_active=True,
        )
        del_resp = self.client.delete(
            f'/api/accounts/staff/{staff_clean.id}/',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(del_resp.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(User.objects.filter(id=staff_clean.id).exists())

    def test_phone_number_duplicate_detection(self):
        # Create first staff
        self.client.post(
            '/api/accounts/staff/',
            data=json.dumps({
                'full_name': 'Original Staff',
                'phone_number': '0505554433',
            }),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )

        # Attempt to create duplicate staff with same phone number in different format
        dup_resp = self.client.post(
            '/api/accounts/staff/',
            data=json.dumps({
                'full_name': 'Duplicate Staff',
                'phone_number': '+966505554433',
            }),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(dup_resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('phone_number', dup_resp.json())

    def test_bulk_create_staff_success_and_skip_duplicates(self):
        # Create an existing staff
        self.client.post(
            '/api/accounts/staff/',
            data=json.dumps({
                'full_name': 'Existing Staff',
                'phone_number': '0912345678',
                'email': 'existing@test.com',
            }),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )

        bulk_payload = {
            'staff': [
                {
                    'full_name': 'New Staff 1',
                    'phone_number': '0921112233',
                    'email': 'new1@test.com',
                },
                {
                    'full_name': 'Duplicate Phone Staff',
                    'phone_number': '0912345678',
                    'email': 'different@test.com',
                },
                {
                    'full_name': 'Duplicate Email Staff',
                    'phone_number': '0939998877',
                    'email': 'existing@test.com',
                },
            ],
            'event_ids': [self.event1.id],
        }

        resp = self.client.post(
            '/api/accounts/staff/bulk-create/',
            data=json.dumps(bulk_payload),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )

        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        data = resp.json()
        payload = data.get('data', data)
        self.assertEqual(payload['created_count'], 1)
        self.assertEqual(payload['duplicates_count'], 2)
        self.assertEqual(len(payload['staff']), 1)
        created = payload['staff'][0]
        self.assertEqual(created['full_name'], 'New Staff 1')
        self.assertTrue(len(created['temporary_password']) >= 8)
        self.assertIn('changes', data)
        self.assertIn('staff', data['changes'])

    def test_bulk_create_rejects_oversized_batch_and_hashes_valid_passwords(self):
        from django.contrib.auth import authenticate
        from django_tenants.utils import schema_context
        from tenants.models import UserDirectory

        oversized = [
            {'full_name': f'Staff {i}', 'phone_number': f'0910000{i:03d}'}
            for i in range(51)
        ]
        oversized_resp = self.client.post(
            '/api/accounts/staff/bulk-create/',
            data=json.dumps({'staff': oversized}),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(oversized_resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(oversized_resp.json().get('code'), 'batch_limit_exceeded')

        batch = [
            {
                'full_name': f'Gate Officer {i}',
                'phone_number': f'0927000{i:03d}',
                'email': f'officer{i}@test.com',
            }
            for i in range(5)
        ]
        resp = self.client.post(
            '/api/accounts/staff/bulk-create/',
            data=json.dumps({'staff': batch, 'event_ids': [self.event1.id]}),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        payload = resp.json().get('data', resp.json())
        self.assertEqual(payload['created_count'], 5)
        self.assertEqual(len(payload['staff']), 5)

        first = payload['staff'][0]
        self.assertEqual(first['assigned_events_count'], 1)
        authed = authenticate(
            username=first['username'],
            password=first['temporary_password'],
        )
        self.assertIsNotNone(authed)
        with schema_context('public'):
            self.assertEqual(
                UserDirectory.objects.filter(
                    username__in=[s['username'] for s in payload['staff']],
                    tenant=self.tenant,
                ).count(),
                5,
            )

    def test_bulk_delete_staff_protects_history_and_deletes_unconstrained(self):
        # 1. Create 2 unconstrained staff
        s1 = User.objects.create_user(
            username='+218911110001',
            phone_number='+218911110001',
            password='Pw1',
            role=User.Role.STAFF,
            is_active=True,
        )
        s2 = User.objects.create_user(
            username='+218911110002',
            phone_number='+218911110002',
            password='Pw2',
            role=User.Role.STAFF,
            is_active=True,
        )

        # 2. Create 1 protected staff (assigned to an event)
        s3 = User.objects.create_user(
            username='+218911110003',
            phone_number='+218911110003',
            password='Pw3',
            role=User.Role.STAFF,
            is_active=True,
        )
        s3.assigned_events.add(self.event1)

        payload = {
            'ids': [s1.id, s2.id, s3.id],
        }

        resp = self.client.post(
            '/api/accounts/staff/bulk-delete/',
            data=json.dumps(payload),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )

        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        data = resp.json()
        inner = data.get('data', data)

        self.assertEqual(inner['deleted_count'], 2)
        self.assertEqual(set(inner['deleted_ids']), {s1.id, s2.id})
        self.assertEqual(inner['failed_count'], 1)
        self.assertEqual(inner['failed'][0]['id'], s3.id)
        self.assertEqual(inner['failed'][0]['code'], 'staff_has_history')

        # Assert s1 and s2 deleted, s3 remains
        self.assertFalse(User.objects.filter(id__in=[s1.id, s2.id]).exists())
        self.assertTrue(User.objects.filter(id=s3.id).exists())

        # Assert envelope
        self.assertIn('deleted', data)
        self.assertEqual(set(data['deleted']['staff']), {s1.id, s2.id})

    def test_single_active_session_invalidates_previous_device_on_login(self):
        # 1. User logs in on Device A
        login_resp_a = self.client.post(
            '/api/public/accounts/login/',
            data=json.dumps({
                'username': self.organizer.username,
                'password': 'Password123!',
            }),
            content_type='application/json',
        )
        self.assertEqual(login_resp_a.status_code, status.HTTP_200_OK)
        token_device_a = login_resp_a.json()['access']

        # Device A makes a successful API request
        req_a = self.client.get('/api/accounts/me/', **self.auth_headers(token_device_a))
        self.assertEqual(req_a.status_code, status.HTTP_200_OK)

        # 2. User logs in on Device B
        login_resp_b = self.client.post(
            '/api/public/accounts/login/',
            data=json.dumps({
                'username': self.organizer.username,
                'password': 'Password123!',
            }),
            content_type='application/json',
        )
        self.assertEqual(login_resp_b.status_code, status.HTTP_200_OK)
        token_device_b = login_resp_b.json()['access']

        # Device B is authenticated and valid
        req_b = self.client.get('/api/accounts/me/', **self.auth_headers(token_device_b))
        self.assertEqual(req_b.status_code, status.HTTP_200_OK)

        # 3. Device A's session is now revoked (token_version was bumped on login)
        req_a_revoked = self.client.get('/api/accounts/me/', **self.auth_headers(token_device_a))
        self.assertEqual(req_a_revoked.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(req_a_revoked.json().get('code'), 'token_revoked')

    def test_login_with_phone_number_lookup_variants(self):
        """User can log in using +218..., 09..., 9..., and other national variants."""
        staff_user = User.objects.create_user(
            username='staff_libya',
            email='staff_libya@example.com',
            phone_number='+218927633595',
            password='Password123!',
            role=User.Role.STAFF,
            full_name='Libyan Gatekeeper',
            is_active=True,
        )
        with self.tenant_context():
            UserDirectory.objects.filter(username=staff_user.username).update(
                phone_number='+218927633595',
            )

        # Test login using 0927633595 (domestic without +218)
        resp1 = self.client.post(
            '/api/public/accounts/login/',
            data=json.dumps({
                'username': '0927633595',
                'password': 'Password123!',
            }),
            content_type='application/json',
        )
        self.assertEqual(resp1.status_code, status.HTTP_200_OK, resp1.content)
        self.assertIn('access', resp1.json())

        # Test login using 927633595 (without leading 0)
        resp2 = self.client.post(
            '/api/public/accounts/login/',
            data=json.dumps({
                'username': '927633595',
                'password': 'Password123!',
            }),
            content_type='application/json',
        )
        self.assertEqual(resp2.status_code, status.HTTP_200_OK, resp2.content)

        # Test login using full international +218927633595
        resp3 = self.client.post(
            '/api/public/accounts/login/',
            data=json.dumps({
                'username': '+218927633595',
                'password': 'Password123!',
            }),
            content_type='application/json',
        )
        self.assertEqual(resp3.status_code, status.HTTP_200_OK, resp3.content)

    def test_event_update_staff_includes_affected_staff_in_mutation_envelope(self):
        """Updating event staff includes affected staff in mutation envelope changes."""
        s1 = User.objects.create_user(
            username='staff_env_1',
            email='staff_env_1@example.com',
            phone_number='+218911111111',
            password='Password123!',
            role=User.Role.STAFF,
            full_name='Envelope Staff 1',
            is_active=True,
        )

        resp = self.client.put(
            f'/api/events/events/{self.event1.id}/staff/',
            data=json.dumps([
                {
                    'staff_id': s1.id,
                    'role': 'gate_scanner',
                    'gate_name': 'North Gate',
                }
            ]),
            content_type='application/json',
            **self.auth_headers(self.organizer_token),
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK, resp.content)
        body = resp.json()

        # Check mutation envelope changes contain 'staff'
        self.assertIn('changes', body)
        self.assertIn('staff', body['changes'])
        staff_ids = [s['id'] for s in body['changes']['staff']]
        self.assertIn(s1.id, staff_ids)

        # Check data contains assigned_staff_members
        self.assertIn('assigned_staff_members', body['data'])
        assigned = body['data']['assigned_staff_members']
        self.assertEqual(len(assigned), 1)
        self.assertEqual(assigned[0]['staff'], s1.id)




