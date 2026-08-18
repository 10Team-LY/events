from django.urls import path, include
from rest_framework.routers import DefaultRouter

from .views import (
    EventViewSet, TableViewSet, GuestViewSet, CheckInLogViewSet,
    GuestRSVPView, GuestConfirmView, CheckInView,
)

router = DefaultRouter()
router.register('events', EventViewSet, basename='event')
router.register('tables', TableViewSet, basename='table')
router.register('guests', GuestViewSet, basename='guest')
router.register('checkin-logs', CheckInLogViewSet, basename='checkinlog')

urlpatterns = [
    # Public RSVP flow (no auth) — hit from the guest's WhatsApp link
    path('rsvp/<str:qr_token>/', GuestRSVPView.as_view(), name='guest-rsvp'),
    path('rsvp/<str:qr_token>/confirm/', GuestConfirmView.as_view(), name='guest-confirm'),

    # Gate scanner (Staff/Organizer, authenticated)
    path('check-in/', CheckInView.as_view(), name='check-in'),

    path('', include(router.urls)),
]