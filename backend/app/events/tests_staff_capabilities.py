import json
from datetime import timedelta
from django.contrib.auth import get_user_model
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import Event, Venue, EventStatus, EventGuest, Table, Task, EventStaff, CheckInLog
from events.capabilities import (
    get_preset_capabilities,
    CAP_SCAN_TICKETS,
    CAP_MANUAL_CHECKIN,
    CAP_VIEW_GUESTS,
    CAP_VIEW_PHONE_NUMBERS,
    CAP_EDIT_RSVP,
    CAP_SEAT_GUESTS,
    CAP_COMPLETE_TASKS,
)
from events.views import EventViewSet, GuestViewSet, CheckInView, TaskViewSet

User = get_user_model()


class StaffCapabilitiesTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()

        # Organizer
        self.organizer = User.objects.create_user(
            username='org_user',
            email='org@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )

        # Staff users with default roles
        self.staff_scanner = User.objects.create_user(
            username='staff_scanner',
            phone_number='+218911111111',
            role=User.Role.STAFF,
            default_role='gate_scanner',
            created_by=self.organizer,
        )
        self.staff_reception = User.objects.create_user(
            username='staff_reception',
            phone_number='+218922222222',
            role=User.Role.STAFF,
            default_role='reception',
            created_by=self.organizer,
        )
        self.staff_usher = User.objects.create_user(
            username='staff_usher',
            phone_number='+218933333333',
            role=User.Role.STAFF,
            default_role='usher',
            created_by=self.organizer,
        )
        self.staff_supervisor = User.objects.create_user(
            username='staff_supervisor',
            phone_number='+218944444444',
            role=User.Role.STAFF,
            default_role='supervisor',
            created_by=self.organizer,
        )

        # Venue
        self.venue = Venue.objects.create(
            name='Tripoli Grand Palace',
            city='Tripoli',
            capacity=500,
        )

        # Published event
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Tech Libya 2026',
            date=self.now + timedelta(days=2),
            ends_at=self.now + timedelta(days=2, hours=4),
            venue=self.venue,
            status=EventStatus.UPCOMING,
        )

        # Draft event
        self.draft_event = Event.objects.create(
            organizer=self.organizer,
            title='Draft Private Event',
            date=self.now + timedelta(days=5),
            ends_at=self.now + timedelta(days=5, hours=4),
            status=EventStatus.DRAFT,
        )

        # Table & Guests
        self.table = Table.objects.create(
            event=self.event,
            table_number='1',
            capacity=10,
        )
        self.guest = EventGuest.objects.create(
            event=self.event,
            snapshot_name='Ahmad Al-Mansour',
            snapshot_phone='+218919999999',
            table=self.table,
            rsvp_status='confirmed',
        )

    def test_default_role_presets(self):
        """Validates that default role presets match required capabilities."""
        scanner_caps = get_preset_capabilities('gate_scanner')
        self.assertIn(CAP_SCAN_TICKETS, scanner_caps)
        self.assertIn(CAP_MANUAL_CHECKIN, scanner_caps)
        self.assertIn(CAP_VIEW_GUESTS, scanner_caps)
        self.assertNotIn(CAP_SEAT_GUESTS, scanner_caps)

        reception_caps = get_preset_capabilities('reception')
        self.assertIn(CAP_VIEW_GUESTS, reception_caps)
        self.assertIn(CAP_MANUAL_CHECKIN, reception_caps)
        self.assertIn(CAP_EDIT_RSVP, reception_caps)
        self.assertIn(CAP_SEAT_GUESTS, reception_caps)
        self.assertNotIn(CAP_SCAN_TICKETS, reception_caps)

        usher_caps = get_preset_capabilities('usher')
        self.assertIn(CAP_VIEW_GUESTS, usher_caps)
        self.assertIn(CAP_SEAT_GUESTS, usher_caps)
        self.assertNotIn(CAP_SCAN_TICKETS, usher_caps)

        sup_caps = get_preset_capabilities('supervisor')
        self.assertIn(CAP_COMPLETE_TASKS, sup_caps)
        self.assertIn(CAP_VIEW_PHONE_NUMBERS, sup_caps)

    def test_staff_suggestions_generation(self):
        """GET /api/events/events/{id}/staff-suggestions/ returns role suggestions and handles conflicts."""
        view = EventViewSet.as_view({'get': 'staff_suggestions'})
        request = self.factory.get(f'/api/events/events/{self.event.id}/staff-suggestions/')
        force_authenticate(request, user=self.organizer)

        response = view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        suggestions = response.data
        self.assertEqual(len(suggestions), 4)

        # Scanner suggestion
        scanner_sug = next(s for s in suggestions if s['staff_id'] == self.staff_scanner.id)
        self.assertEqual(scanner_sug['role'], 'gate_scanner')
        self.assertIn(CAP_SCAN_TICKETS, scanner_sug['capabilities'])
        self.assertTrue(scanner_sug['included'])
        self.assertFalse(scanner_sug['has_conflict'])

    def test_update_staff_atomic_replace(self):
        """PUT /api/events/events/{id}/staff/ atomically replaces assignments."""
        view = EventViewSet.as_view({'put': 'update_staff'})
        payload = [
            {
                'staff_id': self.staff_scanner.id,
                'role': 'gate_scanner',
                'gate_name': 'Gate 1',
            },
            {
                'staff_id': self.staff_usher.id,
                'role': 'usher',
                'capabilities': [CAP_VIEW_GUESTS, CAP_SEAT_GUESTS],
            },
        ]
        request = self.factory.put(
            f'/api/events/events/{self.event.id}/staff/',
            data=payload,
            format='json',
        )
        force_authenticate(request, user=self.organizer)

        response = view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        # Check DB
        assignments = EventStaff.objects.filter(event=self.event)
        self.assertEqual(assignments.count(), 2)
        assigned_staff_ids = set(assignments.values_list('staff_id', flat=True))
        self.assertEqual(assigned_staff_ids, {self.staff_scanner.id, self.staff_usher.id})

    def test_staff_cannot_access_draft_events(self):
        """Gate staff cannot see or access draft events."""
        view = EventViewSet.as_view({'get': 'retrieve'})
        request = self.factory.get(f'/api/events/events/{self.draft_event.id}/')
        force_authenticate(request, user=self.staff_scanner)

        response = view(request, pk=self.draft_event.id)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_phone_number_masking_without_view_phone_capability(self):
        """Staff without view_phone_numbers see masked phone numbers."""
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_scanner,
            role='gate_scanner',
            capabilities=[CAP_SCAN_TICKETS, CAP_VIEW_GUESTS],
        )

        view = GuestViewSet.as_view({'get': 'retrieve'})
        request = self.factory.get(f'/api/events/guests/{self.guest.id}/?event={self.event.id}')
        force_authenticate(request, user=self.staff_scanner)

        response = view(request, pk=self.guest.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        # Phone should be masked, e.g. •••••••999
        self.assertTrue(response.data['phone'].startswith('•'))
        self.assertTrue(response.data['phone'].endswith('999'))

    def test_phone_number_unmasked_with_view_phone_capability(self):
        """Staff with view_phone_numbers see unmasked phone numbers."""
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_supervisor,
            role='supervisor',
            capabilities=[CAP_VIEW_GUESTS, CAP_VIEW_PHONE_NUMBERS],
        )

        view = GuestViewSet.as_view({'get': 'retrieve'})
        request = self.factory.get(f'/api/events/guests/{self.guest.id}/?event={self.event.id}')
        force_authenticate(request, user=self.staff_supervisor)

        response = view(request, pk=self.guest.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['phone'], '+218919999999')

    def test_checkin_requires_scan_or_manual_capability(self):
        """Staff with usher role (no scan/manual capability) is forbidden from check-in."""
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_usher,
            role='usher',
            capabilities=[CAP_VIEW_GUESTS, CAP_SEAT_GUESTS],
        )

        view = CheckInView.as_view()
        request = self.factory.post(
            '/api/events/check-in/',
            data={'qr_token': str(self.guest.qr_token)},
            format='json',
        )
        force_authenticate(request, user=self.staff_usher)

        response = view(request)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(response.data.get('code'), 'missing_capability')

    def test_task_complete_requires_capability(self):
        """Completing a task requires complete_tasks capability for staff."""
        task = Task.objects.create(
            event=self.event,
            title='Prepare stage mics',
            assigned_to=self.staff_usher,
        )
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_usher,
            role='usher',
            capabilities=[CAP_VIEW_GUESTS, CAP_SEAT_GUESTS],
        )

        view = TaskViewSet.as_view({'post': 'complete'})
        request = self.factory.post(f'/api/events/tasks/{task.id}/complete/')
        force_authenticate(request, user=self.staff_usher)

        response = view(request, pk=task.id)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_supervisor_create_event_auto_assigns_supervision(self):
        """Supervisor can create an event and automatically becomes creator and supervisor."""
        view = EventViewSet.as_view({'post': 'create'})
        payload = {
            'title': 'Supervisor Event',
            'date': (self.now + timedelta(days=3)).isoformat(),
            'venue': self.venue.id,
            'status': EventStatus.UPCOMING,
        }
        request = self.factory.post('/api/events/events/', data=payload, format='json')
        force_authenticate(request, user=self.staff_supervisor)

        response = view(request)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        created_event = Event.objects.get(id=response.data['data']['id'])
        self.assertEqual(created_event.created_by, self.staff_supervisor)
        self.assertTrue(created_event.is_supervised_by(self.staff_supervisor))

    def test_supervisor_cannot_edit_unsupervised_event(self):
        """Supervisor cannot edit an event they do not supervise."""
        other_event = Event.objects.create(
            organizer=self.organizer,
            title='Other Organizer Event',
            date=self.now + timedelta(days=4),
            status=EventStatus.UPCOMING,
        )
        view = EventViewSet.as_view({'patch': 'partial_update'})
        request = self.factory.patch(
            f'/api/events/events/{other_event.id}/',
            data={'title': 'Hacked Title'},
            format='json',
        )
        force_authenticate(request, user=self.staff_supervisor)

        response = view(request, pk=other_event.id)
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_404_NOT_FOUND])

    def test_supervisor_anti_escalation_cannot_promote_to_supervisor(self):
        """Supervisor cannot promote another staff member to supervisor."""
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_supervisor,
            role='supervisor',
            capabilities=get_preset_capabilities('supervisor'),
        )
        self.event.supervisors.add(self.staff_supervisor)

        view = EventViewSet.as_view({'put': 'update_staff'})
        payload = [
            {
                'staff_id': self.staff_scanner.id,
                'role': 'supervisor',
            }
        ]
        request = self.factory.put(f'/api/events/events/{self.event.id}/staff/', data=payload, format='json')
        force_authenticate(request, user=self.staff_supervisor)

        response = view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(response.data.get('code'), 'cannot_assign_supervisor')

    def test_checkin_sync_conflict_resolution_and_duplicates(self):
        """Batch sync handles offline scans with earliest-scan-wins resolution and safe duplicate responses."""
        from events.views import CheckInSyncView
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_scanner,
            role='gate_scanner',
            capabilities=[CAP_SCAN_TICKETS, CAP_MANUAL_CHECKIN],
        )

        view = CheckInSyncView.as_view()
        scan_time_1 = self.now - timedelta(minutes=10)
        scan_time_2 = self.now - timedelta(minutes=5)

        # First scan
        payload = {
            'scans': [
                {
                    'idempotency_key': 'key-scan-1',
                    'qr_token': str(self.guest.qr_token),
                    'companions_count': 1,
                    'gate_name': 'North Gate',
                    'scanned_at': scan_time_2.isoformat(),
                }
            ]
        }
        req = self.factory.post('/api/events/check-in/sync/', data=payload, format='json')
        force_authenticate(req, user=self.staff_scanner)
        resp = view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        results = resp.data['data']['results']
        self.assertEqual(results[0]['status'], 'success')

        # Duplicate scan arriving later with later timestamp
        payload_dup = {
            'scans': [
                {
                    'idempotency_key': 'key-scan-dup',
                    'qr_token': str(self.guest.qr_token),
                    'companions_count': 1,
                    'gate_name': 'South Gate',
                    'scanned_at': (self.now - timedelta(minutes=2)).isoformat(),
                }
            ]
        }
        req2 = self.factory.post('/api/events/check-in/sync/', data=payload_dup, format='json')
        force_authenticate(req2, user=self.staff_scanner)
        resp2 = view(req2)
        self.assertEqual(resp2.status_code, status.HTTP_200_OK)
        dup_results = resp2.data['data']['results']
        self.assertEqual(dup_results[0]['status'], 'duplicate')
        self.assertEqual(dup_results[0]['code'], 'already_checked_in')
        self.assertEqual(dup_results[0]['gate_name'], 'North Gate')

        # Earlier offline scan arrives (scan_time_1 < scan_time_2)
        payload_earlier = {
            'scans': [
                {
                    'idempotency_key': 'key-scan-earlier',
                    'qr_token': str(self.guest.qr_token),
                    'companions_count': 1,
                    'gate_name': 'VIP Gate',
                    'scanned_at': scan_time_1.isoformat(),
                }
            ]
        }
        req3 = self.factory.post('/api/events/check-in/sync/', data=payload_earlier, format='json')
        force_authenticate(req3, user=self.staff_scanner)
        resp3 = view(req3)
        self.assertEqual(resp3.status_code, status.HTTP_200_OK)
        earlier_results = resp3.data['data']['results']
        self.assertEqual(earlier_results[0]['status'], 'success')
        self.assertEqual(earlier_results[0]['code'], 'checkin_updated_earlier_scan')

    def test_checkin_undo_window_enforcement(self):
        """Staff can undo check-in within 60s; denied after 60s; supervisor can undo anytime."""
        from events.views import CheckInUndoView
        EventStaff.objects.create(
            event=self.event,
            staff=self.staff_scanner,
            role='gate_scanner',
            capabilities=[CAP_SCAN_TICKETS],
        )
        self.event.supervisors.add(self.staff_supervisor)

        # Check in guest
        self.guest.is_checked_in = True
        self.guest.save()
        log = CheckInLog.objects.create(
            guest=self.guest,
            staff=self.staff_scanner,
            companions_count=0,
            gate_name='Gate 1',
            scanned_at=timezone.now(),
        )

        view = CheckInUndoView.as_view()

        # Regular staff undo within window
        req = self.factory.post('/api/events/check-in/undo/', data={'guest_id': self.guest.id}, format='json')
        force_authenticate(req, user=self.staff_scanner)
        resp = view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.guest.refresh_from_db()
        self.assertFalse(self.guest.is_checked_in)

        # Check in again with old timestamp (>70s ago)
        self.guest.is_checked_in = True
        self.guest.save()
        old_log = CheckInLog.objects.create(
            guest=self.guest,
            staff=self.staff_scanner,
            companions_count=0,
            gate_name='Gate 1',
            scanned_at=timezone.now() - timedelta(seconds=120),
        )
        old_log.timestamp = timezone.now() - timedelta(seconds=120)
        old_log.save(update_fields=['timestamp'])

        # Regular staff attempted undo -> denied
        req_expired = self.factory.post('/api/events/check-in/undo/', data={'guest_id': self.guest.id}, format='json')
        force_authenticate(req_expired, user=self.staff_scanner)
        resp_expired = view(req_expired)
        self.assertEqual(resp_expired.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(resp_expired.data.get('code'), 'undo_window_expired')

        # Supervisor attempted undo -> allowed!
        req_sup = self.factory.post('/api/events/check-in/undo/', data={'guest_id': self.guest.id}, format='json')
        force_authenticate(req_sup, user=self.staff_supervisor)
        resp_sup = view(req_sup)
        self.assertEqual(resp_sup.status_code, status.HTTP_200_OK)
        self.guest.refresh_from_db()
        self.assertFalse(self.guest.is_checked_in)

