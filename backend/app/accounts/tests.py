from django.test import TestCase, RequestFactory
from django.contrib.auth import get_user_model
from django.db import connection
from django_tenants.utils import schema_context
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from tenants.models import Client, UserDirectory
from .models import User
from .permissions_service import RolePermissionsService, PermissionCode, OWNER_PERMISSIONS, STAFF_PERMISSIONS
from .serializers import UnifiedLoginSerializer, CurrentUserProfileSerializer
from .views import CurrentUserProfileView

UserModel = get_user_model()


class RolePermissionsServiceTest(TestCase):
    def test_role_normalization(self):
        self.assertEqual(RolePermissionsService.normalize_role('organizer'), 'owner')
        self.assertEqual(RolePermissionsService.normalize_role('ORGANIZER'), 'owner')
        self.assertEqual(RolePermissionsService.normalize_role('owner'), 'owner')
        self.assertEqual(RolePermissionsService.normalize_role('staff'), 'staff')
        self.assertEqual(RolePermissionsService.normalize_role('admin'), 'admin')
        self.assertEqual(RolePermissionsService.normalize_role(None), 'staff')

    def test_owner_permissions_list(self):
        expected = [
            "dashboard.read",
            "events.read",
            "events.write",
            "guests.read",
            "guests.write",
            "guests.export",
            "tasks.read",
            "tasks.write",
            "staff.read",
            "staff.manage",
            "analytics.read",
            "settings.read",
            "settings.write",
        ]
        self.assertEqual(OWNER_PERMISSIONS, expected)

    def test_staff_permissions_list(self):
        expected = [
            "dashboard.read",
            "events.read",
            "guests.read",
            "guests.write",
            "tasks.read",
        ]
        self.assertEqual(STAFF_PERMISSIONS, expected)

    def test_user_permissions_resolution(self):
        owner_user = UserModel(username='owner1', role=User.Role.ORGANIZER)
        staff_user = UserModel(username='staff1', role=User.Role.STAFF)
        admin_user = UserModel(username='admin1', role=User.Role.ADMIN)

        self.assertEqual(RolePermissionsService.get_user_permissions(owner_user), OWNER_PERMISSIONS)
        self.assertEqual(RolePermissionsService.get_user_permissions(staff_user), STAFF_PERMISSIONS)
        self.assertEqual(RolePermissionsService.get_user_permissions(admin_user), OWNER_PERMISSIONS)

        self.assertTrue(RolePermissionsService.has_permission(owner_user, PermissionCode.EVENTS_WRITE))
        self.assertFalse(RolePermissionsService.has_permission(staff_user, PermissionCode.EVENTS_WRITE))
        self.assertTrue(RolePermissionsService.has_permission(staff_user, PermissionCode.GUESTS_WRITE))


class CurrentUserProfileViewTest(TestCase):
    def setUp(self):
        self.factory = APIRequestFactory()
        self.view = CurrentUserProfileView.as_view()

        # Create public tenant and a test client tenant
        self.public_tenant = Client(
            schema_name='public',
            first_name='Public',
            last_name='Platform',
            contact_email='admin@guestflow.io',
            name='Public Platform',
        )
        self.public_tenant.auto_create_schema = False
        self.public_tenant.save()

        self.tenant = Client(
            schema_name='test_tenant',
            first_name='Acme',
            last_name='Corp',
            contact_email='sarah@acme.com',
            name='Acme Corp',
        )
        self.tenant.auto_create_schema = False
        self.tenant.save()

        # Create test users
        self.staff_user = UserModel.objects.create_user(
            username='sarah_staff',
            email='sarah@acme.com',
            password='password123',
            role=User.Role.STAFF,
        )
        self.owner_user = UserModel.objects.create_user(
            username='acme_owner',
            email='owner@acme.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )

        # Register in UserDirectory
        UserDirectory.objects.create(
            username=self.staff_user.username,
            email=self.staff_user.email,
            role=self.staff_user.role,
            tenant=self.tenant,
        )
        UserDirectory.objects.create(
            username=self.owner_user.username,
            email=self.owner_user.email,
            role=self.owner_user.role,
            tenant=self.tenant,
        )

    def test_staff_profile_response(self):
        request = self.factory.get('/api/accounts/me/')
        force_authenticate(request, user=self.staff_user)
        request.tenant = self.tenant

        response = self.view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.data

        self.assertEqual(data['id'], self.staff_user.id)
        self.assertEqual(data['username'], 'sarah_staff')
        self.assertEqual(data['email'], 'sarah@acme.com')
        self.assertEqual(data['role'], 'staff')
        self.assertEqual(data['tenant_slug'], str(self.tenant.slug))
        self.assertEqual(data['permissions'], STAFF_PERMISSIONS)

    def test_owner_profile_response(self):
        request = self.factory.get('/api/public/accounts/me/')
        force_authenticate(request, user=self.owner_user)
        request.tenant = self.tenant

        response = self.view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.data

        self.assertEqual(data['id'], self.owner_user.id)
        self.assertEqual(data['username'], 'acme_owner')
        self.assertEqual(data['email'], 'owner@acme.com')
        self.assertEqual(data['role'], 'owner')
        self.assertEqual(data['tenant_slug'], str(self.tenant.slug))
        self.assertEqual(data['permissions'], OWNER_PERMISSIONS)
