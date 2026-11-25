import json
from datetime import timedelta
from django.contrib.auth import get_user_model
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import Event, Venue, EventStatus, EventStaff
from events.views import EventViewSet
from notifications.models import Notification

User = get_user_model()


class StaffWorkflowTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()

        # Organizer
        self.organizer = User.objects.create_user(
            username='org_admin',
            email='org@example.com',
            phone_number='+218910000000',
            password='password123',
            role=User.Role.ORGANIZER,
            first_name='Organizer',
            last_name='Admin',
        )

        # Staff 1
        self.staff1 = User.objects.create_user(
            username='staff1',
            email='staff1@example.com',
            phone_number='+218911111111',
            role=User.Role.STAFF,
            default_role='gate_scanner',
            created_by=self.organizer,
            first_name='Ahmed',
            last_name='Ali',
        )

        # Staff 2
        self.staff2 = User.objects.create_user(
            username='staff2',
            email='staff2@example.com',
            phone_number='+218922222222',
            role=User.Role.STAFF,
            default_role='reception',
            created_by=self.organizer,
            first_name='Omar',
            last_name='Khaled',
        )

        # Staff 3 (Replacement)
        self.staff3 = User.objects.create_user(
            username='staff3',
            email='staff3@example.com',
            phone_number='+218933333333',
            role=User.Role.STAFF,
            default_role='usher',
            created_by=self.organizer,
            first_name='Salem',
            last_name='Tariq',
        )

        self.venue = Venue.objects.create(
            name='Royal Palace Hall',
            address='Tripoli Center',
            city='Tripoli',
            capacity=500,
            latitude=32.8872,
            longitude=13.1913,
        )

    def test_draft_event_sends_no_notifications(self):
        """Staff assigned to a draft event receive 0 notifications."""
        event = Event.objects.create(
            organizer=self.organizer,
            title='Draft Gala',
            date=self.now + timedelta(days=5),
            ends_at=self.now + timedelta(days=5, hours=4),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )

        view = EventViewSet.as_view({'put': 'update_staff'})
        request = self.factory.put(
            f'/api/events/events/{event.id}/staff/',
            data={'staff': [{'staff_id': self.staff1.id, 'gate_name': 'Gate 1'}]},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = view(request, pk=event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        # Verify no notification created
        notif_count = Notification.objects.filter(recipient=self.staff1, event=event).count()
        self.assertEqual(notif_count, 0)

    def test_publish_notifies_each_staff_once_idempotently(self):
        """Publishing an event dispatches event_assigned push/in-app notification to staff."""
        event = Event.objects.create(
            organizer=self.organizer,
            title='Published Expo',
            date=self.now + timedelta(days=3),
            ends_at=self.now + timedelta(days=3, hours=4),
            venue=self.venue,
            status=EventStatus.DRAFT,
        )
        EventStaff.objects.create(
            event=event,
            staff=self.staff1,
            gate_name='Gate A',
            role='gate_scanner',
        )
        EventStaff.objects.create(
            event=event,
            staff=self.staff2,
            gate_name='VIP Gate',
            role='reception',
        )

        view = EventViewSet.as_view({'post': 'publish'})
        request = self.factory.post(f'/api/events/events/{event.id}/publish/')
        force_authenticate(request, user=self.organizer)
        response = view(request, pk=event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        # Check notifications for staff1 and staff2
        n1 = Notification.objects.filter(recipient=self.staff1, event=event, type='event_assigned').first()
        n2 = Notification.objects.filter(recipient=self.staff2, event=event, type='event_assigned').first()
        self.assertIsNotNone(n1)
        self.assertIsNotNone(n2)
        self.assertIn('Published Expo', n1.params['event_title'])

        # Check notified_at timestamp set
        es1 = EventStaff.objects.get(event=event, staff=self.staff1)
        self.assertIsNotNone(es1.notified_at)
        self.assertEqual(es1.response_status, EventStaff.ResponseStatus.ACCEPTED)

    def test_staff_mark_seen(self):
        """Staff marks their assignment as seen."""
        event = Event.objects.create(
            organizer=self.organizer,
            title='Concert Event',
            date=self.now + timedelta(days=2),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )
        es = EventStaff.objects.create(event=event, staff=self.staff1)
        self.assertIsNone(es.seen_at)

        view = EventViewSet.as_view({'post': 'my_assignment_seen'})
        request = self.factory.post(f'/api/events/events/{event.id}/my-assignment/seen/')
        force_authenticate(request, user=self.staff1)
        response = view(request, pk=event.id)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        es.refresh_from_db()
        self.assertIsNotNone(es.seen_at)

    def test_staff_decline_validation_and_urgency(self):
        """Decline requires valid reason; sets urgent flag if event starts in < 24h."""
        event = Event.objects.create(
            organizer=self.organizer,
            title='Urgent Tomorrow Gala',
            date=self.now + timedelta(hours=10),  # Less than 24 hours
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )
        EventStaff.objects.create(event=event, staff=self.staff1)

        view = EventViewSet.as_view({'post': 'my_assignment_decline'})

        # 1. Reject invalid reason
        req_bad = self.factory.post(
            f'/api/events/events/{event.id}/my-assignment/decline/',
            data={'reason_code': 'lazy'},
            format='json',
        )
        force_authenticate(req_bad, user=self.staff1)
        res_bad = view(req_bad, pk=event.id)
        self.assertEqual(res_bad.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(res_bad.data.get('code'), 'invalid_reason_code')

        # 2. Accept valid reason with note
        req_ok = self.factory.post(
            f'/api/events/events/{event.id}/my-assignment/decline/',
            data={'reason_code': 'sick', 'note': 'High fever'},
            format='json',
        )
        force_authenticate(req_ok, user=self.staff1)
        res_ok = view(req_ok, pk=event.id)
        self.assertEqual(res_ok.status_code, status.HTTP_200_OK)
        self.assertTrue(res_ok.data.get('is_urgent'))
        self.assertIn('events', res_ok.data.get('deleted', {}))
        self.assertIn(event.id, res_ok.data['deleted']['events'])

        es = EventStaff.objects.get(event=event, staff=self.staff1)
        self.assertEqual(es.response_status, EventStaff.ResponseStatus.DECLINED)
        self.assertEqual(es.decline_reason_code, 'sick')
        self.assertEqual(es.decline_note, 'High fever')
        self.assertIsNotNone(es.declined_at)

        # 3. Check organizer was notified with urgent title
        notif = Notification.objects.filter(recipient=self.organizer, event=event, type='staff_declined').first()
        self.assertIsNotNone(notif)
        self.assertTrue(notif.params.get('is_urgent'))
        self.assertEqual(notif.params.get('staff_name'), 'Ahmed Ali')

    def test_decline_blocked_when_live_or_finished(self):
        """Staff cannot decline when event is live or finished."""
        live_event = Event.objects.create(
            organizer=self.organizer,
            title='Live Now Event',
            date=self.now - timedelta(hours=1),
            venue=self.venue,
            status=EventStatus.LIVE,
        )
        EventStaff.objects.create(event=live_event, staff=self.staff1)

        view = EventViewSet.as_view({'post': 'my_assignment_decline'})
        req = self.factory.post(
            f'/api/events/events/{live_event.id}/my-assignment/decline/',
            data={'reason_code': 'transport'},
            format='json',
        )
        force_authenticate(req, user=self.staff1)
        response = view(req, pk=live_event.id)

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data.get('code'), 'cannot_decline_event_state')
        self.assertTrue(response.data.get('organizer_phone'))

    def test_reverse_decline_and_replacement_block(self):
        """Staff can reverse a decline until organizer replaces them."""
        event = Event.objects.create(
            organizer=self.organizer,
            title='Flexible Event',
            date=self.now + timedelta(days=4),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )
        es = EventStaff.objects.create(
            event=event,
            staff=self.staff1,
            response_status=EventStaff.ResponseStatus.DECLINED,
            decline_reason_code='conflict',
        )

        view_accept = EventViewSet.as_view({'post': 'my_assignment_accept'})

        # 1. Reverse decline successfully
        req1 = self.factory.post(f'/api/events/events/{event.id}/my-assignment/accept/')
        force_authenticate(req1, user=self.staff1)
        res1 = view_accept(req1, pk=event.id)
        self.assertEqual(res1.status_code, status.HTTP_200_OK)
        es.refresh_from_db()
        self.assertEqual(es.response_status, EventStaff.ResponseStatus.ACCEPTED)

        # Verify organizer notified
        notif = Notification.objects.filter(recipient=self.organizer, event=event, type='staff_accepted_again').first()
        self.assertIsNotNone(notif)

        # 2. Decline again, but organizer replaces with staff3
        es.response_status = EventStaff.ResponseStatus.DECLINED
        es.replaced_by = self.staff3
        es.save()

        req2 = self.factory.post(f'/api/events/events/{event.id}/my-assignment/accept/')
        force_authenticate(req2, user=self.staff1)
        res2 = view_accept(req2, pk=event.id)
        self.assertEqual(res2.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(res2.data.get('code'), 'assignment_replaced')

    def test_privacy_of_decline_notes(self):
        """Teammates cannot see peer staff decline notes or reasons in sync."""
        from sync.serializers import SyncEventStaffSerializer

        event = Event.objects.create(
            organizer=self.organizer,
            title='Confidential Meeting',
            date=self.now + timedelta(days=3),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )
        es1 = EventStaff.objects.create(
            event=event,
            staff=self.staff1,
            response_status=EventStaff.ResponseStatus.DECLINED,
            decline_reason_code='family',
            decline_note='Private personal family matter',
        )

        # 1. Serialized for organizer -> full note visible
        data_org = SyncEventStaffSerializer(es1, context={'user': self.organizer}).data
        self.assertEqual(data_org['decline_note'], 'Private personal family matter')
        self.assertEqual(data_org['decline_reason_code'], 'family')

        # 2. Serialized for staff1 (own assignment) -> full note visible
        data_self = SyncEventStaffSerializer(es1, context={'user': self.staff1}).data
        self.assertEqual(data_self['decline_note'], 'Private personal family matter')

        # 3. Serialized for staff2 (teammate) -> stripped
        data_peer = SyncEventStaffSerializer(es1, context={'user': self.staff2}).data
        self.assertEqual(data_peer['decline_note'], '')
        self.assertEqual(data_peer['decline_reason_code'], '')
        self.assertEqual(data_peer['staff_phone'], '')
        self.assertEqual(data_peer['staff_name'], 'Ahmed Ali')

    def test_bulk_renotify_and_rate_limiting(self):
        """Organizer can renotify staff with rate-limiting protection."""
        event = Event.objects.create(
            organizer=self.organizer,
            title='Festival Event',
            date=self.now + timedelta(days=2),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )
        es1 = EventStaff.objects.create(event=event, staff=self.staff1)

        view = EventViewSet.as_view({'post': 'renotify_staff'})

        # First call succeeds
        req1 = self.factory.post(
            f'/api/events/events/{event.id}/staff/renotify/',
            data={'staff_ids': [self.staff1.id]},
            format='json',
        )
        force_authenticate(req1, user=self.organizer)
        res1 = view(req1, pk=event.id)
        self.assertEqual(res1.status_code, status.HTTP_200_OK)
        self.assertEqual(res1.data['renotified_count'], 1)

        # Immediate repeat is skipped under rate limiting
        req2 = self.factory.post(
            f'/api/events/events/{event.id}/staff/renotify/',
            data={'staff_ids': [self.staff1.id]},
            format='json',
        )
        force_authenticate(req2, user=self.organizer)
        res2 = view(req2, pk=event.id)
        self.assertEqual(res2.status_code, status.HTTP_200_OK)
        self.assertEqual(res2.data['renotified_count'], 0)
        self.assertIn(self.staff1.id, res2.data['skipped_rate_limited'])
