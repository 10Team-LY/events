from datetime import datetime, timedelta
from decimal import Decimal
from django.contrib.auth import get_user_model
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import Venue, Event, EventGuest, Table, EventStatus
from events.views import VenueViewSet, EventViewSet
from events.tasks import delete_stale_draft_events
from events.availability_service import check_venue_conflicts, get_venues_availability, find_next_available_slots

UserModel = get_user_model()


class VenueSchedulingAndDraftsTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.venue_list_view = VenueViewSet.as_view({'get': 'list', 'post': 'create'})
        self.venue_availability_view = VenueViewSet.as_view({'get': 'availability'})
        self.venue_schedule_view = VenueViewSet.as_view({'get': 'schedule'})
        self.event_list_view = EventViewSet.as_view({'get': 'list', 'post': 'create'})
        self.event_detail_view = EventViewSet.as_view({'get': 'retrieve', 'delete': 'destroy'})
        self.event_publish_view = EventViewSet.as_view({'post': 'publish'})

        self.organizer = UserModel.objects.create_user(
            username='organizer_sch',
            email='organizer_sch@example.com',
            password='password123',
            role=UserModel.Role.ORGANIZER,
        )
        self.staff_user = UserModel.objects.create_user(
            username='staff_sch',
            email='staff_sch@example.com',
            password='password123',
            role=UserModel.Role.STAFF,
            created_by=self.organizer,
        )

        self.venue = Venue.objects.create(
            name="Tripoli Grand Ballroom",
            address="Martyrs Square, Tripoli",
            city="Tripoli",
            latitude=Decimal("32.887200"),
            longitude=Decimal("13.191300"),
            capacity=300,
            is_active=True,
        )

    def test_default_ends_at_calculation(self):
        """New event without ends_at defaults to starts_at + 4 hours."""
        start = timezone.now() + timedelta(days=2)
        event = Event.objects.create(
            organizer=self.organizer,
            title="Auto Duration Gala",
            date=start,
            venue=self.venue,
        )
        self.assertIsNotNone(event.ends_at)
        self.assertEqual(event.ends_at, start + timedelta(hours=4))
        self.assertEqual(event.duration_minutes, 240)

    def test_venue_overlap_semantics(self):
        """Half-open [start, end) semantics: overlapping is a conflict, back-to-back is allowed."""
        t1 = timezone.now() + timedelta(days=3, hours=10)
        t2 = t1 + timedelta(hours=4)  # 10:00 - 14:00
        t3 = t2 + timedelta(hours=4)  # 14:00 - 18:00

        # Existing upcoming event
        event1 = Event.objects.create(
            organizer=self.organizer,
            title="Morning Seminar",
            date=t1,
            ends_at=t2,
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

        # Overlapping slot: 12:00 - 16:00
        overlap_conflicts = check_venue_conflicts(
            venue_id=self.venue.id,
            start=t1 + timedelta(hours=2),
            end=t1 + timedelta(hours=6),
        )
        self.assertEqual(len(overlap_conflicts), 1)
        self.assertEqual(overlap_conflicts[0].id, event1.id)

        # Back-to-back slot: exactly starting at 14:00 when event1 ends
        back_to_back_conflicts = check_venue_conflicts(
            venue_id=self.venue.id,
            start=t2,
            end=t3,
        )
        self.assertEqual(len(back_to_back_conflicts), 0)

    def test_draft_cancelled_finished_events_ignored_in_conflict_checks(self):
        """Draft, cancelled, and finished events never block a venue."""
        t1 = timezone.now() + timedelta(days=4, hours=10)
        t2 = t1 + timedelta(hours=4)

        # Draft event
        draft_ev = Event.objects.create(
            organizer=self.organizer,
            title="Draft Event",
            date=t1,
            ends_at=t2,
            venue=self.venue,
            status=EventStatus.DRAFT,
        )
        conflicts = check_venue_conflicts(self.venue.id, t1, t2)
        self.assertEqual(len(conflicts), 0)

        # Cancelled event
        draft_ev.status = EventStatus.CANCELLED
        draft_ev.save()
        conflicts = check_venue_conflicts(self.venue.id, t1, t2)
        self.assertEqual(len(conflicts), 0)

        # Finished event
        draft_ev.status = EventStatus.FINISHED
        draft_ev.save()
        conflicts = check_venue_conflicts(self.venue.id, t1, t2)
        self.assertEqual(len(conflicts), 0)

    def test_venue_availability_endpoint(self):
        """GET /api/events/venues/availability/ returns available, conflicts, and next_available_slots."""
        t1 = timezone.now() + timedelta(days=5, hours=14)
        t2 = t1 + timedelta(hours=4)

        Event.objects.create(
            organizer=self.organizer,
            title="Afternoon Forum",
            date=t1,
            ends_at=t2,
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

        req = self.factory.get(
            "/api/events/venues/availability/",
            {"venue_ids": str(self.venue.id), "start": t1.isoformat(), "end": t2.isoformat()},
        )
        force_authenticate(req, user=self.organizer)
        resp = self.venue_availability_view(req)

        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(len(resp.data), 1)
        item = resp.data[0]
        self.assertEqual(item['venue_id'], self.venue.id)
        self.assertFalse(item['available'])
        self.assertEqual(len(item['conflicts']), 1)
        self.assertEqual(item['conflicts'][0]['title'], "Afternoon Forum")
        self.assertTrue(len(item['next_available_slots']) > 0)

    def test_venue_schedule_endpoint(self):
        """GET /api/events/venues/{id}/schedule/ returns paginated upcoming/live bookings."""
        t1 = timezone.now() + timedelta(days=1)
        ev = Event.objects.create(
            organizer=self.organizer,
            title="Booked Evening",
            date=t1,
            ends_at=t1 + timedelta(hours=3),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

        req = self.factory.get(f"/api/events/venues/{self.venue.id}/schedule/")
        force_authenticate(req, user=self.organizer)
        resp = self.venue_schedule_view(req, pk=self.venue.id)

        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        # Results can be paginated or list
        results = resp.data.get('results', resp.data)
        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]['id'], ev.id)
        self.assertEqual(results[0]['title'], "Booked Evening")

    def test_publish_validations_and_conflict_handling(self):
        """Publish validates future start, detects venue conflict (409), and returns envelope with warnings."""
        t1 = timezone.now() + timedelta(days=6, hours=18)
        t2 = t1 + timedelta(hours=4)

        # Existing booked event
        Event.objects.create(
            organizer=self.organizer,
            title="Existing Wedding",
            date=t1,
            ends_at=t2,
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

        # Draft event colliding with existing
        colliding_draft = Event.objects.create(
            organizer=self.organizer,
            title="Colliding Concert",
            date=t1 + timedelta(hours=1),
            ends_at=t2 + timedelta(hours=1),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )

        req = self.factory.post(f"/api/events/events/{colliding_draft.id}/publish/")
        force_authenticate(req, user=self.organizer)
        resp = self.event_publish_view(req, pk=colliding_draft.id)

        # Should return 409 venue_conflict with next_available_slots
        self.assertEqual(resp.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(resp.data['code'], 'venue_conflict')
        self.assertIn('conflicting_event', resp.data)
        self.assertIn('next_available_slots', resp.data)

        # Move colliding draft to non-conflicting time and publish
        colliding_draft.date = t2 + timedelta(hours=1)
        colliding_draft.ends_at = t2 + timedelta(hours=5)
        colliding_draft.save()

        # Add unseated guest to verify warnings
        EventGuest.objects.create(
            event=colliding_draft,
            snapshot_name="Omar Al-Mokhtar",
            snapshot_phone="+218912345678",
        )

        req2 = self.factory.post(f"/api/events/events/{colliding_draft.id}/publish/")
        force_authenticate(req2, user=self.organizer)
        resp2 = self.event_publish_view(req2, pk=colliding_draft.id)

        self.assertEqual(resp2.status_code, status.HTTP_200_OK)
        colliding_draft.refresh_from_db()
        self.assertEqual(colliding_draft.status, EventStatus.UPCOMING)
        self.assertIsNotNone(colliding_draft.published_at)

        # Envelope contains warnings
        self.assertIn('warnings', resp2.data)
        warning_codes = [w['code'] for w in resp2.data['warnings']]
        self.assertIn('unseated_guests', warning_codes)
        self.assertIn('no_staff', warning_codes)

    def test_draft_delete_allowed(self):
        """A draft event can be deleted directly even if it has guests."""
        draft = Event.objects.create(
            organizer=self.organizer,
            title="Draft to Delete",
            date=timezone.now() + timedelta(days=2),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )
        EventGuest.objects.create(
            event=draft,
            snapshot_name="Guest in draft",
            snapshot_phone="+218923456789",
        )

        req = self.factory.delete(f"/api/events/events/{draft.id}/")
        force_authenticate(req, user=self.organizer)
        resp = self.event_detail_view(req, pk=draft.id)

        self.assertIn(resp.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])
        self.assertFalse(Event.objects.filter(id=draft.id).exists())

    def test_draft_cleanup_celery_task(self):
        """Celery task purges drafts older than 30 days and ignores recent drafts."""
        now = timezone.now()
        # Old draft
        old_draft = Event.objects.create(
            organizer=self.organizer,
            title="Old Stale Draft",
            date=now + timedelta(days=5),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )
        # Update updated_at manually to 35 days ago
        Event.objects.filter(id=old_draft.id).update(updated_at=now - timedelta(days=35))

        # Recent draft
        recent_draft = Event.objects.create(
            organizer=self.organizer,
            title="Recent Draft",
            date=now + timedelta(days=5),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )

        purged_count = delete_stale_draft_events(retention_days=30)
        self.assertEqual(purged_count, 1)
        self.assertFalse(Event.objects.filter(id=old_draft.id).exists())
        self.assertTrue(Event.objects.filter(id=recent_draft.id).exists())
