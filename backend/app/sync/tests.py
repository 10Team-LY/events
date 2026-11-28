from datetime import timedelta
from decimal import Decimal
from django.contrib.auth import get_user_model
from django_tenants.test.cases import TenantTestCase
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from accounts.models import User
from events.models import (
    Venue, Event, Table, EventGuest, Task, StaffShift, EventStatus, RSVPStatus
)
from guests.models import Guest, GuestGroup, GuestGroupMembership
from .models import SyncSequence, ChangeLog
from .service import (
    allocate_sequences,
    get_current_cursor,
    record_change,
    record_changes_bulk,
    is_cursor_expired,
    purge_expired_tombstones,
)
from .views import BootstrapSyncView, ChangesSyncView
from .envelope import build_mutation_envelope

UserModel = get_user_model()


class SyncCoreServiceTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        SyncSequence.objects.all().delete()
        ChangeLog.objects.all().delete()

    def test_allocate_sequences_strictly_monotonic(self):
        seqs_1 = allocate_sequences(3)
        self.assertEqual(seqs_1, [1, 2, 3])
        self.assertEqual(get_current_cursor(), 3)

        seqs_2 = allocate_sequences(2)
        self.assertEqual(seqs_2, [4, 5])
        self.assertEqual(get_current_cursor(), 5)

    def test_record_change_and_bulk(self):
        logs = record_change(entity='venues', object_id=10, op='upsert', version=2)
        self.assertEqual(len(logs), 1)
        self.assertEqual(logs[0].entity, 'venues')
        self.assertEqual(logs[0].object_id, 10)
        self.assertEqual(logs[0].seq, 1)
        self.assertEqual(logs[0].version, 2)

        bulk_records = [
            {'entity': 'events', 'object_id': 1, 'op': 'upsert', 'version': 1},
            {'entity': 'events', 'object_id': 2, 'op': 'delete', 'version': 1},
        ]
        bulk_logs = record_changes_bulk(bulk_records)
        self.assertEqual(len(bulk_logs), 2)
        self.assertEqual(bulk_logs[0].seq, 2)
        self.assertEqual(bulk_logs[1].seq, 3)
        self.assertEqual(get_current_cursor(), 3)

    def test_record_change_event_guest_cascades_event(self):
        organizer = UserModel.objects.create_user(
            username='org_seq',
            email='org_seq@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        event = Event.objects.create(
            organizer=organizer,
            title='Annual Summit',
            date=timezone.now() + timedelta(days=2),
            venue_name='Grand Hall',
        )
        logs = record_change(
            entity='event_guests',
            object_id=99,
            op='upsert',
            version=1,
            parent_event_id=event.id,
        )
        self.assertEqual(len(logs), 2)
        self.assertEqual(logs[0].entity, 'event_guests')
        self.assertEqual(logs[0].object_id, 99)
        self.assertEqual(logs[1].entity, 'events')
        self.assertEqual(logs[1].object_id, event.id)

    def test_purge_expired_tombstones_and_cursor_expiry(self):
        # Create changelogs
        record_changes_bulk([
            {'entity': 'venues', 'object_id': 1, 'op': 'delete', 'version': 1},
            {'entity': 'venues', 'object_id': 2, 'op': 'upsert', 'version': 1},
        ])
        self.assertEqual(ChangeLog.objects.count(), 2)

        # Backdate the first entry beyond 30 days
        old_time = timezone.now() - timedelta(days=40)
        ChangeLog.objects.filter(seq=1).update(created_at=old_time)

        deleted = purge_expired_tombstones(days=30)
        self.assertEqual(deleted, 1)
        self.assertEqual(ChangeLog.objects.count(), 1)
        self.assertEqual(ChangeLog.objects.first().seq, 2)

        # A cursor of 0 is before sequence 2 (which is now the earliest)
        self.assertTrue(is_cursor_expired(since_cursor=0) is False)  # 0 is initial bootstrap
        self.assertTrue(is_cursor_expired(since_cursor=1) is False)  # 1 is first.seq - 1 (fine)
        # If sequence 1 was purged, requesting since=-5 is <=0, but let's test with gap:
        # Create seq 10 and 11, delete up to seq 8
        ChangeLog.objects.all().delete()
        record_changes_bulk([
            {'entity': 'venues', 'object_id': 10, 'op': 'upsert', 'version': 1},
        ])
        entry = ChangeLog.objects.first()
        entry.seq = 10
        entry.save()
        # Since cursor 5 is strictly < 10 - 1 = 9 -> expired!
        self.assertTrue(is_cursor_expired(since_cursor=5))
        self.assertFalse(is_cursor_expired(since_cursor=9))


class SyncAPITestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        SyncSequence.objects.all().delete()
        ChangeLog.objects.all().delete()
        self.factory = APIRequestFactory()
        self.bootstrap_view = BootstrapSyncView.as_view()
        self.changes_view = ChangesSyncView.as_view()

        # Users
        self.organizer = UserModel.objects.create_user(
            username='sync_organizer',
            email='sync_org@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff_assigned = UserModel.objects.create_user(
            username='sync_staff',
            email='sync_staff@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )
        self.staff_unassigned = UserModel.objects.create_user(
            username='sync_staff_other',
            email='sync_staff_other@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

        # Baseline Venue
        self.venue = Venue.objects.create(
            name="Al-Faisaliah Ballroom",
            address="King Fahd Rd",
            city="Riyadh",
            latitude=Decimal("24.690000"),
            longitude=Decimal("46.685000"),
            capacity=400,
        )

        # Events
        self.event_assigned = Event.objects.create(
            organizer=self.organizer,
            title='Tech Leaders Forum',
            date=timezone.now() + timedelta(days=5),
            venue=self.venue,
            venue_name=self.venue.name,
            venue_address=self.venue.address,
            status=EventStatus.UPCOMING,
        )
        self.event_assigned.assigned_staff.add(self.staff_assigned)

        self.event_unassigned = Event.objects.create(
            organizer=self.organizer,
            title='Private Gala',
            date=timezone.now() + timedelta(days=10),
            venue=self.venue,
            venue_name=self.venue.name,
            venue_address=self.venue.address,
            status=EventStatus.UPCOMING,
        )

        # Tables
        self.table_assigned = Table.objects.create(
            event=self.event_assigned,
            table_number="VIP-1",
            capacity=10,
        )

        # Directory Guests
        self.dir_guest = Guest.objects.create(
            name="Ahmed Al-Khatib",
            phone="+966501234567",
            default_companions=1,
            created_by=self.organizer,
        )
        self.group = GuestGroup.objects.create(
            name="VIP Delegates",
            color="amber",
            created_by=self.organizer,
        )
        self.membership = GuestGroupMembership.objects.create(
            guest=self.dir_guest,
            group=self.group,
        )

        # Event Guests
        self.event_guest_assigned = EventGuest.objects.create(
            event=self.event_assigned,
            guest=self.dir_guest,
            snapshot_name=self.dir_guest.name,
            snapshot_phone=self.dir_guest.phone,
            allowed_companions=1,
            confirmed_companions=1,
            rsvp_status=RSVPStatus.CONFIRMED,
            table=self.table_assigned,
        )
        self.event_guest_unassigned = EventGuest.objects.create(
            event=self.event_unassigned,
            snapshot_name="Sultan Al-Otaibi",
            snapshot_phone="+966559876543",
            allowed_companions=0,
            rsvp_status=RSVPStatus.PENDING,
        )

    def test_bootstrap_requires_authentication(self):
        request = self.factory.get('/api/sync/bootstrap/')
        response = self.bootstrap_view(request)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_bootstrap_organizer_full_data(self):
        request = self.factory.get('/api/sync/bootstrap/')
        force_authenticate(request, user=self.organizer)
        response = self.bootstrap_view(request)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.data

        self.assertIn('cursor', data)
        self.assertIn('server_time', data)
        self.assertIn('tenant_slug', data)
        self.assertEqual(data['directory_mode'], 'full')
        self.assertEqual(data['directory_total'], 1)

        payload_data = data['data']
        self.assertEqual(len(payload_data['venues']), 1)
        self.assertEqual(len(payload_data['events']), 2)
        self.assertEqual(len(payload_data['tables']), 1)
        self.assertEqual(len(payload_data['guests']), 1)
        self.assertEqual(len(payload_data['guest_groups']), 1)
        self.assertEqual(len(payload_data['guest_group_memberships']), 1)
        self.assertEqual(len(payload_data['event_guests']), 2)

        # Verify phone is NOT masked for organizer
        event_guest_item = next(
            g for g in payload_data['event_guests'] if g['id'] == self.event_guest_assigned.id
        )
        self.assertEqual(event_guest_item['phone'], '+966501234567')

    def test_bootstrap_staff_role_scoping(self):
        request = self.factory.get('/api/sync/bootstrap/')
        force_authenticate(request, user=self.staff_assigned)
        response = self.bootstrap_view(request)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.data

        self.assertEqual(data['directory_mode'], 'disabled')
        self.assertEqual(data['directory_total'], 0)

        payload_data = data['data']
        # Staff only gets assigned event
        self.assertEqual(len(payload_data['events']), 1)
        self.assertEqual(payload_data['events'][0]['id'], self.event_assigned.id)

        # Directory guests & groups are strictly hidden from staff
        self.assertEqual(len(payload_data['guests']), 0)
        self.assertEqual(len(payload_data['guest_groups']), 0)
        self.assertEqual(len(payload_data['guest_group_memberships']), 0)

        # Event guest phone MUST be masked for staff
        self.assertEqual(len(payload_data['event_guests']), 1)
        staff_guest = payload_data['event_guests'][0]
        self.assertEqual(staff_guest['id'], self.event_guest_assigned.id)
        self.assertTrue(staff_guest['phone'].startswith('•'))
        self.assertTrue(staff_guest['phone'].endswith('567'))

    def test_changes_requires_since_parameter(self):
        request = self.factory.get('/api/sync/changes/')
        force_authenticate(request, user=self.organizer)
        response = self.changes_view(request)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_changes_delta_returns_upserts_and_deletes(self):
        # 1. Record changes for venue and event
        record_change(entity='venues', object_id=self.venue.id, op='upsert', version=1)
        record_change(entity='events', object_id=self.event_assigned.id, op='upsert', version=1)

        request = self.factory.get('/api/sync/changes/?since=0')
        force_authenticate(request, user=self.organizer)
        response = self.changes_view(request)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.data
        self.assertEqual(data['cursor'], 2)
        self.assertFalse(data['has_more'])
        self.assertIn('venues', data['changes'])
        self.assertEqual(len(data['changes']['venues']), 1)
        self.assertEqual(data['changes']['venues'][0]['id'], self.venue.id)
        self.assertIn('events', data['changes'])
        self.assertEqual(len(data['changes']['events']), 1)

        # 2. Record deletion
        record_change(entity='tables', object_id=self.table_assigned.id, op='delete', version=1)

        request_del = self.factory.get('/api/sync/changes/?since=2')
        force_authenticate(request_del, user=self.organizer)
        response_del = self.changes_view(request_del)

        self.assertEqual(response_del.status_code, status.HTTP_200_OK)
        data_del = response_del.data
        self.assertEqual(data_del['cursor'], 3)
        self.assertIn('tables', data_del['deleted'])
        self.assertEqual(data_del['deleted']['tables'], [self.table_assigned.id])

    def test_changes_cursor_expired_returns_410(self):
        # Create changelog with seq=50
        record_changes_bulk([
            {'entity': 'venues', 'object_id': self.venue.id, 'op': 'upsert', 'version': 1}
        ])
        entry = ChangeLog.objects.first()
        entry.seq = 50
        entry.save()

        # Since=10 is way behind seq 50 (intermediate tombstones purged)
        request = self.factory.get('/api/sync/changes/?since=10')
        force_authenticate(request, user=self.organizer)
        response = self.changes_view(request)

        self.assertEqual(response.status_code, status.HTTP_410_GONE)
        self.assertEqual(response.data.get('code'), 'cursor_expired')

    def test_changes_staff_role_scoping(self):
        # Record directory change and event change
        record_change(entity='guests', object_id=self.dir_guest.id, op='upsert', version=1)
        record_change(entity='events', object_id=self.event_unassigned.id, op='upsert', version=1)
        record_change(entity='event_guests', object_id=self.event_guest_assigned.id, op='upsert', version=1)

        request = self.factory.get('/api/sync/changes/?since=0')
        force_authenticate(request, user=self.staff_assigned)
        response = self.changes_view(request)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.data
        self.assertIn('tenant_slug', data)
        changes = data['changes']

        # Staff must NOT receive directory guests
        self.assertNotIn('guests', changes)
        # Staff must NOT receive unassigned events
        self.assertNotIn('events', changes)
        # Staff receives assigned event guest with masked phone
        self.assertIn('event_guests', changes)
        self.assertEqual(len(changes['event_guests']), 1)
        staff_guest = changes['event_guests'][0]
        self.assertTrue(staff_guest['phone'].startswith('•'))
        self.assertTrue(staff_guest['phone'].endswith('567'))

    def test_build_mutation_envelope(self):
        allocate_sequences(5)
        envelope = build_mutation_envelope(
            data={'id': 42, 'status': 'confirmed'},
            changes={'events': [{'id': 1, 'title': 'Updated'}]},
            deleted={'tables': [12]},
        )
        self.assertEqual(envelope['data'], {'id': 42, 'status': 'confirmed'})
        self.assertEqual(envelope['changes'], {'events': [{'id': 1, 'title': 'Updated'}]})
        self.assertEqual(envelope['deleted'], {'tables': [12]})
        self.assertEqual(envelope['cursor'], 5)

    def test_sync_venue_numeric_coords_and_event_declined_summary(self):
        # Add a declined guest alongside existing confirmed & pending guests
        EventGuest.objects.create(
            event=self.event_assigned,
            snapshot_name='Declined Guest',
            snapshot_phone='+966509998877',
            allowed_companions=0,
            confirmed_companions=0,
            rsvp_status=RSVPStatus.DECLINED,
        )

        req = self.factory.get('/api/sync/bootstrap/')
        force_authenticate(req, user=self.organizer)
        res = self.bootstrap_view(req)
        self.assertEqual(res.status_code, status.HTTP_200_OK)

        venue_payload = res.data['data']['venues'][0]
        self.assertIsInstance(venue_payload['latitude'], (float, int, Decimal))
        self.assertNotIsInstance(venue_payload['latitude'], str)
        self.assertIsInstance(venue_payload['longitude'], (float, int, Decimal))
        self.assertNotIsInstance(venue_payload['longitude'], str)

        event_payload = next(
            e for e in res.data['data']['events'] if e['id'] == self.event_assigned.id
        )
        summary = event_payload['guest_summary']
        self.assertIn('total_people', summary)
        self.assertIn('invited_count', summary)
        self.assertIn('confirmed_total', summary)
        self.assertEqual(summary['declined'], 1)
        self.assertEqual(summary['confirmed'], 1)
        self.assertEqual(summary['confirmed_total'], 2)

    def test_event_staff_mutations_return_full_envelopes_and_record_changelog(self):
        from events.models import EventStaff
        from events.views import EventViewSet

        update_staff_view = EventViewSet.as_view({'put': 'update_staff'})
        assign_staff_view = EventViewSet.as_view({'post': 'assign_staff'})
        publish_view = EventViewSet.as_view({'post': 'publish'})

        event = Event.objects.create(
            organizer=self.organizer,
            title='Draft Gala',
            date=timezone.now() + timedelta(days=6),
            venue=self.venue,
            venue_name=self.venue.name,
            venue_address=self.venue.address,
            status=EventStatus.DRAFT,
        )

        # 1. PUT .../staff/ adds staff_assigned & returns event_staff + events + staff in envelope
        put_req = self.factory.put(
            f'/api/events/events/{event.id}/staff/',
            data=[
                {
                    'staff_id': self.staff_assigned.id,
                    'role': 'gate_scanner',
                    'capabilities': ['scan_tickets'],
                    'gate_name': 'Gate North',
                }
            ],
            format='json',
        )
        force_authenticate(put_req, user=self.organizer)
        put_res = update_staff_view(put_req, pk=event.id)
        self.assertEqual(put_res.status_code, status.HTTP_200_OK)
        self.assertIn('event_staff', put_res.data['changes'])
        self.assertEqual(len(put_res.data['changes']['event_staff']), 1)
        first_es = put_res.data['changes']['event_staff'][0]
        self.assertIsNotNone(first_es['accepted_at'])
        self.assertIn('events', put_res.data['changes'])
        self.assertIn('staff', put_res.data['changes'])
        self.assertTrue(
            ChangeLog.objects.filter(entity='event_staff', object_id=first_es['id'], op='upsert').exists()
        )

        # 2. POST .../publish/ emits event_staff + events in envelope
        pub_req = self.factory.post(f'/api/events/events/{event.id}/publish/', format='json')
        force_authenticate(pub_req, user=self.organizer)
        pub_res = publish_view(pub_req, pk=event.id)
        self.assertEqual(pub_res.status_code, status.HTTP_200_OK)
        self.assertIn('events', pub_res.data['changes'])
        self.assertIn('event_staff', pub_res.data['changes'])

        # 3. POST .../assign-staff/ replaces with staff_unassigned and emits deleted.event_staff
        assign_req = self.factory.post(
            f'/api/events/events/{event.id}/assign-staff/',
            data={'staff_ids': [self.staff_unassigned.id]},
            format='json',
        )
        force_authenticate(assign_req, user=self.organizer)
        assign_res = assign_staff_view(assign_req, pk=event.id)
        self.assertEqual(assign_res.status_code, status.HTTP_200_OK)
        self.assertIn('event_staff', assign_res.data['changes'])
        self.assertEqual(
            assign_res.data['changes']['event_staff'][0]['staff'],
            self.staff_unassigned.id,
        )
        self.assertIn('event_staff', assign_res.data['deleted'])
        self.assertIn(first_es['id'], assign_res.data['deleted']['event_staff'])
        self.assertTrue(EventStaff.objects.filter(event=event, staff=self.staff_unassigned).exists())

        # 4. POST .../staff/renotify/ with readd=True re-accepts declined staff, emits event + event_staff envelope, and restores visibility in delta sync
        es_obj = EventStaff.objects.get(event=event, staff=self.staff_unassigned)
        es_obj.response_status = EventStaff.ResponseStatus.DECLINED
        es_obj.declined_at = timezone.now()
        es_obj.save(update_fields=['response_status', 'declined_at'])
        cursor_before_readd = get_current_cursor()

        renotify_view = EventViewSet.as_view({'post': 'renotify_staff'})
        renotify_req = self.factory.post(
            f'/api/events/events/{event.id}/staff/renotify/',
            data={'staff_ids': [self.staff_unassigned.id], 'readd': True},
            format='json',
        )
        force_authenticate(renotify_req, user=self.organizer)
        renotify_res = renotify_view(renotify_req, pk=event.id)
        self.assertEqual(renotify_res.status_code, status.HTTP_200_OK)
        self.assertEqual(renotify_res.data['renotified_count'], 1)
        self.assertIn('event_staff', renotify_res.data['changes'])
        self.assertIn('events', renotify_res.data['changes'])
        es_obj.refresh_from_db()
        self.assertEqual(es_obj.response_status, EventStaff.ResponseStatus.ACCEPTED)

        # Staff delta sync immediately receives the re-added event and assignment
        staff_delta_req = self.factory.get(f'/api/sync/changes/?since={cursor_before_readd}')
        force_authenticate(staff_delta_req, user=self.staff_unassigned)
        staff_delta_res = self.changes_view(staff_delta_req)
        self.assertEqual(staff_delta_res.status_code, status.HTTP_200_OK)
        self.assertIn('events', staff_delta_res.data['changes'])
        self.assertEqual(staff_delta_res.data['changes']['events'][0]['id'], event.id)

    def test_public_rsvp_confirm_cascades_event_in_changelog(self):
        from events.views import GuestConfirmView

        cursor_before = get_current_cursor()
        confirm_view = GuestConfirmView.as_view()
        req = self.factory.post(
            f'/api/events/rsvp/{self.event_guest_unassigned.qr_token}/confirm/'
        )
        res = confirm_view(req, qr_token=self.event_guest_unassigned.qr_token)
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.event_guest_unassigned.refresh_from_db()
        self.assertEqual(self.event_guest_unassigned.rsvp_status, RSVPStatus.CONFIRMED)

        # Delta sync should return both the updated event_guest and its parent event
        delta_req = self.factory.get(f'/api/sync/changes/?since={cursor_before}')
        force_authenticate(delta_req, user=self.organizer)
        delta_res = self.changes_view(delta_req)
        self.assertEqual(delta_res.status_code, status.HTTP_200_OK)
        self.assertIn('event_guests', delta_res.data['changes'])
        self.assertIn('events', delta_res.data['changes'])
        updated_event_ids = [e['id'] for e in delta_res.data['changes']['events']]
        self.assertIn(self.event_unassigned.id, updated_event_ids)


class MutationEnvelopeAndIdempotencyTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        SyncSequence.objects.all().delete()
        ChangeLog.objects.all().delete()
        from sync.models import IdempotencyRecord
        IdempotencyRecord.objects.all().delete()

        self.factory = APIRequestFactory()
        self.organizer = UserModel.objects.create_user(
            username='org_envelope',
            email='org_envelope@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )

        from events.views import VenueViewSet, EventViewSet
        from guests.views import GuestViewSet as DirectoryGuestViewSet, GuestGroupViewSet, BulkCreateGuestsView
        self.venue_list_view = VenueViewSet.as_view({'get': 'list', 'post': 'create'})
        self.venue_detail_view = VenueViewSet.as_view({'get': 'retrieve', 'patch': 'partial_update', 'delete': 'destroy'})
        self.dir_guest_list_view = DirectoryGuestViewSet.as_view({'get': 'list', 'post': 'create'})
        self.dir_guest_detail_view = DirectoryGuestViewSet.as_view({'get': 'retrieve', 'patch': 'partial_update', 'delete': 'destroy'})
        self.group_list_view = GuestGroupViewSet.as_view({'get': 'list', 'post': 'create'})
        self.group_add_members_view = GuestGroupViewSet.as_view({'post': 'add_members'})
        self.group_remove_members_view = GuestGroupViewSet.as_view({'post': 'remove_members'})
        self.group_set_members_view = GuestGroupViewSet.as_view({'post': 'set_members'})
        self.bulk_create_guests_view = BulkCreateGuestsView.as_view()

    def test_venue_mutation_envelope_create_and_update(self):
        # 1. Create venue
        data = {
            'name': 'Palace Hall',
            'address': 'King Hussein St',
            'city': 'Amman',
            'capacity': 500,
            'latitude': 31.953949,
            'longitude': 35.910635,
        }
        request = self.factory.post('/api/events/venues/', data=data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        res_data = response.data
        self.assertIn('data', res_data)
        self.assertIn('changes', res_data)
        self.assertIn('cursor', res_data)
        self.assertIn('venues', res_data['changes'])
        self.assertEqual(len(res_data['changes']['venues']), 1)
        created_venue_id = res_data['data']['id']
        self.assertEqual(res_data['changes']['venues'][0]['name'], 'Palace Hall')
        self.assertGreater(res_data['cursor'], 0)

        # 2. Update venue
        patch_data = {'name': 'Royal Palace Hall'}
        patch_request = self.factory.patch(f'/api/events/venues/{created_venue_id}/', data=patch_data, format='json')
        force_authenticate(patch_request, user=self.organizer)
        patch_response = self.venue_detail_view(patch_request, pk=created_venue_id)

        self.assertEqual(patch_response.status_code, status.HTTP_200_OK)
        patch_res_data = patch_response.data
        self.assertEqual(patch_res_data['changes']['venues'][0]['name'], 'Royal Palace Hall')
        self.assertGreater(patch_res_data['cursor'], res_data['cursor'])

    def test_idempotency_key_prevents_duplicate_writes(self):
        idem_key = 'test-idempotency-uuid-999'
        data = {
            'name': 'Unique Venue',
            'address': 'Sheikh Zayed Rd',
            'city': 'Dubai',
            'capacity': 200,
            'latitude': 25.204849,
            'longitude': 55.270783,
        }

        # First request
        req1 = self.factory.post(
            '/api/events/venues/',
            data=data,
            format='json',
            HTTP_IDEMPOTENCY_KEY=idem_key,
        )
        force_authenticate(req1, user=self.organizer)
        res1 = self.venue_list_view(req1)
        self.assertEqual(res1.status_code, status.HTTP_201_CREATED)
        first_id = res1.data['data']['id']
        self.assertEqual(Venue.objects.filter(name='Unique Venue').count(), 1)

        # Second request with identical Idempotency-Key
        req2 = self.factory.post(
            '/api/events/venues/',
            data=data,
            format='json',
            HTTP_IDEMPOTENCY_KEY=idem_key,
        )
        force_authenticate(req2, user=self.organizer)
        res2 = self.venue_list_view(req2)

        self.assertEqual(res2.status_code, status.HTTP_201_CREATED)
        self.assertEqual(res2.data['data']['id'], first_id)
        # Verify no duplicate was created
        self.assertEqual(Venue.objects.filter(name='Unique Venue').count(), 1)

    def test_venue_deletion_envelope_and_tombstone(self):
        venue = Venue.objects.create(name='To Delete', city='Cairo')
        del_req = self.factory.delete(f'/api/events/venues/{venue.id}/')
        force_authenticate(del_req, user=self.organizer)
        del_res = self.venue_detail_view(del_req, pk=venue.id)

        self.assertEqual(del_res.status_code, status.HTTP_200_OK)
        self.assertIn('deleted', del_res.data)
        self.assertIn('venues', del_res.data['deleted'])
        self.assertEqual(del_res.data['deleted']['venues'], [venue.id])

        # Verify ChangeLog tombstone
        tombstone = ChangeLog.objects.filter(entity='venues', object_id=venue.id, op='delete').first()
        self.assertIsNotNone(tombstone)

    def test_directory_guest_and_group_mutations(self):
        # 1. Create directory guest
        g_req = self.factory.post('/api/guests/guests/', data={'name': 'Layla', 'phone': '+962791112233'}, format='json')
        force_authenticate(g_req, user=self.organizer)
        g_res = self.dir_guest_list_view(g_req)
        self.assertEqual(g_res.status_code, status.HTTP_201_CREATED)
        guest_id = g_res.data['data']['id']

        # 2. Create group
        grp_req = self.factory.post('/api/guests/groups/', data={'name': 'VIPs', 'color': 'purple'}, format='json')
        force_authenticate(grp_req, user=self.organizer)
        grp_res = self.group_list_view(grp_req)
        self.assertEqual(grp_res.status_code, status.HTTP_201_CREATED)
        group_id = grp_res.data['data']['id']

        # 3. Add guest to group
        add_req = self.factory.post(f'/api/guests/groups/{group_id}/add-members/', data={'guest_ids': [guest_id]}, format='json')
        force_authenticate(add_req, user=self.organizer)
        add_res = self.group_add_members_view(add_req, pk=group_id)
        self.assertEqual(add_res.status_code, status.HTTP_200_OK)
        self.assertEqual(add_res.data['data']['added_count'], 1)
        self.assertIn('guest_group_memberships', add_res.data['changes'])
        self.assertEqual(len(add_res.data['changes']['guest_group_memberships']), 1)

        # 4. Remove guest from group
        rem_req = self.factory.post(f'/api/guests/groups/{group_id}/remove-members/', data={'guest_ids': [guest_id]}, format='json')
        force_authenticate(rem_req, user=self.organizer)
        rem_res = self.group_remove_members_view(rem_req, pk=group_id)
        self.assertEqual(rem_res.status_code, status.HTTP_200_OK)
        self.assertIn('guest_group_memberships', rem_res.data['deleted'])

        # 5. Set members atomically
        set_req = self.factory.post(f'/api/guests/groups/{group_id}/set-members/', data={'guest_ids': [guest_id]}, format='json')
        force_authenticate(set_req, user=self.organizer)
        set_res = self.group_set_members_view(set_req, pk=group_id)
        self.assertEqual(set_res.status_code, status.HTTP_200_OK)
        self.assertEqual(set_res.data['data']['total_members'], 1)
        self.assertIn('guest_groups', set_res.data['changes'])
        self.assertEqual(set_res.data['changes']['guest_groups'][0]['member_count'], 1)
        self.assertIn('guest_group_memberships', set_res.data['changes'])
        self.assertIn('guests', set_res.data['changes'])

        # 6. Update guest with group_ids directly
        patch_req = self.factory.patch(f'/api/guests/guests/{guest_id}/', data={'group_ids': [group_id]}, format='json')
        force_authenticate(patch_req, user=self.organizer)
        patch_res = self.dir_guest_detail_view(patch_req, pk=guest_id)
        self.assertEqual(patch_res.status_code, status.HTTP_200_OK)
        self.assertIn('guest_groups', patch_res.data['changes'])
        self.assertEqual(patch_res.data['changes']['guest_groups'][0]['member_count'], 1)
        self.assertIn('guest_group_memberships', patch_res.data['changes'])
        self.assertIn('guests', patch_res.data['changes'])

    def test_bulk_create_guests_envelope_and_event_cascade(self):
        event = Event.objects.create(
            organizer=self.organizer,
            title='Gala Dinner',
            date=timezone.now() + timedelta(days=5),
            venue_name='Grand Ballroom',
        )

        bulk_data = {
            'guests': [
                {'name': 'Kareem Ali', 'phone': '+962799990001', 'default_companions': 1},
                {'name': 'Sara Noor', 'phone': '+962799990002', 'default_companions': 0},
            ],
            'event_id': event.id,
            'on_duplicate': 'skip',
        }

        bulk_req = self.factory.post('/api/guests/bulk-create/', data=bulk_data, format='json')
        force_authenticate(bulk_req, user=self.organizer)
        bulk_res = self.bulk_create_guests_view(bulk_req)

        self.assertEqual(bulk_res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(bulk_res.data['data']['created_count'], 2)
        # Verify envelope contains directory guests, event_guests, and cascaded event
        changes = bulk_res.data['changes']
        self.assertIn('guests', changes)
        self.assertEqual(len(changes['guests']), 2)
        self.assertIn('event_guests', changes)
        self.assertEqual(len(changes['event_guests']), 2)
        self.assertIn('events', changes)
        self.assertEqual(len(changes['events']), 1)
        self.assertEqual(changes['events'][0]['id'], event.id)


