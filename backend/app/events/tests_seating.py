import json
from datetime import timedelta
from django.contrib.auth import get_user_model
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import Event, Venue, EventStatus, EventGuest, Table
from events.seating_service import (
    calculate_party_seats,
    get_table_occupancy,
    generate_tables_for_event,
    copy_tables_from_event,
    auto_seat_guests_for_event,
    move_guests_atomically,
)
from events.views import EventViewSet, GuestViewSet, TableViewSet

User = get_user_model()


class SeatingServiceTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()

        self.organizer = User.objects.create_user(
            username='org_user',
            email='org@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )

        self.venue = Venue.objects.create(
            name='Al-Mahari Ballroom',
            city='Tripoli',
            capacity=300,
        )

        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Wedding of Omar & Sarah',
            date=self.now + timedelta(days=7),
            ends_at=self.now + timedelta(days=7, hours=4),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

    def test_universal_seat_accounting(self):
        """Universal seat accounting calculates correct party sizes."""
        # Declined -> 0
        self.assertEqual(calculate_party_seats('declined', confirmed_companions=2, allowed_companions=2), 0)

        # Confirmed -> 1 + confirmed_companions
        self.assertEqual(calculate_party_seats('confirmed', confirmed_companions=3, allowed_companions=5), 4)
        self.assertEqual(calculate_party_seats('confirmed', confirmed_companions=0, allowed_companions=2), 1)

        # Pending -> 1 + allowed_companions
        self.assertEqual(calculate_party_seats('pending', confirmed_companions=0, allowed_companions=2), 3)
        self.assertEqual(calculate_party_seats(None, confirmed_companions=0, allowed_companions=1), 2)

    def test_generate_and_copy_tables(self):
        """Generates tables with shape and zone, and copies them to another event."""
        tables = generate_tables_for_event(
            event=self.event,
            count=5,
            capacity=8,
            start_number=1,
            shape='round',
            zone='VIP',
        )
        self.assertEqual(len(tables), 5)
        self.assertEqual(tables[0].capacity, 8)
        self.assertEqual(tables[0].shape, 'round')
        self.assertEqual(tables[0].zone, 'VIP')

        # Create target event
        target_event = Event.objects.create(
            organizer=self.organizer,
            title='Second Event',
            date=self.now + timedelta(days=14),
            ends_at=self.now + timedelta(days=14, hours=4),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

        copied = copy_tables_from_event(target_event, self.event)
        self.assertEqual(len(copied), 5)
        self.assertEqual(target_event.tables.count(), 5)
        self.assertEqual(copied[0].capacity, 8)
        self.assertEqual(copied[0].zone, 'VIP')

    def test_auto_seat_dry_run_vs_apply(self):
        """Auto-seat dry run returns preview diff without saving; apply updates DB."""
        # Generate 2 tables of capacity 4
        t1 = Table.objects.create(event=self.event, table_number='1', capacity=4)
        t2 = Table.objects.create(event=self.event, table_number='2', capacity=4)

        # 3 guests: (1 guest with 1 companion confirmed = 2 heads), (1 guest with 0 comp confirmed = 1 head), (1 guest pending with 1 allowed = 2 heads)
        g1 = EventGuest.objects.create(
            event=self.event, snapshot_name='Guest One', snapshot_phone='+218911',
            rsvp_status='confirmed', confirmed_companions=1,
        )
        g2 = EventGuest.objects.create(
            event=self.event, snapshot_name='Guest Two', snapshot_phone='+218912',
            rsvp_status='confirmed', confirmed_companions=0,
        )
        g3 = EventGuest.objects.create(
            event=self.event, snapshot_name='Guest Three', snapshot_phone='+218913',
            rsvp_status='pending', allowed_companions=1,
        )

        # Dry run
        dry_result = auto_seat_guests_for_event(self.event, mode='balanced', dry_run=True)
        self.assertTrue(dry_result['dry_run'])
        self.assertEqual(dry_result['stats']['total_candidates'], 3)
        self.assertEqual(dry_result['stats']['seated_count'], 3)

        # Verify DB is unchanged
        g1.refresh_from_db()
        self.assertIsNone(g1.table)

        # Apply
        apply_result = auto_seat_guests_for_event(self.event, mode='balanced', dry_run=False)
        self.assertFalse(apply_result['dry_run'])

        # Verify DB is updated
        g1.refresh_from_db()
        g2.refresh_from_db()
        g3.refresh_from_db()
        self.assertIsNotNone(g1.table)
        self.assertIsNotNone(g2.table)
        self.assertIsNotNone(g3.table)

    def test_locked_guest_protection(self):
        """Locked guests are not moved during auto-seating."""
        t1 = Table.objects.create(event=self.event, table_number='1', capacity=4)
        t2 = Table.objects.create(event=self.event, table_number='2', capacity=4)

        # Locked guest on table 1
        g_locked = EventGuest.objects.create(
            event=self.event, snapshot_name='VIP Minister', snapshot_phone='+218999',
            table=t1, seat_locked=True, rsvp_status='confirmed', confirmed_companions=0,
        )
        # Unseated guest
        g_free = EventGuest.objects.create(
            event=self.event, snapshot_name='Regular Guest', snapshot_phone='+218888',
            rsvp_status='confirmed', confirmed_companions=0,
        )

        auto_seat_guests_for_event(self.event, mode='sequential', only_unseated=False, dry_run=False)

        g_locked.refresh_from_db()
        self.assertEqual(g_locked.table_id, t1.id)
        self.assertTrue(g_locked.seat_locked)

    def test_move_guests_capacity_enforcement(self):
        """Moving guests to a full table raises over-capacity error unless force=True."""
        t1 = Table.objects.create(event=self.event, table_number='1', capacity=2)
        t2 = Table.objects.create(event=self.event, table_number='2', capacity=2)

        # 2 guests at t2
        g1 = EventGuest.objects.create(
            event=self.event, snapshot_name='G1', snapshot_phone='+218111',
            table=t2, rsvp_status='confirmed', confirmed_companions=0,
        )
        g2 = EventGuest.objects.create(
            event=self.event, snapshot_name='G2', snapshot_phone='+218112',
            table=t2, rsvp_status='confirmed', confirmed_companions=0,
        )

        # 1 guest already at t1 (takes 2 heads with companion)
        g_at_t1 = EventGuest.objects.create(
            event=self.event, snapshot_name='G3', snapshot_phone='+218113',
            table=t1, rsvp_status='confirmed', confirmed_companions=1,
        )

        # Attempt to move g1 to t1 without force (exceeds capacity: 2 + 1 > 2)
        from rest_framework.exceptions import ValidationError
        with self.assertRaises(ValidationError):
            move_guests_atomically(self.event, guest_ids=[g1.id], target_table_id=t1.id, force=False)

        # Move with force=True succeeds
        result = move_guests_atomically(self.event, guest_ids=[g1.id], target_table_id=t1.id, force=True)
        self.assertTrue(result['success'])
        g1.refresh_from_db()
        self.assertEqual(g1.table_id, t1.id)

    def test_delete_table_blocked_when_guests_seated(self):
        """Deleting a table with seated guests returns 409 Conflict."""
        t1 = Table.objects.create(event=self.event, table_number='1', capacity=4)
        EventGuest.objects.create(
            event=self.event, snapshot_name='G1', snapshot_phone='+218111',
            table=t1, rsvp_status='confirmed',
        )

        view = TableViewSet.as_view({'delete': 'destroy'})
        request = self.factory.delete(f'/api/events/tables/{t1.id}/')
        force_authenticate(request, user=self.organizer)

        response = view(request, pk=t1.id)
        self.assertEqual(response.status_code, status.HTTP_409_CONFLICT)
