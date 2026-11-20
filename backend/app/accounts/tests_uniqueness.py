from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.test.client import TenantClient
from django_tenants.utils import schema_context
from rest_framework import exceptions, serializers

from accounts.models import User
from accounts.serializers import (
    StaffCreateSerializer,
    StaffUpdateSerializer,
    UnifiedLoginSerializer,
)
from guests.models import Guest
from guests.serializers import DirectoryGuestSerializer
from tenants.models import Client, Domain, UserDirectory
from tenants.serializers import TenantRegisterSerializer


class MultiTenantUniquenessTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.tenant_a = self.tenant
        self.client_a = TenantClient(self.tenant_a)

        # Create Organizer user in Tenant A
        with schema_context(self.tenant_a.schema_name):
            self.organizer_a = User.objects.create_user(
                username='organizer_a@test.com',
                email='organizer_a@test.com',
                phone_number='+966500000001',
                password='Password123!',
                role=User.Role.ORGANIZER,
                full_name='Organizer Alpha',
                is_active=True,
            )

        with schema_context('public'):
            self.tenant_a.contact_email = 'organizer_a@test.com'
            self.tenant_a.contact_phone = '+966500000001'
            self.tenant_a.save()

            UserDirectory.objects.create(
                username=self.organizer_a.username,
                email=self.organizer_a.email,
                phone_number=self.organizer_a.phone_number,
                role=self.organizer_a.role,
                tenant=self.tenant_a,
            )

            # Create second tenant (Tenant B)
            self.tenant_b = Client.objects.create(
                schema_name='test_tenant_b',
                name='Workspace Beta',
                first_name='Beta',
                last_name='Organizer',
                contact_email='organizer_b@test.com',
                contact_phone='+966500000002',
            )
            self.tenant_b.create_schema(check_if_exists=True)
            Domain.objects.create(domain='tenant-b.localhost', tenant=self.tenant_b, is_primary=True)

        with schema_context(self.tenant_b.schema_name):
            self.organizer_b = User.objects.create_user(
                username='organizer_b@test.com',
                email='organizer_b@test.com',
                phone_number='+966500000002',
                password='Password123!',
                role=User.Role.ORGANIZER,
                full_name='Organizer Beta',
                is_active=True,
            )

        with schema_context('public'):
            UserDirectory.objects.create(
                username=self.organizer_b.username,
                email=self.organizer_b.email,
                phone_number=self.organizer_b.phone_number,
                role=self.organizer_b.role,
                tenant=self.tenant_b,
            )

    def tearDown(self):
        with schema_context('public'):
            try:
                self.tenant_b.delete(force_drop=True)
            except Exception:
                pass
        super().tearDown()

    # =========================================================================
    # 1. ORGANIZER GLOBAL UNIQUENESS (POSITIVE & NEGATIVE)
    # =========================================================================

    def test_organizer_global_uniqueness_positive(self):
        """Organizers with different phone and email can register."""
        data = {
            'first_name': 'New',
            'last_name': 'Organizer',
            'contact_email': 'new_unique_org@test.com',
            'contact_phone': '+966511111111',
            'organizer_password': 'SecurePassword123!',
        }
        ser = TenantRegisterSerializer(data=data)
        self.assertTrue(ser.is_valid(), ser.errors)

    def test_organizer_global_uniqueness_negative_duplicate_email(self):
        """Attempting to register Organizer with existing email fails."""
        data = {
            'first_name': 'Copycat',
            'last_name': 'Organizer',
            'contact_email': 'organizer_a@test.com',
            'contact_phone': '+966511111112',
            'organizer_password': 'SecurePassword123!',
        }
        ser = TenantRegisterSerializer(data=data)
        self.assertFalse(ser.is_valid())
        self.assertIn('contact_email', ser.errors)

    def test_organizer_global_uniqueness_negative_duplicate_phone(self):
        """Attempting to register Organizer with existing phone fails."""
        data = {
            'first_name': 'Copycat',
            'last_name': 'Organizer',
            'contact_email': 'unique_email_copycat@test.com',
            'contact_phone': '+966500000001',  # Matches Organizer A
            'organizer_password': 'SecurePassword123!',
        }
        ser = TenantRegisterSerializer(data=data)
        self.assertFalse(ser.is_valid())
        self.assertIn('contact_phone', ser.errors)

    # =========================================================================
    # 2. STAFF TENANT-LEVEL UNIQUENESS (POSITIVE & NEGATIVE)
    # =========================================================================

    def test_staff_cross_tenant_same_phone_and_email_allowed(self):
        """Staff in Tenant A and Staff in Tenant B CAN have identical phone and email."""
        # 1. Create in Tenant A
        with schema_context(self.tenant_a.schema_name):
            ser_a = StaffCreateSerializer(data={
                'full_name': 'Staff Alpha',
                'phone_number': '+966533333333',
                'email': 'shared_staff@example.com',
            })
            self.assertTrue(ser_a.is_valid(), ser_a.errors)
            staff_a = User.objects.create_user(
                username=ser_a.validated_data['phone_number'],
                phone_number=ser_a.validated_data['phone_number'],
                email=ser_a.validated_data['email'],
                role=User.Role.STAFF,
                full_name=ser_a.validated_data['full_name'],
            )

        with schema_context('public'):
            UserDirectory.objects.create(
                username=staff_a.username,
                phone_number=staff_a.phone_number,
                email=staff_a.email,
                role=staff_a.role,
                tenant=self.tenant_a,
            )

        # 2. Create in Tenant B with SAME phone and email
        with schema_context(self.tenant_b.schema_name):
            ser_b = StaffCreateSerializer(data={
                'full_name': 'Staff Beta',
                'phone_number': '+966533333333',
                'email': 'shared_staff@example.com',
            })
            self.assertTrue(ser_b.is_valid(), ser_b.errors)
            staff_b = User.objects.create_user(
                username=ser_b.validated_data['phone_number'],
                phone_number=ser_b.validated_data['phone_number'],
                email=ser_b.validated_data['email'],
                role=User.Role.STAFF,
                full_name=ser_b.validated_data['full_name'],
            )

        with schema_context('public'):
            # Must succeed in UserDirectory too (composite tenant constraints)
            ud_b = UserDirectory.objects.create(
                username=staff_b.username,
                phone_number=staff_b.phone_number,
                email=staff_b.email,
                role=staff_b.role,
                tenant=self.tenant_b,
            )
            self.assertIsNotNone(ud_b.id)

    def test_staff_same_tenant_duplicate_phone_rejected(self):
        """Two staff members in the SAME tenant cannot share a phone number."""
        with schema_context(self.tenant_a.schema_name):
            User.objects.create_user(
                username='+966544444441',
                phone_number='+966544444441',
                email='staff1@test.com',
                role=User.Role.STAFF,
                full_name='Staff One',
            )

            ser = StaffCreateSerializer(data={
                'full_name': 'Staff Two',
                'phone_number': '+966544444441',  # duplicate phone
                'email': 'staff2@test.com',
            })
            self.assertFalse(ser.is_valid())
            self.assertIn('phone_number', ser.errors)

    def test_staff_same_tenant_duplicate_email_rejected(self):
        """Two staff members in the SAME tenant cannot share an email address."""
        with schema_context(self.tenant_a.schema_name):
            User.objects.create_user(
                username='+966544444442',
                phone_number='+966544444442',
                email='staff_dup@test.com',
                role=User.Role.STAFF,
                full_name='Staff One',
            )

            ser = StaffCreateSerializer(data={
                'full_name': 'Staff Two',
                'phone_number': '+966544444443',
                'email': 'staff_dup@test.com',  # duplicate email
            })
            self.assertFalse(ser.is_valid())
            self.assertIn('email', ser.errors)

    def test_staff_same_tenant_update_duplicate_rejected(self):
        """Updating existing staff to another staff's phone or email in same tenant fails."""
        with schema_context(self.tenant_a.schema_name):
            staff1 = User.objects.create_user(
                username='+966544444451',
                phone_number='+966544444451',
                email='staff_first@test.com',
                role=User.Role.STAFF,
                full_name='Staff First',
            )
            staff2 = User.objects.create_user(
                username='+966544444452',
                phone_number='+966544444452',
                email='staff_second@test.com',
                role=User.Role.STAFF,
                full_name='Staff Second',
            )

            # Update staff2 to staff1's phone
            up_ser_phone = StaffUpdateSerializer(staff2, data={'phone_number': '+966544444451'}, partial=True)
            self.assertFalse(up_ser_phone.is_valid())
            self.assertIn('phone_number', up_ser_phone.errors)

            # Update staff2 to staff1's email
            up_ser_email = StaffUpdateSerializer(staff2, data={'email': 'staff_first@test.com'}, partial=True)
            self.assertFalse(up_ser_email.is_valid())
            self.assertIn('email', up_ser_email.errors)

            # Updating with its own phone/email succeeds
            up_ser_self = StaffUpdateSerializer(staff2, data={'phone_number': '+966544444452', 'email': 'staff_second@test.com'}, partial=True)
            self.assertTrue(up_ser_self.is_valid(), up_ser_self.errors)

    def test_staff_multiple_empty_emails_allowed(self):
        """Multiple staff members in the same tenant can have empty email addresses."""
        with schema_context(self.tenant_a.schema_name):
            ser1 = StaffCreateSerializer(data={
                'full_name': 'Staff NoEmail 1',
                'phone_number': '+966555555551',
                'email': '',
            })
            self.assertTrue(ser1.is_valid(), ser1.errors)
            u1 = User.objects.create_user(
                username='+966555555551',
                phone_number='+966555555551',
                email='',
                role=User.Role.STAFF,
            )

            ser2 = StaffCreateSerializer(data={
                'full_name': 'Staff NoEmail 2',
                'phone_number': '+966555555552',
                'email': '',
            })
            self.assertTrue(ser2.is_valid(), ser2.errors)
            u2 = User.objects.create_user(
                username='+966555555552',
                phone_number='+966555555552',
                email='',
                role=User.Role.STAFF,
            )

            self.assertIsNotNone(u1.id)
            self.assertIsNotNone(u2.id)

    # =========================================================================
    # 3. GUEST TENANT-LEVEL UNIQUENESS (POSITIVE & NEGATIVE)
    # =========================================================================

    def test_guest_cross_tenant_same_phone_and_email_allowed(self):
        """Guests in Tenant A and Tenant B CAN share phone and email."""
        with schema_context(self.tenant_a.schema_name):
            ser_a = DirectoryGuestSerializer(data={
                'name': 'Guest Alpha',
                'phone': '+966566666666',
                'email': 'guest_shared@test.com',
            })
            self.assertTrue(ser_a.is_valid(), ser_a.errors)
            guest_a = ser_a.save()

        with schema_context(self.tenant_b.schema_name):
            ser_b = DirectoryGuestSerializer(data={
                'name': 'Guest Beta',
                'phone': '+966566666666',
                'email': 'guest_shared@test.com',
            })
            self.assertTrue(ser_b.is_valid(), ser_b.errors)
            guest_b = ser_b.save()

        self.assertEqual(guest_a.phone, guest_b.phone)
        self.assertEqual(guest_a.email, guest_b.email)

    def test_guest_same_tenant_duplicate_phone_rejected(self):
        """Two guests in the SAME tenant cannot share a phone number."""
        with schema_context(self.tenant_a.schema_name):
            Guest.objects.create(name='Guest 1', phone='+966577777771', email='g1@test.com')

            ser = DirectoryGuestSerializer(data={
                'name': 'Guest 2',
                'phone': '+966577777771',
                'email': 'g2@test.com',
            })
            self.assertFalse(ser.is_valid())
            self.assertIn('phone', ser.errors)

    def test_guest_same_tenant_duplicate_email_rejected(self):
        """Two guests in the SAME tenant cannot share an email address."""
        with schema_context(self.tenant_a.schema_name):
            Guest.objects.create(name='Guest 1', phone='+966577777781', email='g_dup@test.com')

            ser = DirectoryGuestSerializer(data={
                'name': 'Guest 2',
                'phone': '+966577777782',
                'email': 'g_dup@test.com',
            })
            self.assertFalse(ser.is_valid())
            self.assertIn('email', ser.errors)

    def test_guest_multiple_empty_emails_allowed(self):
        """Multiple guests in the same tenant can have empty email addresses."""
        with schema_context(self.tenant_a.schema_name):
            g1 = Guest.objects.create(name='Guest 1', phone='+966588888881', email='')
            g2 = Guest.objects.create(name='Guest 2', phone='+966588888882', email='')
            self.assertIsNotNone(g1.id)
            self.assertIsNotNone(g2.id)

    # =========================================================================
    # 4. CROSS-ENTITY ISOLATION TESTS
    # =========================================================================

    def test_cross_entity_organizer_and_staff_share_email(self):
        """Staff member can use the SAME email as an Organizer."""
        with schema_context(self.tenant_a.schema_name):
            ser = StaffCreateSerializer(data={
                'full_name': 'Staff Same Email',
                'phone_number': '+966599999901',
                'email': 'organizer_a@test.com',  # Matches Organizer A's email
            })
            self.assertTrue(ser.is_valid(), ser.errors)
            staff = User.objects.create_user(
                username='+966599999901',
                phone_number='+966599999901',
                email='organizer_a@test.com',
                role=User.Role.STAFF,
            )
            self.assertEqual(staff.email, self.organizer_a.email)

    def test_cross_entity_organizer_and_guest_share_phone(self):
        """Guest can use the SAME phone number as an Organizer."""
        with schema_context(self.tenant_a.schema_name):
            ser = DirectoryGuestSerializer(data={
                'name': 'Guest Same Phone As Org',
                'phone': '+966500000001',  # Matches Organizer A's phone
                'email': 'guest_unique_01@test.com',
            })
            self.assertTrue(ser.is_valid(), ser.errors)
            guest = ser.save()
            self.assertEqual(guest.phone, self.organizer_a.phone_number)

    def test_cross_entity_staff_and_guest_same_tenant_share_phone_and_email(self):
        """Staff member and Guest in the SAME tenant can share phone and email."""
        with schema_context(self.tenant_a.schema_name):
            # Staff
            staff = User.objects.create_user(
                username='+966599999902',
                phone_number='+966599999902',
                email='staff_guest_shared@test.com',
                role=User.Role.STAFF,
                full_name='Staff Member',
            )

            # Guest with SAME phone and email
            ser = DirectoryGuestSerializer(data={
                'name': 'Guest Sharing With Staff',
                'phone': '+966599999902',
                'email': 'staff_guest_shared@test.com',
            })
            self.assertTrue(ser.is_valid(), ser.errors)
            guest = ser.save()

            self.assertEqual(staff.phone_number, guest.phone)
            self.assertEqual(staff.email, guest.email)

    # =========================================================================
    # 5. UNIFIED LOGIN & AVAILABILITY CHECKS
    # =========================================================================

    def test_check_availability_ignores_staff_and_guests(self):
        """Public check-availability only checks Organizers/Owners, not Staff or Guests."""
        from accounts.views import CheckAvailabilityView
        from rest_framework.test import APIRequestFactory

        factory = APIRequestFactory()

        # Create staff in tenant A
        with schema_context(self.tenant_a.schema_name):
            User.objects.create_user(
                username='+966599999911',
                phone_number='+966599999911',
                email='staff_avail@test.com',
                role=User.Role.STAFF,
            )

        with schema_context('public'):
            UserDirectory.objects.create(
                username='+966599999911',
                phone_number='+966599999911',
                email='staff_avail@test.com',
                role=User.Role.STAFF,
                tenant=self.tenant_a,
            )

        # Check phone of staff: should be AVAILABLE for new Organizer signup
        req1 = factory.post('/api/public/accounts/check-availability/', {'identifier': '+966599999911', 'type': 'phone'})
        resp1 = CheckAvailabilityView.as_view()(req1)
        self.assertTrue(resp1.data['available'])

        # Check email of staff: should be AVAILABLE for new Organizer signup
        req2 = factory.post('/api/public/accounts/check-availability/', {'identifier': 'staff_avail@test.com', 'type': 'email'})
        resp2 = CheckAvailabilityView.as_view()(req2)
        self.assertTrue(resp2.data['available'])

        # Check phone of Organizer: should be UNAVAILABLE
        req3 = factory.post('/api/public/accounts/check-availability/', {'identifier': '+966500000001', 'type': 'phone'})
        resp3 = CheckAvailabilityView.as_view()(req3)
        self.assertFalse(resp3.data['available'])

    def test_unified_login_cross_tenant_staff(self):
        """Unified login correctly routes to Tenant A or Tenant B when staff share a phone."""
        # Create Staff in Tenant A
        with schema_context(self.tenant_a.schema_name):
            staff_a = User.objects.create_user(
                username='+966533333399',
                phone_number='+966533333399',
                email='staff_a_cross@test.com',
                role=User.Role.STAFF,
                is_active=True,
            )
            staff_a.set_password('PasswordA123!')
            staff_a.save()

        with schema_context('public'):
            UserDirectory.objects.create(
                username=staff_a.username,
                phone_number=staff_a.phone_number,
                email=staff_a.email,
                role=staff_a.role,
                tenant=self.tenant_a,
            )

        # Create Staff in Tenant B with same phone but different password
        with schema_context(self.tenant_b.schema_name):
            staff_b = User.objects.create_user(
                username='+966533333399',
                phone_number='+966533333399',
                email='staff_b_cross@test.com',
                role=User.Role.STAFF,
                is_active=True,
            )
            staff_b.set_password('PasswordB123!')
            staff_b.save()

        with schema_context('public'):
            UserDirectory.objects.create(
                username=staff_b.username,
                phone_number=staff_b.phone_number,
                email=staff_b.email,
                role=staff_b.role,
                tenant=self.tenant_b,
            )

        # Login with PasswordB123! -> Should authenticate to Tenant B
        login_ser_b = UnifiedLoginSerializer(data={'username': '+966533333399', 'password': 'PasswordB123!'})
        self.assertTrue(login_ser_b.is_valid(), login_ser_b.errors)
        self.assertEqual(login_ser_b.validated_data['schema_name'], self.tenant_b.schema_name)

        # Login with PasswordA123! -> Should authenticate to Tenant A
        login_ser_a = UnifiedLoginSerializer(data={'username': '+966533333399', 'password': 'PasswordA123!'})
        self.assertTrue(login_ser_a.is_valid(), login_ser_a.errors)
        self.assertEqual(login_ser_a.validated_data['schema_name'], self.tenant_a.schema_name)
