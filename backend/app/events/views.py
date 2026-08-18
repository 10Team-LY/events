from django.db import transaction
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import viewsets, generics, permissions, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Event, Table, Guest, CheckInLog
from .permissions import IsOrganizerOrStaffReadOnly, _owning_organizer_id
from .serializers import (
    EventSerializer, TableSerializer, GuestSerializer,
    GuestRSVPSerializer, CheckInLogSerializer, QRScanSerializer,
)


class EventViewSet(viewsets.ModelViewSet):
    serializer_class = EventSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffReadOnly]

    def get_queryset(self):
        owning_id = _owning_organizer_id(self.request.user)
        return Event.objects.filter(organizer_id=owning_id)

    def perform_create(self, serializer):
        serializer.save(organizer=self.request.user)


class TableViewSet(viewsets.ModelViewSet):
    serializer_class = TableSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffReadOnly]

    def get_queryset(self):
        owning_id = _owning_organizer_id(self.request.user)
        qs = Table.objects.filter(event__organizer_id=owning_id)
        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(event_id=event_id)
        return qs


class GuestViewSet(viewsets.ModelViewSet):
    serializer_class = GuestSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffReadOnly]

    def get_queryset(self):
        owning_id = _owning_organizer_id(self.request.user)
        qs = Guest.objects.filter(event__organizer_id=owning_id)
        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(event_id=event_id)
        return qs


class CheckInLogViewSet(viewsets.ReadOnlyModelViewSet):
    """Read-only feed for the live dashboard — actual check-ins happen via CheckInView below."""
    serializer_class = CheckInLogSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffReadOnly]

    def get_queryset(self):
        owning_id = _owning_organizer_id(self.request.user)
        qs = CheckInLog.objects.filter(guest__event__organizer_id=owning_id)
        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(guest__event_id=event_id)
        return qs


class GuestRSVPView(generics.RetrieveAPIView):
    """
    Public — no auth. GET /api/events/rsvp/<qr_token>/
    Used by the Next.js public RSVP page to show the guest their invite.
    """
    serializer_class = GuestRSVPSerializer
    permission_classes = [permissions.AllowAny]
    lookup_field = 'qr_token'
    lookup_url_kwarg = 'qr_token'
    queryset = Guest.objects.select_related('event', 'table')


class GuestConfirmView(APIView):
    """
    Public — no auth. POST /api/events/rsvp/<qr_token>/confirm/
    Guest confirms attendance from the link sent via WhatsApp.
    """
    permission_classes = [permissions.AllowAny]

    def post(self, request, qr_token):
        guest = get_object_or_404(Guest, qr_token=qr_token)
        if not guest.is_confirmed:
            guest.is_confirmed = True
            guest.confirmed_at = timezone.now()
            guest.save(update_fields=['is_confirmed', 'confirmed_at'])
        return Response(GuestRSVPSerializer(guest).data, status=status.HTTP_200_OK)


class CheckInView(APIView):
    """
    POST /api/events/check-in/
    Body: {"qr_token": "...", "companions_count": 2}
    Used by the Flutter gate-scanner app. Staff-only.

    Anti-double-checkin: the guest row is locked (select_for_update) for the
    duration of the transaction, so two devices scanning the same QR code at
    the same instant cannot both succeed — the second request will see
    is_checked_in=True after acquiring the lock and be rejected.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        owning_id = _owning_organizer_id(request.user)
        if owning_id is None:
            return Response(
                {"detail": "Only gate staff or the organizer can perform check-ins."},
                status=status.HTTP_403_FORBIDDEN,
            )

        serializer = QRScanSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        qr_token = serializer.validated_data['qr_token']
        companions_count = serializer.validated_data['companions_count']

        with transaction.atomic():
            try:
                guest = Guest.objects.select_for_update().get(qr_token=qr_token)
            except Guest.DoesNotExist:
                return Response({"detail": "Invalid QR code."}, status=status.HTTP_404_NOT_FOUND)

            # Staff/Organizer can only check in guests belonging to their own events.
            if guest.event.organizer_id != owning_id:
                return Response({"detail": "This guest belongs to a different event."},
                                 status=status.HTTP_403_FORBIDDEN)

            if guest.is_checked_in:
                return Response(
                    {"detail": "Ticket already used.", "guest": GuestSerializer(guest).data},
                    status=status.HTTP_409_CONFLICT,
                )

            if companions_count > guest.allowed_companions:
                return Response(
                    {"detail": f"Only {guest.allowed_companions} companions allowed."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            guest.is_checked_in = True
            guest.save(update_fields=['is_checked_in'])

            log = CheckInLog.objects.create(
                guest=guest,
                staff=request.user,
                companions_count=companions_count,
            )

        return Response(
            {
                "detail": "Checked in successfully.",
                "guest": GuestSerializer(guest).data,
                "checkin_log": CheckInLogSerializer(log).data,
            },
            status=status.HTTP_200_OK,
        )