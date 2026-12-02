import uuid
from datetime import timedelta
from django.contrib.auth import get_user_model
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import (
    Event,
    Venue,
    EventStatus,
    EventStaff,
    Table,
    EventGuest,
    EventHost,
    EventPass,
)
from events.views import EventViewSet
from guests.models import Guest as DirectoryGuest

User = get_user_model()


class WizardSubmitTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()

        self.organizer = User.objects.create_user(
            username='org_admin',
            email='org@example.com',
            phone_number='+966500000000',
            password='password123',
            role=User.Role.ORGANIZER,
            first_name='Organizer',
            last_name='Admin',
        )

        self.staff1 = User.objects.create_user(
            username='staff1',
            email='staff1@example.com',
            phone_number='+966511111111',
            role=User.Role.STAFF,
            default_role='gate_scanner',
            created_by=self.organizer,
            first_name='Staff',
            last_name='One',
        )

        self.venue = Venue.objects.create(
            name='Grand Royal Hall',
            address='123 Main St, Riyadh',
            capacity=200,
            contact_phone='+966522222222',
            is_active=True,
        )

    def test_wizard_submit_success_atomic(self):
        """Single atomic request creates Event, Staff, Guests, Tables, and Seating."""
        draft_id = str(uuid.uuid4())
        start = self.now + timedelta(days=2)
        end = start + timedelta(hours=4)

        payload = {
            'draft_id': draft_id,
            'publish': True,
            'event': {
                'title': 'Grand Gala 2026',
                'description': 'Annual celebration',
                'venue_id': self.venue.id,
                'date': start.isoformat(),
                'ends_at': end.isoformat(),
                'expected_guests': 50,
            },
            'staff': [
                {
                    'staff_id': self.staff1.id,
                    'role': 'gate_scanner',
                    'gate_name': 'Gate 1',
                    'capabilities': ['scan_tickets'],
                }
            ],
            'tables': [
                {
                    'table_number': '1',
                    'name': 'VIP Table 1',
                    'capacity': 10,
                    'shape': 'round',
                    'zone': 'VIP',
                }
            ],
            'guests': [
                {
                    'snapshot_name': 'Tariq Aziz',
                    'snapshot_phone': '+966533333333',
                    'allowed_companions': 2,
                    'table_number': '1',
                }
            ],
        }

        request = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=payload,
            format='json',
            HTTP_IDEMPOTENCY_KEY=draft_id,
        )
        force_authenticate(request, user=self.organizer)
        view = EventViewSet.as_view({'post': 'wizard_submit'})
        response = view(request)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertIn('data', response.data)
        self.assertIn('changes', response.data)
        self.assertIn('cursor', response.data)

        # Verify Event created
        event = Event.objects.filter(title='Grand Gala 2026').first()
        self.assertNotNull = self.assertIsNotNone(event)
        self.assertEqual(event.venue_id, self.venue.id)
        self.assertEqual(event.status, EventStatus.UPCOMING)
        self.assertIsNotNone(event.published_at)

        # Verify Table created
        table = Table.objects.filter(event=event, table_number='1').first()
        self.assertIsNotNone(table)
        self.assertEqual(table.capacity, 10)

        # Verify Staff assignment
        assignment = EventStaff.objects.filter(event=event, staff=self.staff1).first()
        self.assertIsNotNone(assignment)
        self.assertEqual(assignment.gate_name, 'Gate 1')

        # Verify Guest and Seating
        guest = EventGuest.objects.filter(event=event, snapshot_phone='+966533333333').first()
        self.assertIsNotNone(guest)
        self.assertEqual(guest.table, table)
        self.assertEqual(guest.allowed_companions, 2)

        # Verify Directory Contact created
        dir_contact = DirectoryGuest.objects.filter(phone='+966533333333').first()
        self.assertIsNotNone(dir_contact)
        self.assertEqual(dir_contact.name, 'Tariq Aziz')

    def test_wizard_submit_idempotent(self):
        """Re-submitting with the same draft_id returns cached response without duplicate records."""
        draft_id = str(uuid.uuid4())
        start = self.now + timedelta(days=5)
        end = start + timedelta(hours=3)

        payload = {
            'draft_id': draft_id,
            'publish': False,
            'event': {
                'title': 'Tech Meetup 2026',
                'venue_id': self.venue.id,
                'date': start.isoformat(),
                'ends_at': end.isoformat(),
            },
            'staff': [],
            'tables': [],
            'guests': [],
        }

        # 1st request
        req1 = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=payload,
            format='json',
            HTTP_IDEMPOTENCY_KEY=draft_id,
        )
        force_authenticate(req1, user=self.organizer)
        view = EventViewSet.as_view({'post': 'wizard_submit'})
        res1 = view(req1)
        self.assertEqual(res1.status_code, status.HTTP_201_CREATED)

        # 2nd request
        req2 = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=payload,
            format='json',
            HTTP_IDEMPOTENCY_KEY=draft_id,
        )
        force_authenticate(req2, user=self.organizer)
        res2 = view(req2)
        self.assertEqual(res2.status_code, status.HTTP_201_CREATED)

        # Ensure only 1 event was created
        self.assertEqual(Event.objects.filter(title='Tech Meetup 2026').count(), 1)

    def test_wizard_submit_venue_conflict_returns_409(self):
        """Submitting an event that conflicts with an existing event returns 409 Conflict."""
        start = self.now + timedelta(days=1, hours=10)
        end = start + timedelta(hours=4)

        # Existing upcoming event
        Event.objects.create(
            organizer=self.organizer,
            venue=self.venue,
            venue_name=self.venue.name,
            title='Existing Event',
            date=start,
            ends_at=end,
            status=EventStatus.UPCOMING,
            is_active=True,
        )

        # Overlapping submission
        conflict_start = start + timedelta(hours=1)
        conflict_end = conflict_start + timedelta(hours=3)
        payload = {
            'draft_id': str(uuid.uuid4()),
            'event': {
                'title': 'Conflicting Event',
                'venue_id': self.venue.id,
                'date': conflict_start.isoformat(),
                'ends_at': conflict_end.isoformat(),
            },
            'staff': [],
            'tables': [],
            'guests': [],
        }

        req = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=payload,
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        view = EventViewSet.as_view({'post': 'wizard_submit'})
        res = view(req)

        self.assertEqual(res.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(res.data['code'], 'venue_conflict')
        self.assertIn('next_available_slots', res.data)
        self.assertEqual(Event.objects.filter(title='Conflicting Event').count(), 0)

    def test_wizard_submit_table_capacity_overflow_returns_400(self):
        """Submitting guest headcount exceeding table capacity aborts transaction with 400."""
        start = self.now + timedelta(days=10)
        end = start + timedelta(hours=4)

        payload = {
            'draft_id': str(uuid.uuid4()),
            'event': {
                'title': 'Overbooked Event',
                'venue_id': self.venue.id,
                'date': start.isoformat(),
                'ends_at': end.isoformat(),
            },
            'tables': [
                {
                    'table_number': '1',
                    'name': 'Small Table',
                    'capacity': 2,
                }
            ],
            'guests': [
                {
                    'snapshot_name': 'Guest One',
                    'snapshot_phone': '+966544444444',
                    'allowed_companions': 2, # total party = 3, capacity = 2!
                    'table_number': '1',
                }
            ],
        }

        req = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=payload,
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        view = EventViewSet.as_view({'post': 'wizard_submit'})
        res = view(req)

        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('tables', res.data)
        self.assertEqual(Event.objects.filter(title='Overbooked Event').count(), 0)

    def test_wizard_submit_event_pass_single_and_per_host(self):
        """wizard_submit atomically creates EventHost rows and single or per-host EventPasses."""
        start = self.now + timedelta(days=12)
        end = start + timedelta(hours=5)

        # 1. Single shared pass with multiple hosts
        single_payload = {
            'draft_id': str(uuid.uuid4()),
            'publish': True,
            'event': {
                'title': 'Single Pass Wedding',
                'venue_id': self.venue.id,
                'date': start.isoformat(),
                'ends_at': end.isoformat(),
                'expected_guests': 250,
                'access_mode': 'event_pass',
                'invitation_config': {'template_id': 'wedding_royal_arch'},
            },
            'hosts': [
                {'name': 'Ahmed Family', 'phone': '+218911111111', 'notes': 'Groom'},
                {'name': 'Sara Family', 'phone': '+218922222222', 'notes': 'Bride'},
            ],
            'pass_config': {
                'quota': 250,
                'separate_per_host': False,
                'label': 'Main Pass',
            },
        }
        req1 = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=single_payload,
            format='json',
        )
        force_authenticate(req1, user=self.organizer)
        view = EventViewSet.as_view({'post': 'wizard_submit'})
        res1 = view(req1)

        self.assertEqual(res1.status_code, status.HTTP_201_CREATED, res1.data)
        ev1 = Event.objects.get(title='Single Pass Wedding')
        self.assertEqual(ev1.access_mode, 'event_pass')
        self.assertEqual(EventHost.objects.filter(event=ev1).count(), 2)
        passes1 = EventPass.objects.filter(event=ev1)
        self.assertEqual(passes1.count(), 1)
        self.assertEqual(passes1.first().quota, 250)
        self.assertEqual(passes1.first().label, 'Main Pass')
        self.assertIn('event_hosts', res1.data['changes'])
        self.assertIn('event_passes', res1.data['changes'])

        # 2. Separate pass per host
        start2 = self.now + timedelta(days=15)
        end2 = start2 + timedelta(hours=5)
        per_host_payload = {
            'draft_id': str(uuid.uuid4()),
            'publish': True,
            'event': {
                'title': 'Per Host Pass Wedding',
                'venue_id': self.venue.id,
                'date': start2.isoformat(),
                'ends_at': end2.isoformat(),
                'expected_guests': 300,
                'access_mode': 'event_pass',
            },
            'hosts': [
                {'name': 'Groom Host', 'phone': '+218933333333'},
                {'name': 'Bride Host', 'phone': '+218944444444'},
            ],
            'pass_config': {
                'quota': 300,
                'separate_per_host': True,
            },
        }
        req2 = self.factory.post(
            '/api/events/events/wizard-submit/',
            data=per_host_payload,
            format='json',
        )
        force_authenticate(req2, user=self.organizer)
        res2 = view(req2)

        self.assertEqual(res2.status_code, status.HTTP_201_CREATED, res2.data)
        ev2 = Event.objects.get(title='Per Host Pass Wedding')
        self.assertEqual(EventHost.objects.filter(event=ev2).count(), 2)
        passes2 = list(EventPass.objects.filter(event=ev2).order_by('id'))
        self.assertEqual(len(passes2), 2)
        self.assertEqual([p.label for p in passes2], ['Groom Host', 'Bride Host'])
        self.assertTrue(all(p.quota == 150 for p in passes2))
