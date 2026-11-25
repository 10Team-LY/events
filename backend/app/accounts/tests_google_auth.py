from unittest.mock import patch
from django.test import Client as DjangoClient
from django_tenants.test.cases import TenantTestCase
from django_tenants.utils import schema_context
from rest_framework import exceptions, status

from accounts.models import User
from tenants.models import Client, Domain, UserDirectory


class GoogleAuthTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.public_client = DjangoClient(SERVER_NAME='localhost')

        # Existing organizer in self.tenant
        with schema_context(self.tenant.schema_name):
            self.organizer = User.objects.create_user(
                username='organizer@example.com',
                email='organizer@example.com',
                password='Password123!',
                role=User.Role.ORGANIZER,
                full_name='Existing Organizer',
                is_active=True,
            )

        with schema_context('public'):
            self.tenant.contact_email = 'organizer@example.com'
            self.tenant.save()

            UserDirectory.objects.create(
                username=self.organizer.username,
                email=self.organizer.email,
                role=self.organizer.role,
                tenant=self.tenant,
            )

            # Also create an existing staff member in self.tenant
            self.staff_user = User.objects.create_user(
                username='staff@example.com',
                email='staff@example.com',
                password='Password123!',
                role=User.Role.STAFF,
                full_name='Staff Member',
                is_active=True,
            )
            UserDirectory.objects.create(
                username=self.staff_user.username,
                email=self.staff_user.email,
                role=self.staff_user.role,
                tenant=self.tenant,
            )

    def test_missing_id_token_returns_400(self):
        resp = self.public_client.post('/api/public/accounts/google-login/', {}, content_type='application/json')
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    @patch('accounts.google_auth_service.GoogleAuthService.verify_id_token')
    def test_invalid_token_returns_401(self, mock_verify):
        mock_verify.side_effect = exceptions.AuthenticationFailed("Invalid Google token.")
        resp = self.public_client.post(
            '/api/public/accounts/google-login/',
            {'id_token': 'invalid_token'},
            content_type='application/json'
        )
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)

    @patch('accounts.google_auth_service.GoogleAuthService.verify_id_token')
    def test_existing_organizer_login_succeeds(self, mock_verify):
        mock_verify.return_value = {
            'email': 'organizer@example.com',
            'sub': 'google_12345',
            'first_name': 'Existing',
            'last_name': 'Organizer',
            'full_name': 'Existing Organizer',
            'picture': 'https://example.com/photo.jpg',
        }

        resp = self.public_client.post(
            '/api/public/accounts/google-login/',
            {'id_token': 'valid_token'},
            content_type='application/json'
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        data = resp.json()
        self.assertIn('access', data)
        self.assertIn('refresh', data)
        self.assertEqual(data['role'], 'owner')
        self.assertEqual(data['tenant_slug'], str(self.tenant.slug))
        self.assertEqual(data['is_new_user'], False)

    @patch('accounts.google_auth_service.GoogleAuthService.verify_id_token')
    def test_staff_account_rejected_with_403(self, mock_verify):
        mock_verify.return_value = {
            'email': 'staff@example.com',
            'sub': 'google_staff_999',
            'first_name': 'Staff',
            'last_name': 'Member',
            'full_name': 'Staff Member',
            'picture': '',
        }

        resp = self.public_client.post(
            '/api/public/accounts/google-login/',
            {'id_token': 'staff_token'},
            content_type='application/json'
        )
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(resp.json().get('code'), 'organizer_only')

    @patch('accounts.google_auth_service.GoogleAuthService.verify_id_token')
    def test_new_user_provisions_organizer_and_tenant(self, mock_verify):
        mock_verify.return_value = {
            'email': 'brand_new_organizer@example.com',
            'sub': 'google_new_123',
            'first_name': 'New',
            'last_name': 'Organizer',
            'full_name': 'New Organizer',
            'picture': '',
        }

        resp = self.public_client.post(
            '/api/public/accounts/google-login/',
            {'id_token': 'new_token'},
            content_type='application/json'
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        data = resp.json()
        self.assertIn('access', data)
        self.assertIn('refresh', data)
        self.assertEqual(data['role'], 'owner')
        self.assertEqual(data['is_new_user'], True)

        # Verify tenant and user were created
        with schema_context('public'):
            user_dir = UserDirectory.objects.filter(email='brand_new_organizer@example.com').first()
            self.assertIsNotNone(user_dir)
            self.assertEqual(user_dir.role, User.Role.ORGANIZER)
            new_client = user_dir.tenant
            self.assertIsNotNone(new_client)

        with schema_context(new_client.schema_name):
            new_user = User.objects.filter(email='brand_new_organizer@example.com').first()
            self.assertIsNotNone(new_user)
            self.assertEqual(new_user.role, User.Role.ORGANIZER)
            self.assertEqual(new_user.full_name, 'New Organizer')
