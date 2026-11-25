from decimal import Decimal
from django.test import TestCase
from django_tenants.test.cases import TenantTestCase
from django.contrib.auth import get_user_model
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIRequestFactory, force_authenticate

from events.models import Venue, Event, StaffShift, EventStatus
from events.views import VenueViewSet, EventViewSet
from accounts.models import User

UserModel = get_user_model()


class VenueAPITestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.venue_list_view = VenueViewSet.as_view({'get': 'list', 'post': 'create'})
        self.venue_detail_view = VenueViewSet.as_view({
            'get': 'retrieve',
            'put': 'update',
            'patch': 'partial_update',
            'delete': 'destroy',
        })
        self.event_list_view = EventViewSet.as_view({'get': 'list', 'post': 'create'})
        self.event_detail_view = EventViewSet.as_view({'get': 'retrieve', 'put': 'update'})

        # Users
        self.organizer = UserModel.objects.create_user(
            username='organizer1',
            email='organizer1@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff_assigned = UserModel.objects.create_user(
            username='staff_assigned',
            email='staff1@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )
        self.staff_unassigned = UserModel.objects.create_user(
            username='staff_unassigned',
            email='staff2@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

        # Baseline venue
        self.venue1 = Venue.objects.create(
            name="Grand Palace Ballroom",
            description="Luxury ballroom for grand events",
            address="123 Royal Avenue",
            city="Riyadh",
            latitude=Decimal("24.713600"),
            longitude=Decimal("46.675300"),
            maps_url="https://maps.google.com/?q=24.7136,46.6753",
            capacity=500,
            contact_phone="+966512345678",
            is_active=True,
        )

        self.venue2 = Venue.objects.create(
            name="Seaside Terrace Hall",
            description="Boutique seaside venue",
            address="456 Corniche Road",
            city="Jeddah",
            latitude=Decimal("21.543300"),
            longitude=Decimal("39.172800"),
            capacity=250,
            is_active=False,
        )

        # Event linked to venue1 and assigned to staff_assigned
        self.event_at_venue1 = Event.objects.create(
            organizer=self.organizer,
            title="Tech Summit 2026",
            date=timezone.now() + timezone.timedelta(days=7),
            venue=self.venue1,
            venue_name=self.venue1.name,
            venue_address=self.venue1.address,
        )
        self.event_at_venue1.assigned_staff.add(self.staff_assigned)

        # StaffShift at venue1 gate
        StaffShift.objects.create(
            event=self.event_at_venue1,
            staff=self.staff_assigned,
            gate_name="Gate 1 - VIP",
            start_time=timezone.now(),
            end_time=timezone.now() + timezone.timedelta(hours=4),
        )

    # -------------------------------------------------------------
    # 1. Organizer CRUD Operations
    # -------------------------------------------------------------
    def test_organizer_can_create_venue(self):
        data = {
            "name": "Oasis Banquet Hall",
            "description": "Garden banquet hall",
            "address": "789 Palm Oasis Rd",
            "city": "Dammam",
            "latitude": "26.420700",
            "longitude": "50.088800",
            "maps_url": "https://maps.google.com/?q=26.4207,50.0888",
            "capacity": 300,
            "contact_phone": "+966598765432",
            "is_active": True,
        }
        request = self.factory.post('/api/events/venues/', data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['name'], "Oasis Banquet Hall")
        self.assertEqual(response.data['city'], "Dammam")
        self.assertTrue(Venue.objects.filter(name="Oasis Banquet Hall", city="Dammam").exists())

    def test_create_venue_with_high_precision_gps_and_domestic_phone(self):
        # Mobile app sends raw float GPS with >6 decimal places and domestic phone starting with 0
        data = {
            "name": "test",
            "address": "test",
            "city": "test",
            "latitude": 37.4219983,
            "longitude": -122.084,
            "capacity": 120,
            "contact_phone": "0927633995",
            "location_source": "gps",
        }
        request = self.factory.post('/api/events/venues/', data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        venue = Venue.objects.get(name="test")
        self.assertEqual(venue.latitude, Decimal("37.421998"))
        self.assertEqual(venue.longitude, Decimal("-122.084000"))
        self.assertEqual(venue.contact_phone, "0927633995")

    def test_organizer_can_list_and_retrieve_venues(self):
        request = self.factory.get('/api/events/venues/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = response.data['results'] if 'results' in response.data else response.data
        self.assertGreaterEqual(len(results), 2)

        # Retrieve single venue
        detail_req = self.factory.get(f'/api/events/venues/{self.venue1.id}/')
        force_authenticate(detail_req, user=self.organizer)
        detail_resp = self.venue_detail_view(detail_req, pk=self.venue1.id)
        self.assertEqual(detail_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(detail_resp.data['name'], self.venue1.name)

    def test_organizer_can_update_venue(self):
        update_data = {"capacity": 600, "description": "Expanded ballroom"}
        request = self.factory.patch(f'/api/events/venues/{self.venue1.id}/', update_data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_detail_view(request, pk=self.venue1.id)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.venue1.refresh_from_db()
        self.assertEqual(self.venue1.capacity, 600)
        self.assertEqual(self.venue1.description, "Expanded ballroom")

    def test_organizer_can_delete_unlinked_venue(self):
        # venue2 is not associated with any event
        request = self.factory.delete(f'/api/events/venues/{self.venue2.id}/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_detail_view(request, pk=self.venue2.id)

        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])
        self.assertFalse(Venue.objects.filter(id=self.venue2.id).exists())

    # -------------------------------------------------------------
    # 2. Staff Scoping and Read-Only Restrictions
    # -------------------------------------------------------------
    def test_staff_cannot_create_venue(self):
        data = {"name": "Staff Hall", "address": "Gate Street"}
        request = self.factory.post('/api/events/venues/', data, format='json')
        force_authenticate(request, user=self.staff_assigned)
        response = self.venue_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_staff_cannot_update_or_delete_venue(self):
        # Update attempt
        patch_req = self.factory.patch(f'/api/events/venues/{self.venue1.id}/', {"capacity": 999}, format='json')
        force_authenticate(patch_req, user=self.staff_assigned)
        patch_resp = self.venue_detail_view(patch_req, pk=self.venue1.id)
        self.assertEqual(patch_resp.status_code, status.HTTP_403_FORBIDDEN)

        # Delete attempt
        del_req = self.factory.delete(f'/api/events/venues/{self.venue1.id}/')
        force_authenticate(del_req, user=self.staff_assigned)
        del_resp = self.venue_detail_view(del_req, pk=self.venue1.id)
        self.assertEqual(del_resp.status_code, status.HTTP_403_FORBIDDEN)

    def test_staff_can_only_view_venues_of_assigned_events(self):
        # staff_assigned is assigned to event_at_venue1 -> venue1 is visible
        req = self.factory.get('/api/events/venues/')
        force_authenticate(req, user=self.staff_assigned)
        resp = self.venue_list_view(req)

        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        results = resp.data['results'] if 'results' in resp.data else resp.data
        venue_ids = [v['id'] for v in results]
        self.assertIn(self.venue1.id, venue_ids)
        self.assertNotIn(self.venue2.id, venue_ids)

        # staff_unassigned is not assigned to any event -> empty venue list
        req_unassigned = self.factory.get('/api/events/venues/')
        force_authenticate(req_unassigned, user=self.staff_unassigned)
        resp_unassigned = self.venue_list_view(req_unassigned)

        self.assertEqual(resp_unassigned.status_code, status.HTTP_200_OK)
        results_unassigned = resp_unassigned.data['results'] if 'results' in resp_unassigned.data else resp_unassigned.data
        self.assertEqual(len(results_unassigned), 0)

    # -------------------------------------------------------------
    # 3. Constraints & Validation
    # -------------------------------------------------------------
    def test_unique_name_city_constraint(self):
        # Duplicate name + city fails
        duplicate_data = {
            "name": self.venue1.name,
            "city": self.venue1.city,
            "address": "Different Street",
        }
        request = self.factory.post('/api/events/venues/', duplicate_data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

        # Same name but different city succeeds
        diff_city_data = {
            "name": self.venue1.name,
            "city": "Dammam",
            "address": "New Location",
            "latitude": Decimal("26.420700"),
            "longitude": Decimal("50.088800"),
        }
        request2 = self.factory.post('/api/events/venues/', diff_city_data, format='json')
        force_authenticate(request2, user=self.organizer)
        response2 = self.venue_list_view(request2)

        self.assertEqual(response2.status_code, status.HTTP_201_CREATED)

    def test_latitude_longitude_and_phone_validation(self):
        # Invalid latitude (> 90)
        req_lat = self.factory.post('/api/events/venues/', {
            "name": "Invalid Lat Hall",
            "address": "Street",
            "latitude": "95.0",
        }, format='json')
        force_authenticate(req_lat, user=self.organizer)
        resp_lat = self.venue_list_view(req_lat)
        self.assertEqual(resp_lat.status_code, status.HTTP_400_BAD_REQUEST)

        # Invalid longitude (< -180)
        req_lng = self.factory.post('/api/events/venues/', {
            "name": "Invalid Lng Hall",
            "address": "Street",
            "longitude": "-185.0",
        }, format='json')
        force_authenticate(req_lng, user=self.organizer)
        resp_lng = self.venue_list_view(req_lng)
        self.assertEqual(resp_lng.status_code, status.HTTP_400_BAD_REQUEST)

        # Invalid phone
        req_phone = self.factory.post('/api/events/venues/', {
            "name": "Invalid Phone Hall",
            "address": "Street",
            "contact_phone": "abc-not-a-phone",
        }, format='json')
        force_authenticate(req_phone, user=self.organizer)
        resp_phone = self.venue_list_view(req_phone)
        self.assertEqual(resp_phone.status_code, status.HTTP_400_BAD_REQUEST)

    # -------------------------------------------------------------
    # 4. Event Linking & Nested Output
    # -------------------------------------------------------------
    def test_create_event_with_venue_auto_copies_venue_name(self):
        event_data = {
            "title": "Gala Dinner with Venue",
            "date": (timezone.now() + timezone.timedelta(days=10)).isoformat(),
            "venue": self.venue1.id,
        }
        request = self.factory.post('/api/events/events/', event_data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['venue_name'], self.venue1.name)
        self.assertIsNotNone(response.data['venue'])
        self.assertEqual(response.data['venue']['id'], self.venue1.id)
        self.assertEqual(response.data['venue']['name'], self.venue1.name)
        self.assertEqual(response.data['venue']['city'], self.venue1.city)
        self.assertIn('gates', response.data['venue'])

    def test_create_event_without_venue_fallback(self):
        event_data = {
            "title": "Outdoor Garden Party",
            "date": (timezone.now() + timezone.timedelta(days=14)).isoformat(),
            "venue_name": "Private Garden",
            "venue_address": "Private Property 12",
        }
        request = self.factory.post('/api/events/events/', event_data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertIsNone(response.data['venue'])
        self.assertEqual(response.data['venue_name'], "Private Garden")
        self.assertEqual(response.data['venue_address'], "Private Property 12")

    # -------------------------------------------------------------
    # 5. Delete Protection
    # -------------------------------------------------------------
    def test_cannot_delete_venue_used_by_event(self):
        # venue1 is linked to self.event_at_venue1
        request = self.factory.delete(f'/api/events/venues/{self.venue1.id}/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_detail_view(request, pk=self.venue1.id)

        self.assertEqual(response.status_code, status.HTTP_409_CONFLICT)
        self.assertIn("Cannot delete venue because it is associated with one or more events", response.data['detail'])
        self.assertTrue(Venue.objects.filter(id=self.venue1.id).exists())

    # -------------------------------------------------------------
    # 6. Filtering and Searching
    # -------------------------------------------------------------
    def test_filters_and_search(self):
        # Filter is_active=true
        req_active = self.factory.get('/api/events/venues/?is_active=true')
        force_authenticate(req_active, user=self.organizer)
        resp_active = self.venue_list_view(req_active)
        results = resp_active.data['results'] if 'results' in resp_active.data else resp_active.data
        self.assertTrue(all(v['is_active'] is True for v in results))

        # Filter by city
        req_city = self.factory.get('/api/events/venues/?city=Jeddah')
        force_authenticate(req_city, user=self.organizer)
        resp_city = self.venue_list_view(req_city)
        results = resp_city.data['results'] if 'results' in resp_city.data else resp_city.data
        self.assertTrue(all(v['city'] == 'Jeddah' for v in results))

        # Search by name/address
        req_search = self.factory.get('/api/events/venues/?search=Palace')
        force_authenticate(req_search, user=self.organizer)
        resp_search = self.venue_list_view(req_search)
        results = resp_search.data['results'] if 'results' in resp_search.data else resp_search.data
        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]['name'], self.venue1.name)

    def test_venue_coordinates_serialized_as_numbers(self):
        req = self.factory.get(f'/api/events/venues/{self.venue1.id}/')
        force_authenticate(req, user=self.organizer)
        resp = self.venue_detail_view(req, pk=self.venue1.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        # Verify coordinates are numeric (not string)
        self.assertIsInstance(resp.data['latitude'], (float, Decimal))
        self.assertIsInstance(resp.data['longitude'], (float, Decimal))
        self.assertAlmostEqual(float(resp.data['latitude']), 24.7136, places=4)
        self.assertAlmostEqual(float(resp.data['longitude']), 46.6753, places=4)

    def test_venue_map_layer_endpoint_returns_geojson(self):
        map_view = VenueViewSet.as_view({'get': 'map_layer'})
        req = self.factory.get('/api/events/venues/map/')
        force_authenticate(req, user=self.organizer)
        resp = map_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data.get('type'), 'FeatureCollection')
        features = resp.data.get('features', [])
        self.assertTrue(len(features) >= 1)
        # Ensure coordinates are [lng, lat]
        feat = next(f for f in features if f['id'] == self.venue1.id)
        coords = feat['geometry']['coordinates']
        self.assertEqual(len(coords), 2)
        self.assertAlmostEqual(coords[0], 46.6753, places=4) # lng
        self.assertAlmostEqual(coords[1], 24.7136, places=4) # lat
        self.assertEqual(feat['properties']['name'], self.venue1.name)




class VenueLocationAndOnboardingTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.organizer = UserModel.objects.create_user(
            username='organizer_loc',
            email='organizer_loc@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff = UserModel.objects.create_user(
            username='staff_loc',
            email='staff_loc@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

        self.venue_list_view = VenueViewSet.as_view({'post': 'create'})
        self.resolve_map_link_view = VenueViewSet.as_view({'post': 'resolve_map_link'})
        self.assign_staff_view = EventViewSet.as_view({'post': 'assign_staff'})

    def test_venue_coordinates_required_on_create(self):
        data = {
            "name": "No Coordinates Venue",
            "address": "123 Street",
            "city": "Amman",
        }
        request = self.factory.post('/api/events/venues/', data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn("Pick the venue location on the map.", str(response.data))

    def test_venue_rejects_zero_zero_coordinates(self):
        data = {
            "name": "Zero Zero Venue",
            "address": "123 Street",
            "city": "Amman",
            "latitude": "0.0",
            "longitude": "0.0",
        }
        request = self.factory.post('/api/events/venues/', data, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn("Invalid coordinates (0, 0)", str(response.data))

    def test_venue_computed_directions_urls(self):
        venue = Venue.objects.create(
            name="Computed URLs Venue",
            address="Al-Madina St",
            city="Amman",
            latitude=Decimal("31.953900"),
            longitude=Decimal("35.910600"),
            place_id="ChIJ12345Place",
        )
        self.assertIn("https://www.google.com/maps/dir/?api=1&destination=31.9539,35.9106", venue.directions_url_google)
        self.assertIn("destination_place_id=ChIJ12345Place", venue.directions_url_google)
        self.assertEqual(venue.directions_url_apple, "https://maps.apple.com/?daddr=31.9539,35.9106")
        self.assertEqual(venue.directions_url_waze, "https://waze.com/ul?ll=31.9539,35.9106&navigate=yes")
        self.assertEqual(venue.view_url_google, "https://www.google.com/maps/search/?api=1&query=31.9539,35.9106")

    def test_resolve_map_link_with_at_coordinates(self):
        url = "https://www.google.com/maps/@24.713600,46.675300,15z"
        request = self.factory.post('/api/events/venues/resolve-map-link/', {"url": url}, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.resolve_map_link_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertAlmostEqual(response.data['latitude'], 24.713600, places=4)
        self.assertAlmostEqual(response.data['longitude'], 46.675300, places=4)

    def test_resolve_map_link_with_query_coordinates(self):
        url = "https://maps.google.com/?q=32.0123,35.8456"
        request = self.factory.post('/api/events/venues/resolve-map-link/', {"url": url}, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.resolve_map_link_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertAlmostEqual(response.data['latitude'], 32.0123, places=4)
        self.assertAlmostEqual(response.data['longitude'], 35.8456, places=4)

    def test_resolve_map_link_rejects_non_allowlisted_host(self):
        url = "https://evil-site.com/maps/@24.7136,46.6753"
        request = self.factory.post('/api/events/venues/resolve-map-link/', {"url": url}, format='json')
        force_authenticate(request, user=self.organizer)
        response = self.resolve_map_link_view(request)
        self.assertEqual(response.status_code, status.HTTP_422_UNPROCESSABLE_ENTITY)
        self.assertIn("approved Google Maps domain", str(response.data['detail']))

    def test_resolve_map_link_forbidden_for_staff(self):
        url = "https://www.google.com/maps/@24.713600,46.675300,15z"
        request = self.factory.post('/api/events/venues/resolve-map-link/', {"url": url}, format='json')
        force_authenticate(request, user=self.staff)
        response = self.resolve_map_link_view(request)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_assign_staff_to_event(self):
        event = Event.objects.create(
            organizer=self.organizer,
            title="Gala Dinner",
            date=timezone.now() + timezone.timedelta(days=10),
            venue_name="Grand Hall",
        )
        request = self.factory.post(
            f'/api/events/events/{event.id}/assign-staff/',
            {"staff_id": self.staff.id},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.assign_staff_view(request, pk=event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(event.assigned_staff.filter(id=self.staff.id).exists())

    def test_onboarding_status_endpoint(self):
        from accounts.views import OnboardingStatusView
        status_view = OnboardingStatusView.as_view()

        # Organizer initially has 0 venues (in isolated test DB)
        Venue.objects.all().delete()
        request = self.factory.get('/api/accounts/onboarding-status/')
        force_authenticate(request, user=self.organizer)
        response = status_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['needs_onboarding'])
        self.assertEqual(response.data['next_step'], 'venue')

        # Add a venue with coordinates
        Venue.objects.create(
            name="New Setup Venue",
            address="King Abdullah St",
            city="Amman",
            latitude=Decimal("31.953900"),
            longitude=Decimal("35.910600"),
        )
        response2 = status_view(request)
        self.assertEqual(response2.status_code, status.HTTP_200_OK)
        self.assertFalse(response2.data['needs_onboarding'])
        self.assertEqual(response2.data['next_step'], 'event')

        # Staff always gets needs_onboarding: False
        staff_req = self.factory.get('/api/accounts/onboarding-status/')
        force_authenticate(staff_req, user=self.staff)
        staff_resp = status_view(staff_req)
        self.assertFalse(staff_resp.data['needs_onboarding'])

    def test_bulk_create_guests_endpoint(self):
        from guests.views import BulkCreateGuestsView
        bulk_view = BulkCreateGuestsView.as_view()

        event = Event.objects.create(
            organizer=self.organizer,
            title="Wedding Celebration",
            date=timezone.now() + timezone.timedelta(days=5),
            venue_name="Royal Hall",
        )

        payload = {
            "event_id": event.id,
            "guests": [
                {"name": "Zaid Omar", "phone": "+962791111111", "allowed_companions": 2},
                {"name": "Laila Ahmad", "phone": "+962792222222", "allowed_companions": 0},
                {"name": "Duplicate Phone", "phone": "+962791111111", "allowed_companions": 1},
            ],
        }

        request = self.factory.post('/api/guests/bulk-create/', payload, format='json')
        force_authenticate(request, user=self.organizer)
        response = bulk_view(request)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['created_count'], 2)
        self.assertEqual(response.data['duplicates_count'], 1)
        self.assertEqual(event.guests.count(), 2)


from unittest.mock import patch, MagicMock
from events.geo import GeoSearchProvider
from events.text_utils import normalize_arabic_text
from events.views import GeoSearchView


class VenueMapOverlayAndGeoSearchTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.map_view = VenueViewSet.as_view({'get': 'map_layer'})
        self.venue_list_view = VenueViewSet.as_view({'get': 'list'})
        self.geo_search_view = GeoSearchView.as_view()

        self.organizer = UserModel.objects.create_user(
            username='org_map_test',
            email='org_map@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff = UserModel.objects.create_user(
            username='staff_map_test',
            email='staff_map@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

        # Venues
        self.venue_assigned = Venue.objects.create(
            name="قَاعَةُ الأُمَرَاءِ الكُبْرَى",
            city="الرِّيَاض",
            address="طريق الملك فهد",
            latitude=Decimal("24.713600"),
            longitude=Decimal("46.675300"),
            capacity=600,
            is_active=True,
        )
        self.venue_unassigned = Venue.objects.create(
            name="Seaside Terrace Hall",
            city="Jeddah",
            address="Corniche Road",
            latitude=Decimal("21.543300"),
            longitude=Decimal("39.172800"),
            capacity=300,
            is_active=True,
        )
        self.venue_inactive = Venue.objects.create(
            name="Closed Ballroom",
            city="Riyadh",
            address="Old Street",
            latitude=Decimal("24.700000"),
            longitude=Decimal("46.600000"),
            capacity=100,
            is_active=False,
        )

        # Event assigning staff to venue_assigned
        self.event = Event.objects.create(
            organizer=self.organizer,
            title="Royal Wedding",
            date=timezone.now() + timezone.timedelta(days=3),
            venue=self.venue_assigned,
        )
        self.event.assigned_staff.add(self.staff)

    def test_arabic_normalization_helper(self):
        self.assertEqual(normalize_arabic_text("الرِّيَاض"), "الرياض")
        self.assertEqual(normalize_arabic_text("مـكـة"), "مكه")
        self.assertEqual(normalize_arabic_text("أحمد وإبراهيم"), "احمد وابراهيم")
        self.assertEqual(normalize_arabic_text("موسى"), "موسي")
        self.assertEqual(normalize_arabic_text("قاعة"), "قاعه")
        self.assertEqual(normalize_arabic_text("  قاعة   أفراح  Grand "), "قاعه افراح grand")

    def test_venue_search_uses_arabic_normalization(self):
        # Search using un-vocalized and simplified Arabic
        request = self.factory.get('/api/events/venues/?search=قاعه الامراء')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = response.data['results'] if 'results' in response.data else response.data
        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]['id'], self.venue_assigned.id)

    def test_map_geojson_organizer_sees_all_active_venues(self):
        request = self.factory.get('/api/events/venues/map/')
        force_authenticate(request, user=self.organizer)
        response = self.map_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['type'], 'FeatureCollection')
        features = response.data['features']
        # Inactive venue excluded, active venues included
        ids = [f['id'] for f in features]
        self.assertIn(self.venue_assigned.id, ids)
        self.assertIn(self.venue_unassigned.id, ids)
        self.assertNotIn(self.venue_inactive.id, ids)

        # Coordinate format Point: [lng, lat]
        assigned_feature = next(f for f in features if f['id'] == self.venue_assigned.id)
        self.assertEqual(assigned_feature['geometry']['type'], 'Point')
        self.assertEqual(assigned_feature['geometry']['coordinates'], [46.6753, 24.7136])
        self.assertEqual(assigned_feature['properties']['name'], "قَاعَةُ الأُمَرَاءِ الكُبْرَى")

    def test_map_geojson_staff_scoped_to_assigned_events(self):
        request = self.factory.get('/api/events/venues/map/')
        force_authenticate(request, user=self.staff)
        response = self.map_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        features = response.data['features']
        ids = [f['id'] for f in features]
        self.assertIn(self.venue_assigned.id, ids)
        self.assertNotIn(self.venue_unassigned.id, ids)

    def test_map_geojson_bbox_filter(self):
        # Bounding box around Riyadh (covers venue_assigned, excludes venue_unassigned in Jeddah)
        bbox = "46.0,24.0,47.0,25.0"
        request = self.factory.get(f'/api/events/venues/map/?bbox={bbox}')
        force_authenticate(request, user=self.organizer)
        response = self.map_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        features = response.data['features']
        ids = [f['id'] for f in features]
        self.assertIn(self.venue_assigned.id, ids)
        self.assertNotIn(self.venue_unassigned.id, ids)

    def test_geo_search_requires_auth_and_forbidden_for_staff(self):
        request = self.factory.get('/api/geo/search/?q=riyadh')
        response = self.geo_search_view(request)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

        force_authenticate(request, user=self.staff)
        staff_response = self.geo_search_view(request)
        self.assertEqual(staff_response.status_code, status.HTTP_403_FORBIDDEN)

    def test_geo_search_short_query_returns_empty(self):
        request = self.factory.get('/api/geo/search/?q=ab')
        force_authenticate(request, user=self.organizer)
        response = self.geo_search_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['results'], [])
        self.assertFalse(response.data['degraded'])

    @patch.object(GeoSearchProvider, '_fetch_upstream')
    def test_geo_search_success_and_caching(self, mock_fetch):
        mock_fetch.return_value = {
            "type": "FeatureCollection",
            "features": [
                {
                    "type": "Feature",
                    "geometry": {"type": "Point", "coordinates": [46.7136, 24.7136]},
                    "properties": {
                        "name": "King Fahd Road",
                        "city": "Riyadh",
                        "country": "Saudi Arabia",
                        "type": "highway",
                    },
                }
            ],
        }

        request = self.factory.get('/api/geo/search/?q=King%20Fahd&lat=24.71&lng=46.71')
        force_authenticate(request, user=self.organizer)
        response = self.geo_search_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = response.data['results']
        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]['name'], "King Fahd Road")
        self.assertEqual(results[0]['lat'], 24.7136)
        self.assertEqual(results[0]['lng'], 46.7136)
        self.assertFalse(response.data['degraded'])

        # Second request must hit cache and NOT invoke upstream
        mock_fetch.reset_mock()
        response2 = self.geo_search_view(request)
        self.assertEqual(response2.status_code, status.HTTP_200_OK)
        mock_fetch.assert_not_called()

    @patch.object(GeoSearchProvider, '_fetch_upstream')
    def test_geo_search_upstream_failure_degrades_gracefully(self, mock_fetch):
        mock_fetch.side_effect = TimeoutError("Connection timed out")

        request = self.factory.get('/api/geo/search/?q=TimeoutPlace')
        force_authenticate(request, user=self.organizer)
        response = self.geo_search_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['results'], [])
        self.assertTrue(response.data['degraded'])


class DashboardAndVenueHubTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.User = get_user_model()
        self.organizer = self.User.objects.create_user(
            username='org_dash',
            email='org_dash@test.com',
            password='password123',
            role='organizer',
        )
        self.staff = self.User.objects.create_user(
            username='staff_dash',
            email='staff_dash@test.com',
            password='password123',
            role='staff',
            created_by=self.organizer,
        )

        # Create Venue
        self.venue = Venue.objects.create(
            name="Hub Royal Palace",
            address="King Fahd Rd",
            city="Riyadh",
            latitude=Decimal("24.713600"),
            longitude=Decimal("46.675300"),
            capacity=600,
        )

        # Create Venue without location
        self.venue_no_loc = Venue.objects.create(
            name="Pending Hall",
            address="Al Olaya",
            city="Riyadh",
            latitude=None,
            longitude=None,
            capacity=200,
        )

        # Create Upcoming Event in 2 days
        self.event = Event.objects.create(
            organizer=self.organizer,
            title="Annual Tech Gala",
            date=timezone.now() + timezone.timedelta(days=2),
            venue=self.venue,
            status="upcoming",
        )
        self.event.assigned_staff.add(self.staff)

        from .dashboard_view import DashboardView
        self.dashboard_view = DashboardView.as_view()
        self.venue_detail_view = VenueViewSet.as_view({'delete': 'destroy', 'patch': 'partial_update', 'get': 'retrieve'})
        self.venue_list_view = VenueViewSet.as_view({'get': 'list'})

    def test_dashboard_hub_summary_for_organizer(self):
        request = self.factory.get('/api/events/dashboard/')
        force_authenticate(request, user=self.organizer)
        response = self.dashboard_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.data
        self.assertIn('hub_summary', data)
        hub = data['hub_summary']

        # Events summary
        self.assertIn('events', hub)
        self.assertEqual(hub['events']['upcoming_count'], 1)
        self.assertEqual(hub['events']['total_count'], 1)
        self.assertIsNotNone(hub['events']['next_event'])
        self.assertEqual(hub['events']['next_event']['title'], "Annual Tech Gala")
        self.assertEqual(hub['events']['next_event']['days_remaining'], 2)
        self.assertFalse(hub['events']['next_event']['is_live'])

        # Venues summary (organizer only)
        self.assertIn('venues', hub)
        self.assertEqual(hub['venues']['total_active'], 2)
        self.assertEqual(hub['venues']['without_location'], 1)

    def test_dashboard_hub_summary_for_staff_omits_venues(self):
        request = self.factory.get('/api/events/dashboard/')
        force_authenticate(request, user=self.staff)
        response = self.dashboard_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.data
        hub = data['hub_summary']
        self.assertIn('events', hub)
        self.assertNotIn('venues', hub)  # Staff never receives venues hub summary

    def test_venue_list_includes_events_count_and_has_location(self):
        request = self.factory.get('/api/events/venues/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        results = response.data.get('results', response.data)
        hub_venue = next(v for v in results if v['id'] == self.venue.id)
        self.assertEqual(hub_venue['events_count'], 1)
        self.assertTrue(hub_venue['has_location'])

        no_loc_venue = next(v for v in results if v['id'] == self.venue_no_loc.id)
        self.assertEqual(no_loc_venue['events_count'], 0)
        self.assertFalse(no_loc_venue['has_location'])

    def test_venue_deletion_blocked_with_409_when_events_exist(self):
        request = self.factory.delete(f'/api/events/venues/{self.venue.id}/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_detail_view(request, pk=self.venue.id)
        self.assertEqual(response.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(response.data['code'], 'venue_in_use')
        self.assertEqual(response.data['events_count'], 1)

    def test_venue_archive_and_restore_via_patch(self):
        # Archive
        request = self.factory.patch(
            f'/api/events/venues/{self.venue.id}/',
            {"is_active": False},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.venue_detail_view(request, pk=self.venue.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.venue.refresh_from_db()
        self.assertFalse(self.venue.is_active)

        # Restore
        request2 = self.factory.patch(
            f'/api/events/venues/{self.venue.id}/',
            {"is_active": True},
            format='json',
        )
        force_authenticate(request2, user=self.organizer)
        response2 = self.venue_detail_view(request2, pk=self.venue.id)
        self.assertEqual(response2.status_code, status.HTTP_200_OK)
        self.venue.refresh_from_db()
        self.assertTrue(self.venue.is_active)


class VenueEventStateAPITestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.venue_list_view = VenueViewSet.as_view({'get': 'list'})
        self.venue_map_view = VenueViewSet.as_view({'get': 'map_layer'})
        self.event_list_view = EventViewSet.as_view({'get': 'list'})

        self.organizer = UserModel.objects.create_user(
            username='org_events',
            email='org_events@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.other_organizer = UserModel.objects.create_user(
            username='other_org',
            email='other_org@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff = UserModel.objects.create_user(
            username='staff_scoped',
            email='staff_scoped@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

        now = timezone.now()

        # Venue A: 1 Live event + 1 Upcoming event -> state should be 'live'
        self.venue_a = Venue.objects.create(
            name="Venue Alpha",
            address="Street 1",
            city="Riyadh",
            latitude=Decimal("24.713600"),
            longitude=Decimal("46.675300"),
        )
        self.event_live = Event.objects.create(
            organizer=self.organizer,
            venue=self.venue_a,
            title="Live Gala",
            date=now,
            status=EventStatus.LIVE,
            is_active=True,
        )
        self.event_upcoming_a = Event.objects.create(
            organizer=self.organizer,
            venue=self.venue_a,
            title="Upcoming Future Event",
            date=now + timezone.timedelta(days=5),
            status=EventStatus.UPCOMING,
            is_active=True,
        )

        # Venue B: 2 Upcoming events -> state should be 'upcoming'
        self.venue_b = Venue.objects.create(
            name="Venue Beta",
            address="Street 2",
            city="Jeddah",
            latitude=Decimal("21.543333"),
            longitude=Decimal("39.172778"),
        )
        self.event_upcoming_b1 = Event.objects.create(
            organizer=self.organizer,
            venue=self.venue_b,
            title="Beta Conference Day 1",
            date=now + timezone.timedelta(days=2),
            status=EventStatus.UPCOMING,
            is_active=True,
        )
        self.event_upcoming_b2 = Event.objects.create(
            organizer=self.organizer,
            venue=self.venue_b,
            title="Beta Conference Day 2",
            date=now + timezone.timedelta(days=3),
            status=EventStatus.UPCOMING,
            is_active=True,
        )

        # Assign staff to event_upcoming_b1 only
        self.event_upcoming_b1.assigned_staff.add(self.staff)

        # Venue C: 0 events -> state should be 'none'
        self.venue_c = Venue.objects.create(
            name="Venue Gamma Empty",
            address="Street 3",
            city="Dammam",
            latitude=Decimal("26.420700"),
            longitude=Decimal("50.088800"),
        )

    def test_venue_list_returns_events_summary_and_event_state(self):
        request = self.factory.get('/api/events/venues/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        results = response.data.get('results', response.data)
        venue_a_data = next(v for v in results if v['id'] == self.venue_a.id)
        self.assertEqual(venue_a_data['event_state'], 'live')
        self.assertEqual(venue_a_data['events_summary']['live_count'], 1)
        self.assertEqual(venue_a_data['events_summary']['upcoming_count'], 1)
        self.assertEqual(venue_a_data['events_summary']['total_count'], 2)

        venue_b_data = next(v for v in results if v['id'] == self.venue_b.id)
        self.assertEqual(venue_b_data['event_state'], 'upcoming')
        self.assertEqual(venue_b_data['events_summary']['live_count'], 0)
        self.assertEqual(venue_b_data['events_summary']['upcoming_count'], 2)
        self.assertEqual(venue_b_data['events_summary']['total_count'], 2)

        venue_c_data = next(v for v in results if v['id'] == self.venue_c.id)
        self.assertEqual(venue_c_data['event_state'], 'none')
        self.assertEqual(venue_c_data['events_summary']['live_count'], 0)
        self.assertEqual(venue_c_data['events_summary']['upcoming_count'], 0)
        self.assertEqual(venue_c_data['events_summary']['total_count'], 0)

    def test_venue_map_layer_geojson_contains_event_state_and_summary(self):
        request = self.factory.get('/api/events/venues/map/')
        force_authenticate(request, user=self.organizer)
        response = self.venue_map_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        features = response.data['features']
        feature_a = next(f for f in features if f['id'] == self.venue_a.id)
        self.assertEqual(feature_a['properties']['event_state'], 'live')
        self.assertEqual(feature_a['properties']['events_summary']['live_count'], 1)
        self.assertEqual(feature_a['geometry']['coordinates'], [float(self.venue_a.longitude), float(self.venue_a.latitude)])

        feature_b = next(f for f in features if f['id'] == self.venue_b.id)
        self.assertEqual(feature_b['properties']['event_state'], 'upcoming')

        feature_c = next(f for f in features if f['id'] == self.venue_c.id)
        self.assertEqual(feature_c['properties']['event_state'], 'none')

    def test_staff_scoping_on_events_summary(self):
        # Staff is assigned only to venue_b's event_upcoming_b1
        request = self.factory.get('/api/events/venues/')
        force_authenticate(request, user=self.staff)
        response = self.venue_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        results = response.data.get('results', response.data)
        # Staff only sees venue_b
        venue_ids = [v['id'] for v in results]
        self.assertIn(self.venue_b.id, venue_ids)
        self.assertNotIn(self.venue_a.id, venue_ids)
        self.assertNotIn(self.venue_c.id, venue_ids)

        # Scoped count: staff sees 1 assigned event on venue_b, not 2
        venue_b_data = next(v for v in results if v['id'] == self.venue_b.id)
        self.assertEqual(venue_b_data['events_summary']['total_count'], 1)
        self.assertEqual(venue_b_data['events_summary']['upcoming_count'], 1)

    def test_flat_query_count_as_venues_grow_no_n_plus_one(self):
        # Add 5 more venues with events
        for i in range(5):
            v = Venue.objects.create(name=f"Extra Venue {i}", address=f"Extra {i}", city="Riyadh")
            Event.objects.create(
                organizer=self.organizer,
                venue=v,
                title=f"Extra Event {i}",
                date=timezone.now(),
                status=EventStatus.UPCOMING,
                is_active=True,
            )

        request = self.factory.get('/api/events/venues/')
        force_authenticate(request, user=self.organizer)

        # 1 query for count (pagination) + 1 query for annotated venues (+ schema search path under TenantTestCase)
        with self.assertNumQueries(4):
            response = self.venue_list_view(request)
            self.assertEqual(response.status_code, status.HTTP_200_OK)
            results = response.data.get('results', response.data)
            self.assertGreaterEqual(len(results), 8)

    def test_event_viewset_filtering_by_venue_and_status(self):
        # Filter by venue_b
        request = self.factory.get(f'/api/events/events/?venue={self.venue_b.id}')
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        results = response.data.get('results', response.data)
        self.assertEqual(len(results), 2)
        for e in results:
            self.assertEqual(e['venue']['id'], self.venue_b.id)

        # Filter by status=live
        request_live = self.factory.get('/api/events/events/?status=live')
        force_authenticate(request_live, user=self.organizer)
        response_live = self.event_list_view(request_live)
        self.assertEqual(response_live.status_code, status.HTTP_200_OK)

        results_live = response_live.data.get('results', response_live.data)
        self.assertEqual(len(results_live), 1)
        self.assertEqual(results_live[0]['id'], self.event_live.id)
        self.assertEqual(results_live[0]['status'], 'live')


class EventsMVPTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        self.factory = APIRequestFactory()
        self.event_list_view = EventViewSet.as_view({'get': 'list', 'post': 'create'})
        self.event_detail_view = EventViewSet.as_view({
            'get': 'retrieve',
            'put': 'update',
            'patch': 'partial_update',
            'delete': 'destroy',
        })
        self.event_cancel_view = EventViewSet.as_view({'post': 'cancel'})
        self.event_duplicate_view = EventViewSet.as_view({'post': 'duplicate'})

        from events.views import GuestViewSet
        self.guest_list_view = GuestViewSet.as_view({'get': 'list', 'post': 'create'})
        self.guest_detail_view = GuestViewSet.as_view({
            'get': 'retrieve',
            'patch': 'partial_update',
            'delete': 'destroy',
        })

        self.organizer = UserModel.objects.create_user(
            username='org_mvp',
            email='org_mvp@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.venue = Venue.objects.create(
            name='Royal Oasis',
            address='Al-Olaya St',
            city='Riyadh',
            latitude=Decimal('24.713600'),
            longitude=Decimal('46.675300'),
        )
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Tech Leaders Summit',
            date=timezone.now() + timezone.timedelta(days=10),
            ends_at=timezone.now() + timezone.timedelta(days=10, hours=4),
            venue=self.venue,
            expected_guests=150,
            status=EventStatus.UPCOMING,
        )

    def test_expected_guests_and_ends_at_serialization(self):
        request = self.factory.get(f'/api/events/events/{self.event.id}/')
        force_authenticate(request, user=self.organizer)
        response = self.event_detail_view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['expected_guests'], 150)
        self.assertIsNotNone(response.data['ends_at'])
        self.assertIn('guest_summary', response.data)
        self.assertEqual(response.data['guest_summary']['invited_count'], 0)
        self.assertEqual(response.data['guest_summary']['total_people'], 0)

    def test_delete_blocked_with_409_when_guests_exist(self):
        from events.models import Guest, RSVPStatus
        Guest.objects.create(
            event=self.event,
            name='Abdullah Khan',
            phone='+966500000001',
            allowed_companions=1,
            rsvp_status=RSVPStatus.CONFIRMED,
        )
        request = self.factory.delete(f'/api/events/events/{self.event.id}/')
        force_authenticate(request, user=self.organizer)
        response = self.event_detail_view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(response.data.get('code'), 'event_has_guests')
        self.assertEqual(response.data.get('guests_count'), 1)
        self.assertTrue(Event.objects.filter(id=self.event.id).exists())

    def test_delete_succeeds_when_zero_guests(self):
        empty_event = Event.objects.create(
            organizer=self.organizer,
            title='Empty Gathering',
            date=timezone.now() + timezone.timedelta(days=5),
            venue=self.venue,
        )
        request = self.factory.delete(f'/api/events/events/{empty_event.id}/')
        force_authenticate(request, user=self.organizer)
        response = self.event_detail_view(request, pk=empty_event.id)
        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])
        self.assertFalse(Event.objects.filter(id=empty_event.id).exists())

    def test_cancel_action_updates_status_and_reason(self):
        request = self.factory.post(
            f'/api/events/events/{self.event.id}/cancel/',
            {'reason': 'Inclement weather'},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.event_cancel_view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['status'], 'cancelled')
        self.assertEqual(response.data['cancel_reason'], 'Inclement weather')
        self.assertIsNotNone(response.data['cancelled_at'])

        self.event.refresh_from_db()
        self.assertEqual(self.event.status, EventStatus.CANCELLED)
        self.assertEqual(self.event.cancel_reason, 'Inclement weather')

    def test_duplicate_action_creates_clean_copy(self):
        from events.models import Guest
        Guest.objects.create(
            event=self.event,
            name='VIP Guest',
            phone='+966500000002',
        )
        request = self.factory.post(f'/api/events/events/{self.event.id}/duplicate/')
        force_authenticate(request, user=self.organizer)
        response = self.event_duplicate_view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['title'], f"{self.event.title} (copy)")
        self.assertEqual(response.data['expected_guests'], 150)
        self.assertEqual(response.data['guest_count'], 0)
        self.assertEqual(response.data['status'], 'upcoming')

    def test_guest_summary_single_query_count(self):
        from events.models import Guest, RSVPStatus
        # Add 3 guests with various statuses
        Guest.objects.create(
            event=self.event,
            name='Guest 1',
            phone='+966500000003',
            allowed_companions=2,
            confirmed_companions=2,
            rsvp_status=RSVPStatus.CONFIRMED,
        )
        Guest.objects.create(
            event=self.event,
            name='Guest 2',
            phone='+966500000004',
            allowed_companions=1,
            rsvp_status=RSVPStatus.DECLINED,
        )
        Guest.objects.create(
            event=self.event,
            name='Guest 3',
            phone='+966500000005',
            allowed_companions=0,
            rsvp_status=RSVPStatus.PENDING,
        )

        request = self.factory.get('/api/events/events/')
        force_authenticate(request, user=self.organizer)

        # Queries for pagination, annotated events with select_related('venue'), schema search path, and task summaries
        with self.assertNumQueries(10):
            response = self.event_list_view(request)
            self.assertEqual(response.status_code, status.HTTP_200_OK)
            results = response.data.get('results', response.data)
            ev = [e for e in results if e['id'] == self.event.id][0]
            summary = ev['guest_summary']
            self.assertEqual(summary['invited_count'], 3)
            self.assertEqual(summary['confirmed'], 1)
            self.assertEqual(summary['confirmed_total'], 3) # 1 + 2 companions
            self.assertEqual(summary['declined'], 1)
            self.assertEqual(summary['pending'], 1)
            self.assertEqual(summary['total_people'], 6) # 3 guests + 3 allowed companions

    def test_manual_rsvp_patch_records_timestamp(self):
        from events.models import Guest, RSVPStatus
        guest = Guest.objects.create(
            event=self.event,
            name='Phone RSVP Guest',
            phone='+966500000006',
            rsvp_status=RSVPStatus.PENDING,
        )
        self.assertIsNone(guest.rsvp_responded_at)

        request = self.factory.patch(
            f'/api/events/guests/{guest.id}/',
            {'rsvp_status': RSVPStatus.CONFIRMED},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.guest_detail_view(request, pk=guest.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['rsvp_status'], 'confirmed')
        self.assertIsNotNone(response.data['rsvp_responded_at'])

        guest.refresh_from_db()
        self.assertEqual(guest.rsvp_status, RSVPStatus.CONFIRMED)
        self.assertIsNotNone(guest.rsvp_responded_at)

    def test_event_details_changed_after_invite_flag(self):
        from events.models import Guest
        Guest.objects.create(
            event=self.event,
            name='Invited Guest',
            phone='+966500000007',
        )
        self.assertFalse(self.event.details_changed_after_invite)

        new_date = self.event.date + timezone.timedelta(days=2)
        new_ends_at = self.event.ends_at + timezone.timedelta(days=2)
        request = self.factory.patch(
            f'/api/events/events/{self.event.id}/',
            {
                'date': new_date.isoformat(),
                'ends_at': new_ends_at.isoformat(),
            },
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.event_detail_view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['details_changed_after_invite'])

        self.event.refresh_from_db()
        self.assertTrue(self.event.details_changed_after_invite)

    def test_past_date_rejected_for_new_event(self):
        past_date = timezone.now() - timezone.timedelta(days=1)
        request = self.factory.post(
            '/api/events/events/',
            {
                'title': 'Past Gathering',
                'venue': self.venue.id,
                'date': past_date.isoformat(),
            },
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('date', response.data)

    def test_event_viewset_filtering_by_date_range(self):
        now = timezone.now()
        e_past = Event.objects.create(
            organizer=self.organizer,
            title="Past Event Filter Test",
            date=now - timezone.timedelta(days=10),
            venue=self.venue,
        )
        e_current = Event.objects.create(
            organizer=self.organizer,
            title="Current Event Filter Test",
            date=now + timezone.timedelta(days=5),
            venue=self.venue,
        )
        e_future = Event.objects.create(
            organizer=self.organizer,
            title="Future Event Filter Test",
            date=now + timezone.timedelta(days=30),
            venue=self.venue,
        )

        # Filter: starts_after (now)
        after_str = now.isoformat()
        request = self.factory.get(f'/api/events/events/?starts_after={after_str}')
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = response.data.get('results', response.data)
        ids = [e['id'] for e in results]
        self.assertIn(e_current.id, ids)
        self.assertIn(e_future.id, ids)
        self.assertNotIn(e_past.id, ids)

        # Filter: starts_before (now + 15 days)
        before_str = (now + timezone.timedelta(days=15)).isoformat()
        request = self.factory.get(f'/api/events/events/?starts_before={before_str}')
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = response.data.get('results', response.data)
        ids = [e['id'] for e in results]
        self.assertIn(e_past.id, ids)
        self.assertIn(e_current.id, ids)
        self.assertNotIn(e_future.id, ids)

        # Filter: both starts_after and starts_before
        request = self.factory.get(f'/api/events/events/?starts_after={after_str}&starts_before={before_str}')
        force_authenticate(request, user=self.organizer)
        response = self.event_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = response.data.get('results', response.data)
        ids = [e['id'] for e in results]
        self.assertIn(e_current.id, ids)
        self.assertNotIn(e_past.id, ids)
        self.assertNotIn(e_future.id, ids)


from django_tenants.test.cases import TenantTestCase

class GuestsAndTablesTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        from events.views import TableViewSet, GuestViewSet
        from guests.views import BulkActionGuestsView, CopyFromEventGuestsView, ExportGuestsView
        self.factory = APIRequestFactory()
        self.guest_list_view = GuestViewSet.as_view({'get': 'list', 'post': 'create'})
        self.guest_detail_view = GuestViewSet.as_view({'get': 'retrieve', 'patch': 'partial_update', 'delete': 'destroy'})
        self.table_list_view = TableViewSet.as_view({'get': 'list', 'post': 'create'})
        self.table_detail_view = TableViewSet.as_view({'delete': 'destroy', 'patch': 'partial_update'})
        self.event_detail_view = EventViewSet.as_view({'post': 'generate_tables'})
        self.bulk_action_view = BulkActionGuestsView.as_view()
        self.copy_event_view = CopyFromEventGuestsView.as_view()
        self.export_view = ExportGuestsView.as_view()

        self.organizer = UserModel.objects.create_user(
            username='org_guests',
            email='org_guests@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff = UserModel.objects.create_user(
            username='staff_guests',
            email='staff_guests@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )
        self.venue = Venue.objects.create(
            name='Majlis Hall',
            city='Riyadh',
            address='Al-Olaya',
            latitude=Decimal('24.713600'),
            longitude=Decimal('46.675300'),
            capacity=300,
        )
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Annual Gala',
            date=timezone.now() + timezone.timedelta(days=5),
            venue=self.venue,
        )
        self.event.assigned_staff.add(self.staff)

    def test_guest_list_facets_and_people_totals_assert_num_queries(self):
        from events.models import Guest, Table, RSVPStatus, WhatsAppStatus
        table = Table.objects.create(event=self.event, table_number='T1', capacity=10)

        # 1. Confirmed seated guest with 2 confirmed companions
        Guest.objects.create(
            event=self.event,
            table=table,
            name='Fahad Al-Otaibi',
            phone='+966501111111',
            allowed_companions=2,
            confirmed_companions=2,
            rsvp_status=RSVPStatus.CONFIRMED,
        )
        # 2. Confirmed unassigned guest
        Guest.objects.create(
            event=self.event,
            name='Noura Al-Shehri',
            phone='+966502222222',
            allowed_companions=1,
            confirmed_companions=1,
            rsvp_status=RSVPStatus.CONFIRMED,
        )
        # 3. Declined guest
        Guest.objects.create(
            event=self.event,
            name='Saud Al-Ghamdi',
            phone='+966503333333',
            allowed_companions=0,
            rsvp_status=RSVPStatus.DECLINED,
        )
        # 4. Pending guest created 4 days ago (no reply 3d) with invalid phone
        old_guest = Guest.objects.create(
            event=self.event,
            name='Old Guest',
            phone='invalid123',
            allowed_companions=1,
            rsvp_status=RSVPStatus.PENDING,
            whatsapp_status=WhatsAppStatus.FAILED,
        )
        Guest.objects.filter(id=old_guest.id).update(
            created_at=timezone.now() - timezone.timedelta(days=4)
        )

        request = self.factory.get(f'/api/events/guests/?event={self.event.id}')
        force_authenticate(request, user=self.organizer)

        # Query count assertion: flat number of queries (search_path + facets aggregate + paginator count + page items)
        with self.assertNumQueries(6):
            response = self.guest_list_view(request)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        facets = response.data['facets']
        self.assertEqual(facets['all'], 4)
        self.assertEqual(facets['confirmed'], 2)
        self.assertEqual(facets['declined'], 1)
        self.assertEqual(facets['pending'], 1)
        self.assertEqual(facets['unassigned_confirmed'], 1)
        self.assertEqual(facets['no_reply_3d'], 1)
        self.assertEqual(facets['failed_invites'], 1)
        self.assertEqual(facets['invalid_phone'], 1)

        people = response.data['people_totals']
        # total_invited: 4 guests + 2 + 1 + 0 + 1 = 8 total people
        self.assertEqual(people['total_invited'], 8)
        # confirmed_total: 2 guests + 2 + 1 = 5
        self.assertEqual(people['confirmed_total'], 5)

    def test_staff_phone_is_masked(self):
        from events.models import Guest
        Guest.objects.create(
            event=self.event,
            name='VIP Dignitary',
            phone='+966501234567',
        )
        request = self.factory.get(f'/api/events/guests/?event={self.event.id}')
        force_authenticate(request, user=self.staff)
        response = self.guest_list_view(request)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        guest_data = response.data['results'][0]
        self.assertTrue(guest_data['phone'].endswith('567'))
        self.assertIn('•', guest_data['phone'])
        self.assertNotIn('01234', guest_data['phone'])

    def test_generate_tables_and_delete_block(self):
        from events.models import Table, Guest
        request = self.factory.post(
            f'/api/events/events/{self.event.id}/generate-tables/',
            {'count': 3, 'capacity': 6, 'start_number': 1},
            format='json',
        )
        force_authenticate(request, user=self.organizer)
        response = self.event_detail_view(request, pk=self.event.id)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        tables_data = response.data['data'] if isinstance(response.data, dict) and 'data' in response.data else response.data
        self.assertEqual(len(tables_data), 3)

        t1 = Table.objects.get(event=self.event, table_number='1')
        Guest.objects.create(event=self.event, table=t1, name='Seated Guest', phone='+966509999999')

        # Try to delete table with guest: should return 409
        del_req = self.factory.delete(f'/api/events/tables/{t1.id}/')
        force_authenticate(del_req, user=self.organizer)
        del_resp = self.table_detail_view(del_req, pk=t1.id)
        self.assertEqual(del_resp.status_code, status.HTTP_409_CONFLICT)
        self.assertEqual(del_resp.data['code'], 'table_has_guests')

    def test_table_capacity_validation_prevents_overbooking(self):
        from events.models import Table, Guest, RSVPStatus
        table = Table.objects.create(event=self.event, table_number='VIP', capacity=4)
        # Guest 1 takes 3 seats (1 + 2 companions)
        Guest.objects.create(
            event=self.event,
            table=table,
            name='Lead Guest',
            phone='+966501111112',
            confirmed_companions=2,
            rsvp_status=RSVPStatus.CONFIRMED,
        )

        # Guest 2 has 2 companions (needs 3 seats). 3 + 3 = 6 > 4 -> Overbooking blocked!
        g2 = Guest.objects.create(
            event=self.event,
            name='Overflow Guest',
            phone='+966501111113',
            confirmed_companions=2,
            rsvp_status=RSVPStatus.CONFIRMED,
        )
        patch_req = self.factory.patch(
            f'/api/events/guests/{g2.id}/',
            {'table': table.id},
            format='json',
        )
        force_authenticate(patch_req, user=self.organizer)
        patch_resp = self.guest_detail_view(patch_req, pk=g2.id)
        self.assertEqual(patch_resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('table', patch_resp.data)

    def test_bulk_actions_atomic(self):
        from events.models import Guest, RSVPStatus
        g1 = Guest.objects.create(event=self.event, name='Bulk 1', phone='+966501111114')
        g2 = Guest.objects.create(event=self.event, name='Bulk 2', phone='+966501111115')

        # 1. Bulk set RSVP
        req = self.factory.post(
            '/api/guests/bulk-action/',
            {
                'event': self.event.id,
                'ids': [g1.id, g2.id],
                'action': 'set_rsvp',
                'payload': {'rsvp_status': 'confirmed'},
            },
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.bulk_action_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['done'], 2)

        g1.refresh_from_db()
        g2.refresh_from_db()
        self.assertEqual(g1.rsvp_status, RSVPStatus.CONFIRMED)
        self.assertEqual(g2.rsvp_status, RSVPStatus.CONFIRMED)

        # 2. Bulk delete
        del_req = self.factory.post(
            '/api/guests/bulk-action/',
            {
                'event': self.event.id,
                'ids': [g1.id, g2.id],
                'action': 'delete',
            },
            format='json',
        )
        force_authenticate(del_req, user=self.organizer)
        del_resp = self.bulk_action_view(del_req)
        self.assertEqual(del_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(del_resp.data['done'], 2)
        self.assertFalse(Guest.objects.filter(id__in=[g1.id, g2.id]).exists())

    def test_copy_from_another_event(self):
        from events.models import Guest
        target_event = Event.objects.create(
            organizer=self.organizer,
            title='Next Gathering',
            date=timezone.now() + timezone.timedelta(days=14),
            venue=self.venue,
        )
        # Target already has one guest
        Guest.objects.create(event=target_event, name='Existing In Target', phone='+966501111116')

        # Source has 2 guests, one with same phone as target
        Guest.objects.create(event=self.event, name='Unique In Source', phone='+966501111117')
        Guest.objects.create(event=self.event, name='Duplicate In Source', phone='+966501111116')

        req = self.factory.post(
            '/api/guests/copy-from-event/',
            {
                'source_event': self.event.id,
                'target_event': target_event.id,
                'only_confirmed': False,
            },
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.copy_event_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['copied_count'], 1)
        self.assertEqual(resp.data['duplicates_count'], 1)
        self.assertEqual(resp.data['total_source'], 2)

    def test_export_guests_csv_and_formula_injection(self):
        from events.models import Guest
        # Formula injection string
        Guest.objects.create(
            event=self.event,
            name='=cmd|"/C calc"!A0',
            phone='+966501111118',
        )

        # Staff receives 403 Forbidden
        staff_req = self.factory.get(f'/api/guests/export/?event={self.event.id}')
        force_authenticate(staff_req, user=self.staff)
        staff_resp = self.export_view(staff_req)
        self.assertEqual(staff_resp.status_code, status.HTTP_403_FORBIDDEN)

        # Organizer gets sanitized CSV
        org_req = self.factory.get(f'/api/guests/export/?event={self.event.id}')
        force_authenticate(org_req, user=self.organizer)
        org_resp = self.export_view(org_req)
        self.assertEqual(org_resp.status_code, status.HTTP_200_OK)
        content = org_resp.content.decode('utf-8')
        self.assertIn("'=cmd", content)
        self.assertIn("'+966501111118", content)


class GlobalDirectoryAndEventGuestsTestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        from guests.views import GuestViewSet as DirGuestViewSet, GuestGroupViewSet, BulkCreateGuestsView
        from events.views import EventViewSet
        self.factory = APIRequestFactory()
        self.dir_guest_list_view = DirGuestViewSet.as_view({'get': 'list', 'post': 'create'})
        self.dir_guest_detail_view = DirGuestViewSet.as_view({'get': 'retrieve', 'patch': 'partial_update', 'delete': 'destroy'})
        self.group_list_view = GuestGroupViewSet.as_view({'get': 'list', 'post': 'create'})
        self.group_detail_view = GuestGroupViewSet.as_view({'get': 'retrieve', 'patch': 'partial_update', 'delete': 'destroy'})
        self.group_add_members_view = GuestGroupViewSet.as_view({'post': 'add_members'})
        self.group_remove_members_view = GuestGroupViewSet.as_view({'post': 'remove_members'})
        self.event_add_guests_view = EventViewSet.as_view({'post': 'add_guests'})

        self.organizer = UserModel.objects.create_user(
            username='org_dir_test',
            email='org_dir@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff = UserModel.objects.create_user(
            username='staff_dir_test',
            email='staff_dir@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )
        self.event = Event.objects.create(
            organizer=self.organizer,
            title='Upcoming Gala',
            date=timezone.now() + timezone.timedelta(days=7),
            status=EventStatus.UPCOMING,
        )
        self.event.assigned_staff.add(self.staff)

    def test_directory_guest_crud_and_arabic_normalization(self):
        from guests.models import Guest
        req = self.factory.post(
            '/api/guests/guests/',
            {
                'name': 'مُحَمَّدُ العَلِي',
                'phone': '0501234567',
                'default_companions': 2,
            },
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.dir_guest_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        guest_id = resp.data['id']

        g = Guest.objects.get(id=guest_id)
        self.assertEqual(g.name_normalized, 'محمد العلي')
        self.assertEqual(g.phone, '+966501234567')
        self.assertEqual(g.default_companions, 2)

    def test_guest_groups_crud_and_membership(self):
        from guests.models import Guest, GuestGroup
        g1 = Guest.objects.create(name='Member 1', phone='+966501111222')
        g2 = Guest.objects.create(name='Member 2', phone='+966501111333')

        group = GuestGroup.objects.create(name='VIPs', color='amber')

        # Add members
        req = self.factory.post(
            f'/api/guests/groups/{group.id}/add-members/',
            {'guest_ids': [g1.id, g2.id]},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.group_add_members_view(req, pk=group.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['added_count'], 2)
        self.assertEqual(resp.data['total_members'], 2)

        # Remove member
        del_req = self.factory.post(
            f'/api/guests/groups/{group.id}/remove-members/',
            {'guest_ids': [g1.id]},
            format='json',
        )
        force_authenticate(del_req, user=self.organizer)
        del_resp = self.group_remove_members_view(del_req, pk=group.id)
        self.assertEqual(del_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(del_resp.data['removed_count'], 1)
        self.assertEqual(del_resp.data['total_members'], 1)

        # g1 is NOT deleted
        self.assertTrue(Guest.objects.filter(id=g1.id).exists())

    def test_propagation_to_uninvited_upcoming_events(self):
        from guests.models import Guest
        from events.models import EventGuest, WhatsAppStatus

        g = Guest.objects.create(name='Original Name', phone='+966500000001')

        # 1. Upcoming uninvited event
        eg_upcoming = EventGuest.objects.create(
            event=self.event,
            guest=g,
            snapshot_name=g.name,
            snapshot_phone=g.phone,
            whatsapp_status=WhatsAppStatus.NOT_SENT,
        )

        # 2. Finished event
        past_event = Event.objects.create(
            organizer=self.organizer,
            title='Past Gathering',
            date=timezone.now() - timezone.timedelta(days=10),
            status=EventStatus.FINISHED,
        )
        eg_past = EventGuest.objects.create(
            event=past_event,
            guest=g,
            snapshot_name=g.name,
            snapshot_phone=g.phone,
            whatsapp_status=WhatsAppStatus.NOT_SENT,
        )

        # 3. Upcoming invited event
        upcoming_invited_event = Event.objects.create(
            organizer=self.organizer,
            title='Another Upcoming Gathering',
            date=timezone.now() + timezone.timedelta(days=12),
            status=EventStatus.UPCOMING,
        )
        eg_invited = EventGuest.objects.create(
            event=upcoming_invited_event,
            guest=g,
            snapshot_name=g.name,
            snapshot_phone=g.phone,
            whatsapp_status=WhatsAppStatus.SENT,
        )

        # Organizer edits directory contact
        patch_req = self.factory.patch(
            f'/api/guests/guests/{g.id}/',
            {'name': 'Updated Name', 'phone': '+966500000099'},
            format='json',
        )
        force_authenticate(patch_req, user=self.organizer)
        patch_resp = self.dir_guest_detail_view(patch_req, pk=g.id)
        self.assertEqual(patch_resp.status_code, status.HTTP_200_OK)

        eg_upcoming.refresh_from_db()
        eg_past.refresh_from_db()
        eg_invited.refresh_from_db()

        # Upcoming uninvited was updated!
        self.assertEqual(eg_upcoming.snapshot_name, 'Updated Name')
        self.assertEqual(eg_upcoming.snapshot_phone, '+966500000099')

        # Past and invited events were preserved!
        self.assertEqual(eg_past.snapshot_name, 'Original Name')
        self.assertEqual(eg_past.snapshot_phone, '+966500000001')
        self.assertEqual(eg_invited.snapshot_name, 'Original Name')
        self.assertEqual(eg_invited.snapshot_phone, '+966500000001')

    def test_deleting_directory_contact_preserves_event_guest(self):
        from guests.models import Guest
        from events.models import EventGuest

        g = Guest.objects.create(name='Preserved Guest', phone='+966508888888')
        eg = EventGuest.objects.create(
            event=self.event,
            guest=g,
            snapshot_name=g.name,
            snapshot_phone=g.phone,
        )

        del_req = self.factory.delete(f'/api/guests/guests/{g.id}/')
        force_authenticate(del_req, user=self.organizer)
        del_resp = self.dir_guest_detail_view(del_req, pk=g.id)
        self.assertIn(del_resp.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])

        eg.refresh_from_db()
        self.assertIsNone(eg.guest)
        self.assertEqual(eg.snapshot_name, 'Preserved Guest')
        self.assertEqual(eg.snapshot_phone, '+966508888888')

    def test_add_guests_to_event_with_deduplication(self):
        from guests.models import Guest, GuestGroup
        from events.models import EventGuest

        g1 = Guest.objects.create(name='Guest 1', phone='+966501111444')
        g2 = Guest.objects.create(name='Guest 2', phone='+966501111555')
        g3 = Guest.objects.create(name='Guest 3', phone='+966501111666')

        group = GuestGroup.objects.create(name='Family')
        group.guests.add(g2, g3)

        # Event already has g1
        EventGuest.objects.create(
            event=self.event,
            guest=g1,
            snapshot_name=g1.name,
            snapshot_phone=g1.phone,
        )

        req = self.factory.post(
            f'/api/events/events/{self.event.id}/guests/add/',
            {
                'guest_ids': [g1.id],
                'group_ids': [group.id],
            },
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.event_add_guests_view(req, pk=self.event.id)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        self.assertEqual(resp.data['added_count'], 2)  # g2 and g3
        self.assertEqual(resp.data['already_in_event_count'], 1)  # g1 was already in event
        self.assertEqual(resp.data['new_from_groups_count'], 2)

    def test_staff_forbidden_on_directory(self):
        req = self.factory.get('/api/guests/guests/')
        force_authenticate(req, user=self.staff)
        resp = self.dir_guest_list_view(req)
        self.assertEqual(resp.status_code, status.HTTP_403_FORBIDDEN)

        grp_req = self.factory.get('/api/guests/groups/')
        force_authenticate(grp_req, user=self.staff)
        grp_resp = self.group_list_view(grp_req)
        self.assertEqual(grp_resp.status_code, status.HTTP_403_FORBIDDEN)

    def test_group_set_members(self):
        from guests.models import Guest, GuestGroup
        from guests.views import GuestGroupViewSet

        group = GuestGroup.objects.create(name='VIP Set Test')
        g1 = Guest.objects.create(name='Guest 1', phone='+966509990001')
        g2 = Guest.objects.create(name='Guest 2', phone='+966509990002')
        g3 = Guest.objects.create(name='Guest 3', phone='+966509990003')

        group.guests.add(g1)
        self.assertEqual(group.guests.count(), 1)

        set_view = GuestGroupViewSet.as_view({'post': 'set_members'})
        req = self.factory.post(
            f'/api/guests/groups/{group.id}/set-members/',
            {'guest_ids': [g2.id, g3.id]},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = set_view(req, pk=group.id)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['total_members'], 2)

        member_ids = list(group.guests.values_list('id', flat=True))
        self.assertNotIn(g1.id, member_ids)
        self.assertIn(g2.id, member_ids)
        self.assertIn(g3.id, member_ids)


class BulkOperationsAPITestCase(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    def setUp(self):
        super().setUp()
        from events.views import VenueViewSet, EventViewSet, TaskViewSet
        from guests.views import GuestViewSet as DirGuestViewSet, GuestGroupViewSet

        self.factory = APIRequestFactory()
        self.venue_bulk_delete_view = VenueViewSet.as_view({'post': 'bulk_delete'})
        self.venue_bulk_archive_view = VenueViewSet.as_view({'post': 'bulk_archive'})
        self.event_bulk_delete_view = EventViewSet.as_view({'post': 'bulk_delete'})
        self.event_bulk_cancel_view = EventViewSet.as_view({'post': 'bulk_cancel'})
        self.task_bulk_update_status_view = TaskViewSet.as_view({'post': 'bulk_update_status'})
        self.task_bulk_delete_view = TaskViewSet.as_view({'post': 'bulk_delete'})
        self.guest_bulk_delete_view = DirGuestViewSet.as_view({'post': 'bulk_delete'})
        self.group_bulk_delete_view = GuestGroupViewSet.as_view({'post': 'bulk_delete'})

        self.organizer = UserModel.objects.create_user(
            username='org_bulk_test',
            email='org_bulk@example.com',
            password='password123',
            role=User.Role.ORGANIZER,
        )
        self.staff = UserModel.objects.create_user(
            username='staff_bulk_test',
            email='staff_bulk@example.com',
            password='password123',
            role=User.Role.STAFF,
            created_by=self.organizer,
        )

    def test_venue_bulk_delete_and_archive(self):
        v1 = Venue.objects.create(name='Venue Unlinked 1', city='Riyadh', address='A1')
        v2 = Venue.objects.create(name='Venue Unlinked 2', city='Jeddah', address='A2')
        v3 = Venue.objects.create(name='Venue Linked', city='Dammam', address='A3')
        Event.objects.create(
            organizer=self.organizer,
            title='Event at v3',
            date=timezone.now() + timezone.timedelta(days=1),
            venue=v3,
        )

        # 1. Bulk delete: v1 and v2 succeed, v3 protected (linked to event)
        req = self.factory.post(
            '/api/events/venues/bulk-delete/',
            {'ids': [v1.id, v2.id, v3.id]},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.venue_bulk_delete_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['data']['deleted_count'], 2)
        self.assertEqual(set(resp.data['data']['deleted_ids']), {v1.id, v2.id})
        self.assertEqual(resp.data['data']['failed_count'], 1)
        self.assertEqual(resp.data['data']['failed'][0]['id'], v3.id)
        self.assertEqual(resp.data['data']['failed'][0]['code'], 'venue_in_use')
        self.assertFalse(Venue.objects.filter(id__in=[v1.id, v2.id]).exists())
        self.assertTrue(Venue.objects.filter(id=v3.id).exists())
        self.assertIn('deleted', resp.data)
        self.assertEqual(set(resp.data['deleted']['venues']), {v1.id, v2.id})

        # 2. Bulk archive
        archive_req = self.factory.post(
            '/api/events/venues/bulk-archive/',
            {'ids': [v3.id], 'is_active': False},
            format='json',
        )
        force_authenticate(archive_req, user=self.organizer)
        arch_resp = self.venue_bulk_archive_view(archive_req)
        self.assertEqual(arch_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(arch_resp.data['data']['updated_count'], 1)
        v3.refresh_from_db()
        self.assertFalse(v3.is_active)
        self.assertIn('changes', arch_resp.data)
        self.assertEqual(arch_resp.data['changes']['venues'][0]['id'], v3.id)

    def test_event_bulk_delete_and_cancel(self):
        from events.models import EventGuest
        e1 = Event.objects.create(organizer=self.organizer, title='Empty Event 1', date=timezone.now() + timezone.timedelta(days=2))
        e2 = Event.objects.create(organizer=self.organizer, title='Event with Guest', date=timezone.now() + timezone.timedelta(days=3))
        EventGuest.objects.create(event=e2, snapshot_name='Guest 1', snapshot_phone='+966500001111')

        # 1. Bulk delete: e1 deleted, e2 protected because it has guests
        req = self.factory.post(
            '/api/events/events/bulk-delete/',
            {'ids': [e1.id, e2.id]},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.event_bulk_delete_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['data']['deleted_count'], 1)
        self.assertEqual(resp.data['data']['deleted_ids'], [e1.id])
        self.assertEqual(resp.data['data']['failed_count'], 1)
        self.assertEqual(resp.data['data']['failed'][0]['id'], e2.id)
        self.assertEqual(resp.data['data']['failed'][0]['code'], 'event_has_guests')
        self.assertFalse(Event.objects.filter(id=e1.id).exists())
        self.assertTrue(Event.objects.filter(id=e2.id).exists())
        self.assertIn('deleted', resp.data)
        self.assertEqual(resp.data['deleted']['events'], [e1.id])

        # 2. Bulk cancel
        cancel_req = self.factory.post(
            '/api/events/events/bulk-cancel/',
            {'ids': [e2.id], 'reason': 'Inclement weather'},
            format='json',
        )
        force_authenticate(cancel_req, user=self.organizer)
        cancel_resp = self.event_bulk_cancel_view(cancel_req)
        self.assertEqual(cancel_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(cancel_resp.data['data']['cancelled_count'], 1)
        e2.refresh_from_db()
        self.assertEqual(e2.status, EventStatus.CANCELLED)
        self.assertEqual(e2.cancel_reason, 'Inclement weather')
        self.assertIn('changes', cancel_resp.data)

    def test_task_bulk_update_status_and_delete(self):
        from events.models import Task
        event = Event.objects.create(organizer=self.organizer, title='Task Event', date=timezone.now() + timezone.timedelta(days=4))
        t1 = Task.objects.create(event=event, title='Task 1', is_completed=False)
        t2 = Task.objects.create(event=event, title='Task 2', is_completed=False)
        t3 = Task.objects.create(event=event, title='Task 3', is_completed=False)

        # 1. Bulk update status to done
        req = self.factory.post(
            '/api/events/tasks/bulk-update-status/',
            {'ids': [t1.id, t2.id], 'status': 'done'},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.task_bulk_update_status_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['data']['updated_count'], 2)
        t1.refresh_from_db()
        t2.refresh_from_db()
        self.assertTrue(t1.is_completed)
        self.assertTrue(t2.is_completed)
        self.assertIn('changes', resp.data)
        self.assertEqual(len(resp.data['changes']['tasks']), 2)

        # 2. Bulk delete tasks
        del_req = self.factory.post(
            '/api/events/tasks/bulk-delete/',
            {'ids': [t1.id, t2.id, t3.id]},
            format='json',
        )
        force_authenticate(del_req, user=self.organizer)
        del_resp = self.task_bulk_delete_view(del_req)
        self.assertEqual(del_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(del_resp.data['data']['deleted_count'], 3)
        self.assertFalse(Task.objects.filter(id__in=[t1.id, t2.id, t3.id]).exists())
        self.assertIn('deleted', del_resp.data)
        self.assertEqual(set(del_resp.data['deleted']['tasks']), {t1.id, t2.id, t3.id})

    def test_guest_and_group_bulk_delete(self):
        from guests.models import Guest, GuestGroup
        g1 = Guest.objects.create(name='Guest 1', phone='+966509991111')
        g2 = Guest.objects.create(name='Guest 2', phone='+966509992222')
        group = GuestGroup.objects.create(name='VIP Bulk Group')
        group.guests.add(g1, g2)
        group.refresh_from_db()
        self.assertEqual(group.members_count, 2)

        # Bulk delete guests
        req = self.factory.post(
            '/api/guests/guests/bulk-delete/',
            {'ids': [g1.id, g2.id]},
            format='json',
        )
        force_authenticate(req, user=self.organizer)
        resp = self.guest_bulk_delete_view(req)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data['data']['deleted_count'], 2)
        self.assertFalse(Guest.objects.filter(id__in=[g1.id, g2.id]).exists())
        group.refresh_from_db()
        self.assertEqual(group.members_count, 0)
        self.assertIn('deleted', resp.data)
        self.assertEqual(set(resp.data['deleted']['guests']), {g1.id, g2.id})

        # Bulk delete groups
        grp_req = self.factory.post(
            '/api/guests/groups/bulk-delete/',
            {'ids': [group.id]},
            format='json',
        )
        force_authenticate(grp_req, user=self.organizer)
        grp_resp = self.group_bulk_delete_view(grp_req)
        self.assertEqual(grp_resp.status_code, status.HTTP_200_OK)
        self.assertEqual(grp_resp.data['data']['deleted_count'], 1)
        self.assertFalse(GuestGroup.objects.filter(id=group.id).exists())






