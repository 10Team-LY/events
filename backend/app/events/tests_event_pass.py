import json
import uuid
from datetime import timedelta
from django.contrib.auth import get_user_model
from django.db import connection
from django.test.utils import CaptureQueriesContext
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import (
    AccessMode,
    CheckInLog,
    CheckInSource,
    Event,
    EventHost,
    EventPass,
    EventStaff,
    EventStatus,
    Venue,
)
from events.pass_service import extract_pass_token, is_pass_qr_payload, record_pass_entry
from events.views import (
    CheckInSyncView,
    CheckInView,
    EventHostViewSet,
    EventPassViewSet,
    EventViewSet,
)
from sync.models import ChangeLog
from sync.views import BootstrapSyncView, ChangesSyncView

User = get_user_model()


class EventPassCoreTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.now = timezone.now()

        self.organizer = User.objects.create_user(
            username='pass_org',
            email='pass_org@example.com',
            phone_number='+218910101010',
            password='password123',
            role=User.Role.ORGANIZER,
            first_name='Organizer',
        )
        self.staff1 = User.objects.create_user(
            username='pass_staff1',
            email='pass_staff1@example.com',
            phone_number='+218910202020',
            role=User.Role.STAFF,
            default_role='gate_scanner',
            created_by=self.organizer,
            first_name='Assigned',
        )
        self.staff2 = User.objects.create_user(
            username='pass_staff2',
            email='pass_staff2@example.com',
            phone_number='+218910303030',
            role=User.Role.STAFF,
            default_role='gate_scanner',
            created_by=self.organizer,
            first_name='Unassigned',
        )
        self.venue = Venue.objects.create(
            name='Al-Mahari Hall',
            address='Shat Road',
            city='Tripoli',
            capacity=200,
            latitude=32.89,
            longitude=13.19,
        )
        self.venue_no_gps = Venue.objects.create(
            name='Secret Tent',
            address='Desert Edge',
            city='Sabha',
            capacity=100,
        )

    def _auth_request(self, method, path, data=None, user=None, headers=None):
        fn = getattr(self.factory, method)
        kwargs = {}
        if headers:
            kwargs.update(headers)
        if data is not None:
            req = fn(path, data=json.dumps(data), content_type='application/json', **kwargs)
        else:
            req = fn(path, **kwargs)
        force_authenticate(req, user=user or self.organizer)
        return req

    def test_existing_events_default_to_personal_invites(self):
        event = Event.objects.create(
            title='Legacy Wedding',
            date=self.now + timedelta(days=2),
            venue=self.venue,
            organizer=self.organizer,
        )
        self.assertEqual(event.access_mode, AccessMode.PERSONAL_INVITES)

    def test_qr_prefix_helpers(self):
        self.assertTrue(is_pass_qr_payload('GFP1:11111111-2222-3333-4444-555555555555'))
        self.assertFalse(is_pass_qr_payload('11111111-2222-3333-4444-555555555555'))
        self.assertEqual(
            str(extract_pass_token('  GFP1:11111111-2222-3333-4444-555555555555 ')),
            '11111111-2222-3333-4444-555555555555',
        )

    def test_publish_event_pass_creates_default_pass_and_warnings(self):
        event = Event.objects.create(
            title='Grand Gala',
            date=self.now + timedelta(hours=2),
            ends_at=self.now + timedelta(hours=6),
            expected_guests=250,
            venue=self.venue_no_gps,
            organizer=self.organizer,
            access_mode=AccessMode.EVENT_PASS,
            status=EventStatus.DRAFT,
        )
        view = EventViewSet.as_view({'post': 'publish'})
        req = self._auth_request('post', f'/api/events/events/{event.id}/publish/')
        res = view(req, pk=event.id)
        self.assertEqual(res.status_code, status.HTTP_200_OK)

        event.refresh_from_db()
        self.assertEqual(event.status, EventStatus.UPCOMING)
        self.assertEqual(event.passes.count(), 1)
        default_pass = event.passes.first()
        self.assertEqual(default_pass.quota, 250)
        self.assertEqual(default_pass.valid_from, event.date - timedelta(hours=3))
        self.assertEqual(default_pass.valid_until, event.ends_at + timedelta(hours=3))

        warning_codes = {w['code'] for w in res.data['warnings']}
        self.assertIn('no_staff', warning_codes)
        self.assertIn('venue_no_location', warning_codes)
        self.assertIn('over_capacity', warning_codes)
        self.assertIn('event_passes', res.data['changes'])

    def test_host_e164_normalization_and_staff_isolation(self):
        event = Event.objects.create(
            title='Pass Only Reception',
            date=self.now + timedelta(hours=1),
            venue=self.venue,
            organizer=self.organizer,
            access_mode=AccessMode.EVENT_PASS,
        )
        EventStaff.objects.create(event=event, staff=self.staff1, gate_name='Main Gate')

        create_host = EventHostViewSet.as_view({'post': 'create'})
        req = self._auth_request(
            'post',
            '/api/events/hosts/',
            data={'event': event.id, 'name': 'Bride Family', 'phone': '0912345678'},
        )
        res = create_host(req)
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        host = EventHost.objects.get(event=event)
        self.assertEqual(host.phone, '+218912345678')

        # Staff cannot access EventHost endpoint at all
        list_host = EventHostViewSet.as_view({'get': 'list'})
        staff_req = self._auth_request('get', '/api/events/hosts/', user=self.staff1)
        staff_res = list_host(staff_req)
        self.assertEqual(staff_res.status_code, status.HTTP_403_FORBIDDEN)

        # Create pass attached to host
        epass = EventPass.objects.create(
            event=event,
            host=host,
            label='Bride Side',
            quota=100,
        )

        # Sync bootstrap for staff1: sees pass WITHOUT host ID/details, and ZERO event_hosts
        boot = BootstrapSyncView.as_view()
        s_boot_req = self._auth_request('get', '/api/sync/bootstrap/', user=self.staff1)
        s_boot_res = boot(s_boot_req)
        self.assertEqual(s_boot_res.status_code, status.HTTP_200_OK)
        self.assertEqual(s_boot_res.data['data']['event_hosts'], [])
        staff_passes = s_boot_res.data['data']['event_passes']
        self.assertEqual(len(staff_passes), 1)
        self.assertIsNone(staff_passes[0]['host'])
        self.assertIsNone(staff_passes[0]['card_sent_at'])

        # Unassigned staff2 sees ZERO passes and ZERO hosts
        s2_boot_req = self._auth_request('get', '/api/sync/bootstrap/', user=self.staff2)
        s2_boot_res = boot(s2_boot_req)
        self.assertEqual(s2_boot_res.data['data']['event_hosts'], [])
        self.assertEqual(s2_boot_res.data['data']['event_passes'], [])

        # Organizer sees BOTH hosts and passes
        o_boot_req = self._auth_request('get', '/api/sync/bootstrap/', user=self.organizer)
        o_boot_res = boot(o_boot_req)
        self.assertEqual(len(o_boot_res.data['data']['event_hosts']), 1)
        self.assertEqual(len(o_boot_res.data['data']['event_passes']), 1)
        self.assertEqual(o_boot_res.data['data']['event_passes'][0]['host'], host.id)

        # Incremental changes sync: staff1 does NOT leak event_hosts ChangeLogs
        changes_view = ChangesSyncView.as_view()
        cursor_before = ChangeLog.objects.filter(entity='event_hosts').first().seq - 1
        inc_req = self._auth_request(
            'get', f'/api/sync/changes/?since={cursor_before}', user=self.staff1
        )
        inc_res = changes_view(inc_req)
        self.assertEqual(inc_res.status_code, status.HTTP_200_OK)
        self.assertEqual(inc_res.data['changes'].get('event_hosts', []), [])

    def test_online_pass_entry_quota_idempotency_and_rotation_revoke(self):
        event = Event.objects.create(
            title='VIP Launch',
            date=self.now - timedelta(minutes=30),
            ends_at=self.now + timedelta(hours=3),
            venue=self.venue,
            organizer=self.organizer,
            access_mode=AccessMode.EVENT_PASS,
            status=EventStatus.LIVE,
        )
        epass = EventPass.objects.create(event=event, label='Main Pass', quota=3)
        checkin_view = CheckInView.as_view()

        # Scan with GFP1: prefix + party_size=2 + Idempotency-Key
        idem = str(uuid.uuid4())
        idem2 = str(uuid.uuid4())
        req1 = self._auth_request(
            'post',
            '/api/events/check-in/',
            data={
                'qr_token': f'GFP1:{epass.token}',
                'party_size': 2,
                'source': CheckInSource.SCAN,
            },
            headers={'HTTP_IDEMPOTENCY_KEY': idem},
        )
        res1 = checkin_view(req1)
        self.assertEqual(res1.status_code, status.HTTP_200_OK)
        self.assertEqual(res1.data['entered_count'], 2)
        self.assertEqual(res1.data['flags'], [])

        # Repeat with SAME Idempotency-Key does not double-increment
        req_dup = self._auth_request(
            'post',
            '/api/events/check-in/',
            data={
                'qr_token': f'GFP1:{epass.token}',
                'party_size': 2,
            },
            headers={'HTTP_IDEMPOTENCY_KEY': idem},
        )
        res_dup = checkin_view(req_dup)
        self.assertEqual(res_dup.status_code, status.HTTP_200_OK)
        epass.refresh_from_db()
        self.assertEqual(epass.entered_count, 2)

        # Second distinct entry crosses soft quota (>= 3): still allowed, returns over_quota flag
        req2 = self._auth_request(
            'post',
            '/api/events/check-in/',
            data={
                'pass_token': str(epass.token),
                'party_size': 2,
                'source': CheckInSource.MANUAL,
            },
            headers={'HTTP_IDEMPOTENCY_KEY': idem2},
        )
        res2 = checkin_view(req2)
        self.assertEqual(res2.status_code, status.HTTP_200_OK)
        self.assertEqual(res2.data['entered_count'], 4)
        self.assertIn('over_quota', res2.data['flags'])

        # Rotate token
        old_token = str(epass.token)
        rotate_view = EventPassViewSet.as_view({'post': 'rotate'})
        r_req = self._auth_request('post', f'/api/events/passes/{epass.id}/rotate/')
        r_res = rotate_view(r_req, pk=epass.id)
        self.assertEqual(r_res.status_code, status.HTTP_200_OK)
        epass.refresh_from_db()
        self.assertEqual(str(epass.previous_token), old_token)
        self.assertNotEqual(str(epass.token), old_token)

        # Online scan with OLD rotated token is rejected (409 Conflict)
        req_old = self._auth_request(
            'post',
            '/api/events/check-in/',
            data={'qr_token': f'GFP1:{old_token}', 'party_size': 1},
            headers={'HTTP_IDEMPOTENCY_KEY': str(uuid.uuid4())},
        )
        res_old = checkin_view(req_old)
        self.assertEqual(res_old.status_code, status.HTTP_409_CONFLICT)
        self.assertIn('rotated', res_old.data['flags'])

        # Revoke pass -> online scan rejected with 403
        revoke_view = EventPassViewSet.as_view({'post': 'revoke'})
        rv_req = self._auth_request('post', f'/api/events/passes/{epass.id}/revoke/')
        rv_res = revoke_view(rv_req, pk=epass.id)
        self.assertEqual(rv_res.status_code, status.HTTP_200_OK)

        req_rev = self._auth_request(
            'post',
            '/api/events/check-in/',
            data={'qr_token': f'GFP1:{epass.token}', 'party_size': 1},
            headers={'HTTP_IDEMPOTENCY_KEY': str(uuid.uuid4())},
        )
        res_rev = checkin_view(req_rev)
        self.assertEqual(res_rev.status_code, status.HTTP_403_FORBIDDEN)
        self.assertIn('revoked', res_rev.data['flags'])

    def test_offline_sync_pass_entry_never_rejected_with_flags(self):
        event = Event.objects.create(
            title='Offline Venue',
            date=self.now + timedelta(days=5),
            ends_at=self.now + timedelta(days=5, hours=4),
            venue=self.venue,
            organizer=self.organizer,
            access_mode=AccessMode.EVENT_PASS,
        )
        epass = EventPass.objects.create(event=event, label='Door A', quota=2)
        epass.revoked_at = self.now
        epass.save(update_fields=['revoked_at'])

        offline_idem = str(uuid.uuid4())
        sync_view = CheckInSyncView.as_view()
        req = self._auth_request(
            'post',
            '/api/events/check-in/sync/',
            data={
                'scans': [
                    {
                        'type': 'pass_entry',
                        'pass_token': str(epass.token),
                        'party_size': 3,
                        'source': 'scan',
                        'scanned_at': self.now.isoformat(),
                        'idempotency_key': offline_idem,
                        'gate_name': 'Gate 1',
                    }
                ]
            },
        )
        res = sync_view(req)
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        result_item = res.data['results'][0]
        self.assertEqual(result_item['status'], 'accepted')
        self.assertIn('revoked', result_item['flags'])
        self.assertIn('outside_window', result_item['flags'])
        self.assertIn('over_quota', result_item['flags'])
        self.assertEqual(result_item['entered_count'], 3)
        self.assertIn('event_passes', res.data['changes'])
        self.assertIn('checkin_logs', res.data['changes'])
        self.assertEqual(CheckInLog.objects.filter(idempotency_key=offline_idem).count(), 1)

    def test_event_viewset_no_n_plus_one_with_passes(self):
        for i in range(6):
            ev = Event.objects.create(
                title=f'Event {i}',
                date=self.now + timedelta(days=i + 1),
                venue=self.venue,
                organizer=self.organizer,
                access_mode=AccessMode.EVENT_PASS,
            )
            EventPass.objects.create(event=ev, label='Pass A', quota=100, entered_count=10 + i)
            EventPass.objects.create(event=ev, label='Pass B', quota=100, entered_count=5 + i)

        list_view = EventViewSet.as_view({'get': 'list'})
        req = self._auth_request('get', '/api/events/events/')
        # Verify EventPass prefetch executes a single query regardless of event/pass count (zero N+1)
        with CaptureQueriesContext(connection) as ctx:
            res = list_view(req)
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        pass_queries = [q for q in ctx.captured_queries if 'events_eventpass' in q['sql']]
        self.assertEqual(len(pass_queries), 1)
