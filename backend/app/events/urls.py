from django.urls import path, include
from rest_framework.routers import DefaultRouter

from .views import (
    VenueViewSet, EventViewSet, TableViewSet, GuestViewSet, CheckInLogViewSet,
    GuestRSVPView, GuestConfirmView, CheckInView, GeoSearchView,
    BulkActionGuestsView, ExportEventGuestsView,
    CheckInSyncView, CheckInUndoView, TaskViewSet, StaffShiftViewSet,
    EventHostViewSet, EventPassViewSet,
)
from .dashboard_view import DashboardView

router = DefaultRouter()
router.register('venues', VenueViewSet, basename='venue')
router.register('events', EventViewSet, basename='event')
router.register('hosts', EventHostViewSet, basename='eventhost')
router.register('passes', EventPassViewSet, basename='eventpass')
router.register('tables', TableViewSet, basename='table')
router.register('guests', GuestViewSet, basename='guest')
router.register('event-guests', GuestViewSet, basename='eventguest')
router.register('tasks', TaskViewSet, basename='task')
router.register('shifts', StaffShiftViewSet, basename='staffshift')
router.register('checkin-logs', CheckInLogViewSet, basename='checkinlog')

urlpatterns = [
    # Aggregated dashboard endpoint
    path('dashboard/', DashboardView.as_view(), name='events-dashboard'),

    # Geo search proxy (Photon)
    path('geo/search/', GeoSearchView.as_view(), name='geo-search'),

    # Event guests bulk-action and export
    path('guests/bulk-action/', BulkActionGuestsView.as_view(), name='event-guest-bulk-action'),
    path('guests/export/', ExportEventGuestsView.as_view(), name='event-guest-export'),

    # Public RSVP flow (no auth) — hit from the guest's WhatsApp link
    path('rsvp/<str:qr_token>/', GuestRSVPView.as_view(), name='guest-rsvp'),
    path('rsvp/<str:qr_token>/confirm/', GuestConfirmView.as_view(), name='guest-confirm'),

    # Gate scanner (Staff/Organizer, authenticated)
    path('check-in/', CheckInView.as_view(), name='check-in'),
    path('check-in/sync/', CheckInSyncView.as_view(), name='check-in-sync'),
    path('check-in/undo/', CheckInUndoView.as_view(), name='check-in-undo'),

    path('', include(router.urls)),
]
