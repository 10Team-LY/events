import logging
from datetime import timedelta
from django.db import transaction
from django.shortcuts import get_object_or_404
from django.utils import timezone
from django.utils.dateparse import parse_datetime
from rest_framework import viewsets, generics, permissions, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

logger = logging.getLogger(__name__)

from django.db.models import Q, Count, Min, Sum, Prefetch
from rest_framework.pagination import PageNumberPagination

from sync.mixins import MutationEnvelopeMixin
from sync.envelope import build_mutation_envelope, create_mutation_envelope_for_instances
from sync.idempotency import check_idempotency, record_idempotency
from sync.bulk import validate_bulk_ids
from sync.models import IdempotencyRecord, ChangeLog

from .models import (
    Venue, Event, Table, Guest, EventGuest, CheckInLog,
    EventStatus, RSVPStatus, RSVPSource, Task, StaffShift, EventStaff,
    AccessMode, EventHost, EventPass,
)
from .availability_service import check_venue_conflicts, find_next_available_slots, get_venues_availability
from .permissions import (
    IsOrganizerOrStaffReadOnly,
    IsSupervisorOrOrganizer,
    IsOrganizerOrStaffVenuePermission,
    IsOrganizerOrOwner,
    _owning_organizer_id,
)
from .serializers import (
    VenueSerializer, EventSerializer, TableSerializer, GuestSerializer,
    GuestRSVPSerializer, CheckInLogSerializer, QRScanSerializer,
    TaskSerializer, StaffShiftSerializer,
    EventHostSerializer, EventPassSerializer,
)


class StandardResultsSetPagination(PageNumberPagination):
    page_size = 20
    page_size_query_param = 'page_size'
    max_page_size = 100


class VenueViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    """
    CRUD API for Venues (Halls). Scoped by tenant schema.
    Owner/Organizer: Full CRUD.
    Staff: Read-only, restricted to venues of their assigned events.
    """
    serializer_class = VenueSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffVenuePermission]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        user = self.request.user
        if user.is_staff_role:
            qs = Venue.objects.filter(events__in=user.assigned_events.all()).distinct()
            events_filter = Q(events__in=user.assigned_events.all(), events__is_active=True)
        elif user.is_organizer_role or user.is_admin_role or user.is_owner_role:
            qs = Venue.objects.all()
            events_filter = Q(events__is_active=True)
        else:
            return Venue.objects.none()

        # Query filters
        is_active = self.request.query_params.get('is_active')
        if is_active is not None:
            if is_active.lower() in ('true', '1'):
                qs = qs.filter(is_active=True)
            elif is_active.lower() in ('false', '0'):
                qs = qs.filter(is_active=False)

        city = self.request.query_params.get('city')
        if city:
            qs = qs.filter(city__iexact=city)

        search = self.request.query_params.get('search')
        if search:
            from .text_utils import normalize_arabic_text
            normalized_search = normalize_arabic_text(search)
            qs = qs.filter(
                Q(name_normalized__icontains=normalized_search) |
                Q(name__icontains=search) |
                Q(address__icontains=search) |
                Q(city__icontains=search)
            )

        return qs.annotate(
            events_count=Count('events', filter=events_filter, distinct=True),
            events_total_count=Count('events', filter=events_filter, distinct=True),
            events_upcoming_count=Count(
                'events',
                filter=events_filter & Q(events__status=EventStatus.UPCOMING),
                distinct=True,
            ),
            events_live_count=Count(
                'events',
                filter=events_filter & Q(events__status=EventStatus.LIVE),
                distinct=True,
            ),
            events_next_date=Min(
                'events__date',
                filter=events_filter & Q(events__status=EventStatus.UPCOMING),
            ),
        ).order_by('name')

    @action(detail=False, methods=['get'], url_path='map')
    def map_layer(self, request):
        """
        Returns a GeoJSON FeatureCollection of the tenant's venues for MapLibre overlays.
        - Owner/organizer: all active venues of the tenant.
        - Staff: only active venues of their assigned events.
        - Optional bbox query param: `min_lng,min_lat,max_lng,max_lat`.
        """
        user = request.user
        if user.is_staff_role:
            qs = Venue.objects.filter(
                events__in=user.assigned_events.all(),
                is_active=True,
                latitude__isnull=False,
                longitude__isnull=False,
            ).distinct()
            events_filter = Q(events__in=user.assigned_events.all(), events__is_active=True)
        elif user.is_organizer_role or user.is_admin_role or user.is_owner_role:
            qs = Venue.objects.filter(
                is_active=True,
                latitude__isnull=False,
                longitude__isnull=False,
            )
            events_filter = Q(events__is_active=True)
        else:
            return Response({"type": "FeatureCollection", "features": []})

        bbox = request.query_params.get('bbox')
        if bbox:
            try:
                parts = [float(p.strip()) for p in bbox.split(',')]
                if len(parts) == 4:
                    min_lng, min_lat, max_lng, max_lat = parts
                    qs = qs.filter(
                        longitude__gte=min_lng,
                        longitude__lte=max_lng,
                        latitude__gte=min_lat,
                        latitude__lte=max_lat,
                    )
            except (ValueError, TypeError):
                pass

        venues = qs.annotate(
            events_total_count=Count('events', filter=events_filter, distinct=True),
            events_upcoming_count=Count(
                'events',
                filter=events_filter & Q(events__status=EventStatus.UPCOMING),
                distinct=True,
            ),
            events_live_count=Count(
                'events',
                filter=events_filter & Q(events__status=EventStatus.LIVE),
                distinct=True,
            ),
            events_next_date=Min(
                'events__date',
                filter=events_filter & Q(events__status=EventStatus.UPCOMING),
            ),
        ).order_by('name')

        features = []
        for venue in venues:
            if venue.latitude is None or venue.longitude is None:
                continue

            live_count = getattr(venue, 'events_live_count', 0) or 0
            upcoming_count = getattr(venue, 'events_upcoming_count', 0) or 0
            total_count = getattr(venue, 'events_total_count', 0) or 0
            next_date = getattr(venue, 'events_next_date', None)

            if live_count > 0:
                event_state = 'live'
            elif upcoming_count > 0:
                event_state = 'upcoming'
            else:
                event_state = 'none'

            features.append({
                "type": "Feature",
                "id": venue.id,
                "geometry": {
                    "type": "Point",
                    "coordinates": [float(venue.longitude), float(venue.latitude)],
                },
                "properties": {
                    "id": venue.id,
                    "name": venue.name,
                    "city": venue.city,
                    "address": venue.address,
                    "capacity": venue.capacity,
                    "is_active": venue.is_active,
                    "event_state": event_state,
                    "events_summary": {
                        "upcoming_count": upcoming_count,
                        "live_count": live_count,
                        "total_count": total_count,
                        "next_event_at": next_date.isoformat() if next_date else None,
                    },
                },
            })

        return Response({
            "type": "FeatureCollection",
            "features": features,
        }, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='resolve-map-link')
    def resolve_map_link(self, request):
        """
        Resolves a pasted Google Maps URL (short or long), verifies SSRF safety,
        and extracts coordinates and place info without calling paid Google APIs.
        """
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can resolve venue links."},
                status=status.HTTP_403_FORBIDDEN,
            )

        # Basic rate limiting (20 requests per minute per user)
        from django.core.cache import cache
        cache_key = f"resolve_map_link_{user.pk}"
        count = cache.get(cache_key, 0)
        if count >= 20:
            return Response(
                {"detail": "Too many requests. Please wait a minute before trying again."},
                status=status.HTTP_429_TOO_MANY_REQUESTS,
            )
        cache.set(cache_key, count + 1, timeout=60)

        url = request.data.get('url')
        if not url:
            return Response({"url": ["This field is required."]}, status=status.HTTP_400_BAD_REQUEST)

        from .maps import resolve_and_expand_map_link, SSRFSecurityException, UnresolvableMapLinkException
        try:
            result = resolve_and_expand_map_link(url)
            return Response(result, status=status.HTTP_200_OK)
        except (SSRFSecurityException, UnresolvableMapLinkException) as e:
            return Response(
                {"detail": str(e) or "Couldn't read this link. Drop the pin on the map instead."},
                status=status.HTTP_422_UNPROCESSABLE_ENTITY,
            )
        except Exception:
            return Response(
                {"detail": "Couldn't read this link. Drop the pin on the map instead."},
                status=status.HTTP_422_UNPROCESSABLE_ENTITY,
            )

    @action(detail=False, methods=['get'], url_path='availability')
    def availability(self, request):
        """
        GET /api/events/venues/availability/?venue_ids=&start=&end=&exclude_event=
        Evaluates availability across specified venue IDs for the given time range.
        Returns per venue: available (bool), conflicts (list), next_available_slots (up to 3).
        No N+1 queries.
        """
        venue_ids_param = request.query_params.get('venue_ids', '')
        start_param = request.query_params.get('start')
        end_param = request.query_params.get('end')
        exclude_event_param = request.query_params.get('exclude_event')

        if not start_param or not end_param:
            return Response(
                {"detail": "Both 'start' and 'end' query parameters are required in ISO format."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        start_clean = start_param.strip().replace(' ', '+')
        end_clean = end_param.strip().replace(' ', '+')

        from django.utils.dateparse import parse_datetime
        start = parse_datetime(start_clean)
        end = parse_datetime(end_clean)
        if not start or not end:
            return Response(
                {"detail": "Invalid datetime format for 'start' or 'end'. Use ISO 8601."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if timezone.is_naive(start):
            start = timezone.make_aware(start, timezone.get_current_timezone())
        if timezone.is_naive(end):
            end = timezone.make_aware(end, timezone.get_current_timezone())

        if end <= start:
            return Response(
                {"detail": "'end' datetime must be strictly after 'start'."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        venue_ids = []
        if venue_ids_param:
            for piece in venue_ids_param.split(','):
                try:
                    venue_ids.append(int(piece.strip()))
                except ValueError:
                    pass
        else:
            venue_ids = list(Venue.objects.filter(is_active=True).values_list('id', flat=True))

        exclude_event_id = None
        if exclude_event_param:
            try:
                exclude_event_id = int(exclude_event_param)
            except ValueError:
                pass

        results = get_venues_availability(
            venue_ids=venue_ids,
            start=start,
            end=end,
            exclude_event_id=exclude_event_id,
        )
        return Response(results, status=status.HTTP_200_OK)

    @action(detail=True, methods=['get'], url_path='schedule')
    def schedule(self, request, pk=None):
        """
        GET /api/events/venues/{id}/schedule/?page=1
        Returns upcoming and live bookings for this venue, paginated.
        """
        venue = self.get_object()
        events = (
            venue.events.filter(status__in=[EventStatus.UPCOMING, EventStatus.LIVE], is_active=True)
            .order_by('date')
            .values('id', 'title', 'date', 'ends_at', 'status')
        )
        page = self.paginate_queryset(events)
        if page is not None:
            formatted = [
                {
                    'id': ev['id'],
                    'title': ev['title'],
                    'starts_at': ev['date'].isoformat(),
                    'ends_at': ev['ends_at'].isoformat() if ev['ends_at'] else None,
                    'status': ev['status'],
                }
                for ev in page
            ]
            return self.get_paginated_response(formatted)

        formatted = [
            {
                'id': ev['id'],
                'title': ev['title'],
                'starts_at': ev['date'].isoformat(),
                'ends_at': ev['ends_at'].isoformat() if ev['ends_at'] else None,
                'status': ev['status'],
            }
            for ev in events
        ]
        return Response(formatted, status=status.HTTP_200_OK)

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        if instance.events.exists():
            return Response(
                {
                    "detail": "Cannot delete venue because it is associated with one or more events. Archive it instead.",
                    "code": "venue_in_use",
                    "events_count": instance.events.count(),
                },
                status=status.HTTP_409_CONFLICT,
            )
        return super().destroy(request, *args, **kwargs)

    @action(detail=False, methods=['post'], url_path='bulk-delete')
    def bulk_delete(self, request):
        """
        Bulk deletes multiple venues within the active tenant schema.
        Venues linked to events are protected and reported in 'failed'.
        Unconstrained venues are deleted in a single transaction.
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        venues = list(Venue.objects.filter(id__in=clean_ids))
        if not venues:
            return Response({
                "deleted_count": 0,
                "deleted_ids": [],
                "failed": [],
            }, status=status.HTTP_200_OK)

        # Check which venues are linked to events
        venues_with_events = set(
            Venue.objects.filter(id__in=clean_ids, events__isnull=False).values_list('id', flat=True)
        )

        deletable_venues = []
        failed = []

        for v in venues:
            if v.id in venues_with_events:
                failed.append({
                    "id": v.id,
                    "name": v.name,
                    "code": "venue_in_use",
                    "reason": "Cannot delete venue because it is linked to events. Archive it instead.",
                })
            else:
                deletable_venues.append(v)

        deleted_ids = []
        if deletable_venues:
            deletable_ids = [v.id for v in deletable_venues]
            with transaction.atomic():
                Venue.objects.filter(id__in=deletable_ids).delete()
                try:
                    from sync.service import record_changes_bulk
                    record_changes_bulk([
                        {
                            'entity': 'venues',
                            'object_id': vid,
                            'op': 'delete',
                            'version': 1,
                        }
                        for vid in deletable_ids
                    ])
                except Exception:
                    pass
            deleted_ids = deletable_ids

        resp_data = {
            "deleted_count": len(deleted_ids),
            "deleted_ids": deleted_ids,
            "failed_count": len(failed),
            "failed": failed,
        }

        try:
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            envelope = build_mutation_envelope(
                data=resp_data,
                changes={},
                deleted={'venues': deleted_ids},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-archive')
    def bulk_archive(self, request):
        """
        Bulk updates the active/archived status of multiple venues in one request.
        Body: { "ids": [1, 2, 3], "is_active": false | true }
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        is_active = request.data.get('is_active')
        if is_active is None:
            return Response({"is_active": ["This field is required (boolean)."]}, status=status.HTTP_400_BAD_REQUEST)
        is_active = bool(is_active)

        venues = list(Venue.objects.filter(id__in=clean_ids))
        if not venues:
            return Response({"updated_count": 0, "updated_ids": []}, status=status.HTTP_200_OK)

        updated_ids = [v.id for v in venues]
        with transaction.atomic():
            for v in venues:
                v.is_active = is_active
                v.version = (v.version or 1) + 1
                v.save(update_fields=['is_active', 'version', 'updated_at'])

            try:
                from sync.service import record_changes_bulk
                record_changes_bulk([
                    {
                        'entity': 'venues',
                        'object_id': v.id,
                        'op': 'upsert',
                        'version': v.version,
                    }
                    for v in venues
                ])
            except Exception:
                pass

        resp_data = {
            "updated_count": len(updated_ids),
            "updated_ids": updated_ids,
            "is_active": is_active,
        }

        try:
            from sync.serializers import SyncRegistry
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            serialized_venues = SyncRegistry.serialize_instances('venues', venues, user=request.user)
            envelope = build_mutation_envelope(
                data=resp_data,
                changes={'venues': serialized_venues},
                deleted={},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)


class EventViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    serializer_class = EventSerializer
    permission_classes = [permissions.IsAuthenticated, IsSupervisorOrOrganizer]
    pagination_class = StandardResultsSetPagination

    def get_permissions(self):
        if self.action in ['my_assignment_seen', 'my_assignment_decline', 'my_assignment_accept']:
            return [permissions.IsAuthenticated()]
        return super().get_permissions()

    def get_queryset(self):
        user = self.request.user
        if user.is_staff_role:
            if getattr(user, 'default_role', '') == 'supervisor':
                qs = Event.objects.filter(
                    Q(created_by=user) | Q(supervisors=user) | Q(assigned_staff=user)
                ).distinct()
            else:
                qs = user.assigned_events.exclude(status=EventStatus.DRAFT)
        elif user.is_organizer_role or user.is_admin_role or user.is_owner_role:
            owning_id = _owning_organizer_id(user)
            qs = Event.objects.filter(organizer_id=owning_id)
        else:
            return Event.objects.none()

        qs = qs.select_related('venue').prefetch_related(
            Prefetch('passes', queryset=EventPass.objects.order_by('id'), to_attr='prefetched_passes')
        )

        venue_id = self.request.query_params.get('venue')
        if venue_id:
            qs = qs.filter(venue_id=venue_id)

        status_param = self.request.query_params.get('status')
        if status_param:
            qs = qs.filter(status=status_param)

        is_active = self.request.query_params.get('is_active')
        if is_active is not None:
            if is_active.lower() in ('true', '1'):
                qs = qs.filter(is_active=True)
            elif is_active.lower() in ('false', '0'):
                qs = qs.filter(is_active=False)

        starts_after = self.request.query_params.get('starts_after')
        if starts_after:
            try:
                from django.utils.dateparse import parse_datetime
                dt_after = parse_datetime(starts_after)
                if dt_after:
                    qs = qs.filter(date__gte=dt_after)
            except Exception:
                pass

        starts_before = self.request.query_params.get('starts_before')
        if starts_before:
            try:
                from django.utils.dateparse import parse_datetime
                dt_before = parse_datetime(starts_before)
                if dt_before:
                    qs = qs.filter(date__lte=dt_before)
            except Exception:
                pass

        search = self.request.query_params.get('search')
        if search:
            search = search.strip()
            from .text_utils import normalize_arabic_text
            search_norm = normalize_arabic_text(search)
            qs = qs.filter(
                Q(title__icontains=search) |
                Q(venue_name__icontains=search) |
                Q(venue__name_normalized__icontains=search_norm)
            )

        ordering = self.request.query_params.get('ordering')
        allowed_orderings = ['date', '-date', 'created_at', '-created_at', 'title', '-title']
        if ordering in allowed_orderings:
            qs = qs.order_by(ordering)
        elif not ordering:
            if status_param == 'finished':
                qs = qs.order_by('-date')
            else:
                qs = qs.order_by('date')
        else:
            qs = qs.order_by('date')

        return qs.annotate(
            annotated_guest_count=Count('guests', distinct=True),
            annotated_confirmed_count=Count('guests', filter=Q(guests__rsvp_status=RSVPStatus.CONFIRMED), distinct=True),
            annotated_declined_count=Count('guests', filter=Q(guests__rsvp_status=RSVPStatus.DECLINED), distinct=True),
            annotated_pending_count=Count('guests', filter=Q(guests__rsvp_status=RSVPStatus.PENDING), distinct=True),
            annotated_checked_in_count=Count('guests', filter=Q(guests__is_checked_in=True), distinct=True),
            annotated_allowed_companions=Sum('guests__allowed_companions'),
            annotated_confirmed_companions=Sum('guests__confirmed_companions', filter=Q(guests__rsvp_status=RSVPStatus.CONFIRMED)),
        )

    def perform_create(self, serializer):
        user = self.request.user
        owning_id = _owning_organizer_id(user)
        instance = serializer.save(organizer_id=owning_id, created_by=user)
        if getattr(user, 'default_role', '') == 'supervisor':
            instance.supervisors.add(user)
            from .models import EventStaff
            from .capabilities import ROLE_PRESETS
            EventStaff.objects.get_or_create(
                event=instance,
                staff=user,
                defaults={
                    'role': 'supervisor',
                    'capabilities': ROLE_PRESETS['supervisor'],
                    'instructions': 'Event creator and supervisor',
                }
            )

    def perform_update(self, serializer):
        instance = serializer.instance
        date_changed = 'date' in serializer.validated_data and serializer.validated_data['date'] != instance.date
        ends_changed = 'ends_at' in serializer.validated_data and serializer.validated_data['ends_at'] != instance.ends_at
        venue_changed = 'venue' in serializer.validated_data and serializer.validated_data['venue'] != instance.venue

        if (date_changed or ends_changed or venue_changed):
            if instance.guests.exists():
                serializer.save(details_changed_after_invite=True)
            else:
                serializer.save()
            try:
                from notifications.services import notify
                assigned_staff = list(instance.assigned_staff.all())
                if assigned_staff:
                    notify('event_updated', assigned_staff, {'event_id': instance.id, 'event_title': instance.title}, event=instance)
            except Exception:
                pass
        else:
            serializer.save()

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        # Drafts can be hard deleted even if they have guests or staff assignments
        if instance.status == EventStatus.DRAFT:
            return super().destroy(request, *args, **kwargs)

        guest_count = instance.guests.count()
        if guest_count > 0:
            return Response(
                {
                    "code": "event_has_guests",
                    "detail": "Cannot delete event because guests have already been invited. Cancel the event instead.",
                    "guests_count": guest_count,
                },
                status=status.HTTP_409_CONFLICT,
            )
        return super().destroy(request, *args, **kwargs)

    @action(detail=False, methods=['post'], url_path='wizard-submit')
    def wizard_submit(self, request):
        """
        POST /api/events/events/wizard-submit/
        Single atomic endpoint for the local-only event creation wizard.
        Executes event creation, staff assignments, guest imports, table setups,
        and seating inside a single atomic database transaction.
        Returns the standard single-trip mutation envelope { data, changes, deleted, cursor }.
        """
        from .wizard_serializers import WizardSubmitPayloadSerializer
        from sync.idempotency import get_idempotency_key, check_idempotency
        from sync.models import IdempotencyRecord
        from sync.envelope import build_mutation_envelope
        from sync.service import record_changes_bulk
        from sync.serializers import SyncRegistry
        from sync.models import ChangeLog
        from accounts.models import User
        from guests.models import Guest as DirectoryGuest
        from .models import EventStaff, Table, EventGuest, RSVPStatus
        from .availability_service import check_venue_conflicts, find_next_available_slots
        from rest_framework.utils.encoders import JSONEncoder
        import uuid
        import json

        # 1. Idempotency check
        cached_response = check_idempotency(request)
        if cached_response:
            return cached_response

        serializer = WizardSubmitPayloadSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        validated_data = serializer.validated_data

        draft_id = validated_data['draft_id']
        existing_record = IdempotencyRecord.objects.filter(key=draft_id).first()
        if existing_record:
            return Response(existing_record.response_data, status=existing_record.response_status)

        event_data = validated_data['event']
        staff_data = validated_data.get('staff', [])
        guests_data = validated_data.get('guests', [])
        tables_data = validated_data.get('tables', [])
        publish = validated_data.get('publish', False)

        # Pre-validate table capacities in memory before any DB writes
        table_caps = {str(t['table_number']): t.get('capacity', 10) for t in tables_data}
        table_allocations = {str(t['table_number']): 0 for t in tables_data}
        for g_item in guests_data:
            t_num = g_item.get('table_number')
            if t_num is not None:
                str_t_num = str(t_num)
                party = 1 + g_item.get('allowed_companions', 0)
                cap = table_caps.get(str_t_num)
                if cap is not None:
                    table_allocations[str_t_num] = table_allocations.get(str_t_num, 0) + party
                    if table_allocations[str_t_num] > cap:
                        return Response(
                            {
                                'tables': [
                                    f"Table '{str_t_num}' exceeds capacity ({cap})."
                                ]
                            },
                            status=status.HTTP_400_BAD_REQUEST,
                        )

        venue_id = event_data['venue_id']
        start_time = event_data['date']
        end_time = event_data['ends_at']

        user = request.user
        owning_id = _owning_organizer_id(user)

        with transaction.atomic():
            # 2. Lock venue and authoritative conflict prevention
            venue = Venue.objects.select_for_update().filter(id=venue_id).first()
            if not venue:
                return Response(
                    {'venue': ['The selected venue was not found.']},
                    status=status.HTTP_404_NOT_FOUND,
                )

            conflicts = check_venue_conflicts(venue.id, start_time, end_time)
            if conflicts:
                duration = end_time - start_time
                next_slots = find_next_available_slots(venue.id, duration, start_time, limit=3)
                return Response(
                    {
                        'code': 'venue_conflict',
                        'detail': f"Venue '{venue.name}' is already booked during this time window.",
                        'conflicts': [
                            {
                                'event_id': c.id,
                                'event_title': c.title,
                                'starts_at': c.date.isoformat(),
                                'ends_at': c.ends_at.isoformat() if c.ends_at else None,
                            }
                            for c in conflicts
                        ],
                        'next_available_slots': [
                            {
                                'starts_at': s['starts_at'].isoformat(),
                                'ends_at': s['ends_at'].isoformat(),
                            }
                            for s in next_slots
                        ],
                    },
                    status=status.HTTP_409_CONFLICT,
                )

            # 3. Create Event
            now = timezone.now()
            event = Event.objects.create(
                organizer_id=owning_id,
                created_by=user,
                title=event_data['title'],
                description=event_data.get('description', ''),
                venue=venue,
                venue_name=venue.name,
                venue_address=venue.address or '',
                date=start_time,
                ends_at=end_time,
                expected_guests=event_data.get('expected_guests', 0),
                access_mode=event_data.get('access_mode', AccessMode.PERSONAL_INVITES),
                invitation_config=event_data.get('invitation_config') or {},
                status=EventStatus.UPCOMING,
                published_at=now if publish else None,
                wizard_step=5,
                version=1,
            )

            upserted_instances = [event]

            # 4. Tables setup
            table_map = {}
            table_occupancy = {}
            for t_item in tables_data:
                table_num = str(t_item['table_number'])
                t_obj = Table.objects.create(
                    event=event,
                    table_number=table_num,
                    name=t_item.get('name') or f"Table {table_num}",
                    capacity=t_item.get('capacity', 10),
                    shape=t_item.get('shape', 'round'),
                    zone=t_item.get('zone', ''),
                    pos_x=t_item.get('pos_x'),
                    pos_y=t_item.get('pos_y'),
                    version=1,
                )
                table_map[table_num] = t_obj
                table_occupancy[table_num] = 0
                upserted_instances.append(t_obj)

            # 5. Staff assignments
            assigned_staff_instances = []
            for s_item in staff_data:
                staff_user = User.objects.filter(
                    id=s_item['staff_id'],
                    role=User.Role.STAFF,
                    is_active=True,
                ).first()
                if not staff_user:
                    continue

                es = EventStaff.objects.create(
                    event=event,
                    staff=staff_user,
                    role=s_item.get('role', 'gate_scanner'),
                    capabilities=s_item.get('capabilities', []),
                    gate_name=s_item.get('gate_name', ''),
                    shift_start=s_item.get('shift_start'),
                    shift_end=s_item.get('shift_end'),
                    instructions=s_item.get('instructions', ''),
                    response_status='accepted',
                    accepted_at=now,
                    version=1,
                )
                assigned_staff_instances.append(es)
                upserted_instances.append(es)
                upserted_instances.append(staff_user)

            # 6. Guests & Seating setup
            event_guest_instances = []
            for g_item in guests_data:
                phone = g_item['snapshot_phone']
                name = g_item['snapshot_name']
                allowed_comp = g_item.get('allowed_companions', 0)
                table_num = g_item.get('table_number')
                seat_locked = g_item.get('seat_locked', False)
                assigned_table = table_map.get(str(table_num)) if table_num else None

                dir_guest = None
                if g_item.get('guest_id'):
                    dir_guest = DirectoryGuest.objects.filter(id=g_item['guest_id']).first()
                if not dir_guest:
                    dir_guest = DirectoryGuest.objects.filter(phone=phone).first()

                if dir_guest:
                    if not dir_guest.is_active:
                        dir_guest.is_active = True
                        dir_guest.save(update_fields=['is_active', 'updated_at'])
                        upserted_instances.append(dir_guest)
                else:
                    dir_guest = DirectoryGuest.objects.create(
                        name=name,
                        phone=phone,
                        created_by=user,
                        is_active=True,
                    )
                    upserted_instances.append(dir_guest)

                party_seats = 1 + allowed_comp
                if assigned_table:
                    curr_occ = table_occupancy.get(assigned_table.table_number, 0)
                    if curr_occ + party_seats > assigned_table.capacity:
                        transaction.set_rollback(True)
                        return Response(
                            {
                                'tables': [
                                    f"Table '{assigned_table.table_number}' exceeds capacity ({assigned_table.capacity})."
                                ]
                            },
                            status=status.HTTP_400_BAD_REQUEST,
                        )
                    table_occupancy[assigned_table.table_number] = curr_occ + party_seats

                eg = EventGuest.objects.create(
                    event=event,
                    guest=dir_guest,
                    snapshot_name=name,
                    snapshot_phone=phone,
                    allowed_companions=allowed_comp,
                    do_not_message=bool(getattr(dir_guest, 'do_not_message', False)),
                    opted_out_at=getattr(dir_guest, 'opted_out_at', None),
                    table=assigned_table,
                    seat_locked=seat_locked,
                    qr_token=uuid.uuid4(),
                    rsvp_token=uuid.uuid4(),
                    source='wizard',
                    rsvp_status=RSVPStatus.PENDING,
                    version=1,
                )
                event_guest_instances.append(eg)
                upserted_instances.append(eg)

            # 6b. Event Hosts & Passes (for event_pass mode)
            if event.access_mode == AccessMode.EVENT_PASS:
                hosts_data = validated_data.get('hosts') or []
                pass_cfg = validated_data.get('pass_config') or {}
                created_hosts = []
                for h_item in hosts_data:
                    h_obj = EventHost.objects.create(
                        event=event,
                        name=h_item['name'],
                        phone=h_item['phone'],
                        notes=h_item.get('notes', ''),
                        version=1,
                    )
                    created_hosts.append(h_obj)
                    upserted_instances.append(h_obj)

                quota_val = pass_cfg.get('quota')
                if quota_val is None:
                    quota_val = event.expected_guests or (venue.capacity if venue else None)
                valid_from = pass_cfg.get('valid_from')
                valid_until = pass_cfg.get('valid_until')
                separate = bool(pass_cfg.get('separate_per_host')) and len(created_hosts) > 0

                if separate:
                    per_host_quota = (
                        max(1, quota_val // len(created_hosts))
                        if quota_val
                        else None
                    )
                    for h_obj in created_hosts:
                        p_obj = EventPass.objects.create(
                            event=event,
                            host=h_obj,
                            label=h_obj.name,
                            quota=per_host_quota,
                            valid_from=valid_from,
                            valid_until=valid_until,
                            version=1,
                        )
                        upserted_instances.append(p_obj)
                else:
                    p_obj = EventPass.objects.create(
                        event=event,
                        host=created_hosts[0] if len(created_hosts) == 1 else None,
                        label=pass_cfg.get('label') or event.title,
                        quota=quota_val,
                        valid_from=valid_from,
                        valid_until=valid_until,
                        version=1,
                    )
                    upserted_instances.append(p_obj)

            # 7. Record changelog entries bulk
            changelog_entries = []
            changes_by_entity = {}
            for inst in upserted_instances:
                entity_name = SyncRegistry.get_entity_name(inst)
                if not entity_name:
                    continue
                changelog_entries.append({
                    'entity': entity_name,
                    'object_id': inst.id,
                    'op': ChangeLog.Operation.UPSERT,
                    'version': getattr(inst, 'version', 1),
                })
                if entity_name not in changes_by_entity:
                    changes_by_entity[entity_name] = []
                changes_by_entity[entity_name].append(inst)

            record_changes_bulk(changelog_entries)

            serialized_changes = {}
            for entity_name, instances in changes_by_entity.items():
                serialized_changes[entity_name] = SyncRegistry.serialize_instances(
                    entity_name, instances, user=request.user
                )

            response_data = build_mutation_envelope(
                data=EventSerializer(event).data,
                changes=serialized_changes,
                deleted={},
            )

            # 8. Record idempotency record directly in the transaction
            keys_to_record = {draft_id}
            hdr_key = get_idempotency_key(request)
            if hdr_key:
                keys_to_record.add(hdr_key)

            json_safe_data = json.loads(json.dumps(response_data, cls=JSONEncoder))
            for k in keys_to_record:
                try:
                    IdempotencyRecord.objects.update_or_create(
                        key=k,
                        defaults={
                            'endpoint': request.path,
                            'request_hash': '',
                            'response_status': status.HTTP_201_CREATED,
                            'response_data': json_safe_data,
                        },
                    )
                except Exception as exc:
                    logger.warning("Failed to store idempotency record for %s: %s", k, exc)

            # 9. Post-commit notifications
            if publish and assigned_staff_instances:
                def on_commit_notify():
                    try:
                        from notifications.services import notify
                        now_time = timezone.now()
                        for es in assigned_staff_instances:
                            if es.staff and es.staff.is_active:
                                notify(
                                    'event_assigned',
                                    recipients=es.staff,
                                    params={
                                        'event_id': event.id,
                                        'event_title': event.title,
                                        'gate_name': es.gate_name or 'Main Gate',
                                        'role': es.role,
                                        'shift_start': es.shift_start.isoformat() if es.shift_start else None,
                                        'shift_end': es.shift_end.isoformat() if es.shift_end else None,
                                        'venue_name': event.effective_venue_name,
                                    },
                                    event=event,
                                )
                                es.notified_at = now_time
                                es.save(update_fields=['notified_at'])
                    except Exception as e:
                        logger.warning("[WIZARD_SUBMIT_NOTIFY_ERROR] %s", e)

                transaction.on_commit(on_commit_notify)

            return Response(response_data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=['post'], url_path='publish')
    def publish(self, request, pk=None):
        """
        POST /api/events/events/{id}/publish/
        Authoritatively validates required fields, start in future, and venue availability,
        then transitions status to upcoming and stamps published_at.
        Returns the standard mutation envelope plus non-blocking warnings.
        """
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can publish events."},
                status=status.HTTP_403_FORBIDDEN,
            )
        event = self.get_object()

        # 1. Title validation
        if not event.title or not event.title.strip():
            return Response(
                {"title": ["Title is required to publish an event."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # 2. Start date in future (5 min clock drift buffer)
        now = timezone.now()
        if event.date < now - timedelta(minutes=5):
            return Response(
                {"date": ["Event start date and time must be in the future to publish."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # 3. Ensure ends_at exists and is after date
        if not event.ends_at or event.ends_at <= event.date:
            event.ends_at = event.date + timedelta(hours=4)

        # 4. Venue required for publishing
        if not event.venue and not event.venue_name:
            return Response(
                {"venue": ["A venue is required to publish an event."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # 5. Authoritative venue availability check under concurrency lock
        if event.venue:
            with transaction.atomic():
                locked_venue = Venue.objects.select_for_update().get(id=event.venue_id)
                conflicts = check_venue_conflicts(
                    venue_id=locked_venue.id,
                    start=event.date,
                    end=event.ends_at,
                    exclude_event_id=event.id,
                )
                if conflicts:
                    first_conflict = conflicts[0]
                    duration = event.ends_at - event.date
                    next_slots = find_next_available_slots(
                        venue_id=locked_venue.id,
                        duration=duration,
                        preferred_start=event.date,
                        limit=3,
                        exclude_event_id=event.id,
                    )
                    return Response(
                        {
                            "code": "venue_conflict",
                            "detail": f"Venue '{locked_venue.name}' is already booked for another event during this time window.",
                            "conflicting_event": {
                                "id": first_conflict.id,
                                "title": first_conflict.title,
                                "starts_at": first_conflict.date.isoformat(),
                                "ends_at": first_conflict.ends_at.isoformat() if first_conflict.ends_at else None,
                            },
                            "next_available_slots": [
                                {
                                    "starts_at": s['starts_at'].isoformat(),
                                    "ends_at": s['ends_at'].isoformat(),
                                }
                                for s in next_slots
                            ],
                        },
                        status=status.HTTP_409_CONFLICT,
                    )

                event.status = EventStatus.UPCOMING
                event.published_at = timezone.now()
                event.version = (event.version or 1) + 1
                event.save(update_fields=['status', 'published_at', 'ends_at', 'version', 'updated_at'])
        else:
            event.status = EventStatus.UPCOMING
            event.published_at = timezone.now()
            event.version = (event.version or 1) + 1
            event.save(update_fields=['status', 'published_at', 'ends_at', 'version', 'updated_at'])

        # Create default EventPass for event_pass events on publish if none exists
        created_passes = []
        if event.access_mode == AccessMode.EVENT_PASS:
            with transaction.atomic():
                if not event.passes.exists():
                    default_quota = event.expected_guests or (
                        event.venue.capacity if event.venue and event.venue.capacity else None
                    )
                    default_pass = EventPass.objects.create(
                        event=event,
                        label=event.title,
                        quota=default_quota,
                        valid_from=event.date - timedelta(hours=3),
                        valid_until=(event.ends_at or (event.date + timedelta(hours=4))) + timedelta(hours=3),
                        version=1,
                    )
                    created_passes.append(default_pass)

        # Compute non-blocking warnings
        warnings = []
        if event.access_mode != AccessMode.EVENT_PASS:
            unseated_count = event.guests.filter(table__isnull=True).exclude(rsvp_status='declined').count()
            if unseated_count > 0:
                warnings.append({
                    "code": "unseated_guests",
                    "count": unseated_count,
                    "message": f"{unseated_count} guests are not yet seated.",
                })

        staff_count = event.assigned_staff.count()
        if staff_count == 0:
            warnings.append({
                "code": "no_staff",
                "message": "No staff members are assigned to this event.",
            })

        # Venue without map coordinates or location link
        has_venue_location = False
        if event.venue:
            lat = event.venue.latitude
            lng = event.venue.longitude
            has_coords = (
                lat is not None
                and lng is not None
                and not (float(lat) == 0.0 and float(lng) == 0.0)
            )
            has_url = bool((event.venue.maps_url or '').strip())
            has_venue_location = has_coords or has_url
        if not has_venue_location:
            warnings.append({
                "code": "venue_no_location",
                "message": "Selected venue has no map coordinates or location link.",
            })

        if event.venue and event.venue.capacity:
            if event.access_mode == AccessMode.EVENT_PASS:
                total_quota = event.passes.aggregate(q=Sum('quota'))['q'] or event.expected_guests or 0
                if total_quota > event.venue.capacity:
                    warnings.append({
                        "code": "over_capacity",
                        "venue_capacity": event.venue.capacity,
                        "quota_total": total_quota,
                        "message": f"Pass quota ({total_quota}) exceeds venue capacity ({event.venue.capacity}).",
                    })
            else:
                total_people = (event.guests.count() or 0) + (
                    event.guests.aggregate(c=Sum('allowed_companions'))['c'] or 0
                )
                if total_people > event.venue.capacity:
                    warnings.append({
                        "code": "over_capacity",
                        "venue_capacity": event.venue.capacity,
                        "total_people": total_people,
                        "message": f"Total expected guests ({total_people}) exceeds venue capacity ({event.venue.capacity}).",
                    })

        # Notify assigned staff on publish
        updated_assignments = []
        try:
            from notifications.services import notify
            assignments = list(event.event_staff_assignments.select_related('staff'))
            now_time = timezone.now()
            for es in assignments:
                if es.staff and es.staff.is_active and es.response_status == 'accepted':
                    notify(
                        'event_assigned',
                        recipients=es.staff,
                        params={
                            'event_id': event.id,
                            'event_title': event.title,
                            'gate_name': es.gate_name or 'Main Gate',
                            'role': es.role,
                            'shift_start': es.shift_start.isoformat() if es.shift_start else None,
                            'shift_end': es.shift_end.isoformat() if es.shift_end else None,
                            'venue_name': event.effective_venue_name,
                        },
                        event=event,
                    )
                    es.notified_at = now_time
                    es.version = (es.version or 1) + 1
                    es.save(update_fields=['notified_at', 'version', 'updated_at'])
                    updated_assignments.append(es)
        except Exception as e:
            logger.warning("[EVENT_PUBLISH_NOTIFY_ERROR] %s", e)

        envelope = create_mutation_envelope_for_instances(
            data=EventSerializer(event).data,
            upserted_instances=[event] + created_passes + updated_assignments,
            user=request.user,
        )
        envelope['warnings'] = warnings
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='cancel')
    def cancel(self, request, pk=None):
        """Cancel an event with an optional reason."""
        user = request.user
        event = self.get_object()
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or (user.is_staff_role and event.is_supervised_by(user))):
            return Response(
                {"detail": "Only organizers, owners, or event supervisors can cancel events."},
                status=status.HTTP_403_FORBIDDEN,
            )
        reason = (request.data.get('reason') or '').strip()
        with transaction.atomic():
            event.status = EventStatus.CANCELLED
            event.cancelled_at = timezone.now()
            event.cancel_reason = reason
            event.version = (event.version or 1) + 1
            event.save(update_fields=['status', 'cancelled_at', 'cancel_reason', 'version', 'updated_at'])

            from invitations.messaging_service import cancel_active_campaigns_for_event
            cancelled_guests = cancel_active_campaigns_for_event(event, user=request.user)

        try:
            from notifications.services import notify
            assigned_staff = list(event.assigned_staff.all())
            if assigned_staff:
                notify('event_cancelled', assigned_staff, {'event_id': event.id, 'event_title': event.title, 'reason': reason}, event=event)
        except Exception:
            pass

        envelope = create_mutation_envelope_for_instances(
            data=EventSerializer(event).data,
            upserted_instances=[event] + cancelled_guests,
            user=request.user,
        )
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='duplicate')
    def duplicate(self, request, pk=None):
        """Duplicate an event without its guests."""
        user = request.user
        event = self.get_object()
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or (user.is_staff_role and event.is_supervised_by(user))):
            return Response(
                {"detail": "Only organizers, owners, or event supervisors can duplicate events."},
                status=status.HTTP_403_FORBIDDEN,
            )
        owning_id = _owning_organizer_id(request.user)
        new_event = Event.objects.create(
            organizer_id=owning_id,
            created_by=request.user,
            title=f"{event.title} (copy)",
            description=event.description,
            date=event.date + timezone.timedelta(days=7),
            ends_at=event.ends_at + timezone.timedelta(days=7) if event.ends_at else None,
            venue=event.venue,
            venue_name=event.venue_name,
            venue_address=event.venue_address,
            status=EventStatus.UPCOMING,
            expected_guests=event.expected_guests,
        )
        if getattr(request.user, 'default_role', '') == 'supervisor':
            new_event.supervisors.add(request.user)
            from .models import EventStaff
            from .capabilities import ROLE_PRESETS
            EventStaff.objects.get_or_create(
                event=new_event,
                staff=request.user,
                defaults={
                    'role': 'supervisor',
                    'capabilities': ROLE_PRESETS['supervisor'],
                    'instructions': 'Event supervisor',
                }
            )
        envelope = create_mutation_envelope_for_instances(
            data=EventSerializer(new_event).data,
            upserted_instances=[new_event],
            user=request.user,
        )
        return Response(envelope, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=['get'], url_path='staff-suggestions')
    def staff_suggestions(self, request, pk=None):
        """
        GET /api/events/events/{id}/staff-suggestions/
        Proposes assignments for active staff members using default roles,
        distributes gate scanners across venue gates round-robin,
        detects double-booking conflicts, and supplies reasons.
        """
        user = request.user
        event = self.get_object()
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or (user.is_staff_role and event.is_supervised_by(user))):
            return Response(
                {"detail": "Only organizers, owners, or event supervisors can view staff suggestions."},
                status=status.HTTP_403_FORBIDDEN,
            )
        from .staff_service import get_staff_suggestions_for_event
        suggestions = get_staff_suggestions_for_event(event)
        return Response(suggestions, status=status.HTTP_200_OK)

    @action(detail=True, methods=['put', 'post'], url_path='staff')
    def update_staff(self, request, pk=None):
        """
        PUT /api/events/events/{id}/staff/
        Atomically replaces staff assignments for the event from a list of
        { staff_id, role, capabilities, gate_name, shift_start, shift_end, instructions }.
        Returns the standard mutation envelope plus conflict warnings.
        """
        user = request.user
        event = self.get_object()
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or (user.is_staff_role and event.is_supervised_by(user))):
            return Response(
                {"detail": "Only organizers, owners, or event supervisors can manage staff assignments."},
                status=status.HTTP_403_FORBIDDEN,
            )
        raw_items = request.data
        if isinstance(raw_items, dict):
            raw_items = raw_items.get('staff_items', raw_items.get('staff', []))
        if not isinstance(raw_items, list):
            return Response(
                {"detail": "Expected a list of staff assignment items."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Anti-escalation check: supervisors cannot assign the supervisor role or grant admin capabilities
        if user.is_staff_role and getattr(user, 'default_role', '') == 'supervisor':
            for item in raw_items:
                if isinstance(item, dict):
                    assigned_role = item.get('role', '')
                    caps = item.get('capabilities', [])
                    if assigned_role == 'supervisor':
                        return Response(
                            {"detail": "Supervisors cannot assign the supervisor role to other staff.", "code": "cannot_assign_supervisor"},
                            status=status.HTTP_403_FORBIDDEN,
                        )
                    if 'create_events' in caps or 'manage_event_staff' in caps:
                        return Response(
                            {"detail": "Supervisors cannot escalate administrative permissions.", "code": "escalation_blocked"},
                            status=status.HTTP_403_FORBIDDEN,
                        )

        from .staff_service import replace_event_staff_atomically
        new_assignments, replaced_assignments, deleted_es_ids, affected_staff, warnings = replace_event_staff_atomically(
            event, raw_items, request.user
        )

        try:
            from notifications.services import notify
            if event.status != EventStatus.DRAFT:
                now_time = timezone.now()
                for a in new_assignments:
                    if getattr(a, 'staff', None) and a.staff.is_active and a.response_status == 'accepted':
                        notify(
                            'event_assigned',
                            recipients=a.staff,
                            params={
                                'event_id': event.id,
                                'event_title': event.title,
                                'gate_name': a.gate_name or 'Main Gate',
                                'role': a.role,
                                'shift_start': a.shift_start.isoformat() if a.shift_start else None,
                                'shift_end': a.shift_end.isoformat() if a.shift_end else None,
                                'venue_name': event.effective_venue_name,
                            },
                            event=event,
                        )
                        a.notified_at = now_time
                        a.save(update_fields=['notified_at'])
        except Exception:
            pass

        event_data = EventSerializer(event).data
        envelope = create_mutation_envelope_for_instances(
            data=event_data,
            upserted_instances=[event] + list(new_assignments) + list(replaced_assignments) + (affected_staff or []),
            deleted_entities={'event_staff': deleted_es_ids} if deleted_es_ids else None,
            user=request.user,
        )
        envelope['warnings'] = warnings
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='assign-staff')
    def assign_staff(self, request, pk=None):
        """Assign staff user(s) to this event."""
        user = request.user
        event = self.get_object()
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or (user.is_staff_role and event.is_supervised_by(user))):
            return Response(
                {"detail": "Only organizers, owners, or event supervisors can assign staff to events."},
                status=status.HTTP_403_FORBIDDEN,
            )

        staff_ids = request.data.get('staff_ids')
        single_staff_id = request.data.get('staff_id')
        if single_staff_id:
            staff_ids = [single_staff_id]
        elif staff_ids is None:
            return Response({"detail": "staff_id or staff_ids is required."}, status=status.HTTP_400_BAD_REQUEST)

        from accounts.staff_service import assign_staff_to_event
        affected_staff, upserted_es, deleted_es_ids = assign_staff_to_event(
            event, staff_ids, record_sync=False, return_details=True
        )

        try:
            from notifications.services import notify
            if affected_staff and event.status != EventStatus.DRAFT:
                now_time = timezone.now()
                for es in upserted_es:
                    if es.staff and es.staff.is_active and es.response_status == 'accepted':
                        notify(
                            'event_assigned',
                            recipients=es.staff,
                            params={
                                'event_id': event.id,
                                'event_title': event.title,
                                'gate_name': es.gate_name or 'Main Gate',
                                'role': es.role,
                                'shift_start': es.shift_start.isoformat() if es.shift_start else None,
                                'shift_end': es.shift_end.isoformat() if es.shift_end else None,
                                'venue_name': event.effective_venue_name,
                            },
                            event=event,
                        )
                        es.notified_at = now_time
                        es.save(update_fields=['notified_at'])
        except Exception:
            pass

        event_data = EventSerializer(event).data

        try:
            from sync.envelope import create_mutation_envelope_for_instances
            envelope = create_mutation_envelope_for_instances(
                data=event_data,
                upserted_instances=[event] + list(affected_staff) + list(upserted_es),
                deleted_entities={'event_staff': deleted_es_ids} if deleted_es_ids else None,
                user=request.user,
            )
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(event_data, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='my-assignment/seen')
    def my_assignment_seen(self, request, pk=None):
        """Staff marks their event assignment as seen (sets seen_at once)."""
        event = self.get_object()
        user = request.user
        from .models import EventStaff
        assignment = EventStaff.objects.filter(event=event, staff=user).first()
        if not assignment:
            return Response(
                {"detail": "You are not assigned to this event.", "code": "assignment_not_found"},
                status=status.HTTP_404_NOT_FOUND,
            )

        if not assignment.seen_at:
            assignment.seen_at = timezone.now()
            assignment.version = (assignment.version or 1) + 1
            assignment.save(update_fields=['seen_at', 'version', 'updated_at'])

        from sync.serializers import SyncEventStaffSerializer
        from sync.envelope import create_mutation_envelope_for_instances
        envelope = create_mutation_envelope_for_instances(
            data=SyncEventStaffSerializer(assignment, context={'user': user}).data,
            upserted_instances=[assignment],
            user=user,
        )
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='my-assignment/decline')
    def my_assignment_decline(self, request, pk=None):
        """Staff declines their assignment with a preset reason and optional note."""
        event = self.get_object()
        user = request.user
        from .models import EventStaff
        assignment = EventStaff.objects.filter(event=event, staff=user).first()
        if not assignment:
            return Response(
                {"detail": "You are not assigned to this event.", "code": "assignment_not_found"},
                status=status.HTTP_404_NOT_FOUND,
            )

        # 1. Declining is blocked when the event is live, finished, or cancelled
        if event.status in [EventStatus.LIVE, EventStatus.FINISHED, EventStatus.CANCELLED]:
            return Response(
                {
                    "detail": "Cannot decline assignment for an event that is live, finished, or cancelled. Please contact your organizer directly.",
                    "code": "cannot_decline_event_state",
                    "event_status": event.status,
                    "organizer_name": getattr(event.organizer, 'full_name', '') or getattr(event.organizer, 'username', 'Organizer'),
                    "organizer_phone": getattr(event.organizer, 'phone_number', '') or '',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        # 2. Validate reason code
        reason_code = request.data.get('reason_code') or request.data.get('reason')
        valid_reasons = [choice[0] for choice in EventStaff.DeclineReason.choices]
        if not reason_code or reason_code not in valid_reasons:
            return Response(
                {
                    "detail": f"A valid decline reason code is required. Valid choices: {', '.join(valid_reasons)}",
                    "code": "invalid_reason_code",
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        note = (request.data.get('note') or '').strip()
        now = timezone.now()
        is_urgent = bool(event.date and (event.date - now < timedelta(hours=24)) and (event.date > now))

        assignment.response_status = EventStaff.ResponseStatus.DECLINED
        assignment.decline_reason_code = reason_code
        assignment.decline_note = note
        assignment.declined_at = now
        assignment.responded_at = now
        assignment.version = (assignment.version or 1) + 1
        assignment.save(update_fields=[
            'response_status', 'decline_reason_code', 'decline_note',
            'declined_at', 'responded_at', 'version', 'updated_at',
        ])

        # 3. Notify organizer and event supervisors immediately
        try:
            from notifications.services import notify
            recipients = [event.organizer]
            if event.supervisors.exists():
                recipients.extend(list(event.supervisors.all()))
            reason_display = dict(EventStaff.DeclineReason.choices).get(reason_code, reason_code.title())
            notify(
                'staff_declined',
                recipients=recipients,
                params={
                    'staff_id': user.id,
                    'staff_name': getattr(user, 'full_name', '').strip() or user.username,
                    'reason_code': reason_code,
                    'reason_display': reason_display,
                    'note': note,
                    'is_urgent': is_urgent,
                    'event_id': event.id,
                    'event_title': event.title,
                },
                event=event,
            )
        except Exception as e:
            logger.warning("[STAFF_DECLINE_NOTIFY_ERROR] %s", e)

        from sync.serializers import SyncEventStaffSerializer
        from sync.envelope import create_mutation_envelope_for_instances
        envelope = create_mutation_envelope_for_instances(
            data=SyncEventStaffSerializer(assignment, context={'user': user}).data,
            upserted_instances=[assignment],
            user=user,
        )
        envelope.setdefault('deleted', {})
        envelope['deleted']['events'] = [event.id]
        envelope['is_urgent'] = is_urgent
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='my-assignment/accept')
    def my_assignment_accept(self, request, pk=None):
        """Staff reverses a decline ('I can work again') until organizer replaces/removes them."""
        event = self.get_object()
        user = request.user
        from .models import EventStaff
        assignment = EventStaff.objects.filter(event=event, staff=user).first()
        if not assignment:
            return Response(
                {"detail": "You are not assigned to this event.", "code": "assignment_not_found"},
                status=status.HTTP_404_NOT_FOUND,
            )

        if assignment.replaced_by is not None:
            return Response(
                {
                    "detail": "This assignment has already been replaced by another staff member.",
                    "code": "assignment_replaced",
                },
                status=status.HTTP_409_CONFLICT,
            )

        now = timezone.now()
        assignment.response_status = EventStaff.ResponseStatus.ACCEPTED
        assignment.responded_at = now
        assignment.version = (assignment.version or 1) + 1
        assignment.save(update_fields=['response_status', 'responded_at', 'version', 'updated_at'])

        # Notify organizer & supervisors
        try:
            from notifications.services import notify
            recipients = [event.organizer]
            if event.supervisors.exists():
                recipients.extend(list(event.supervisors.all()))
            notify(
                'staff_accepted_again',
                recipients=recipients,
                params={
                    'staff_id': user.id,
                    'staff_name': getattr(user, 'full_name', '').strip() or user.username,
                    'event_id': event.id,
                    'event_title': event.title,
                },
                event=event,
            )
        except Exception as e:
            logger.warning("[STAFF_ACCEPT_NOTIFY_ERROR] %s", e)

        from sync.serializers import SyncEventStaffSerializer
        from sync.envelope import create_mutation_envelope_for_instances
        envelope = create_mutation_envelope_for_instances(
            data=SyncEventStaffSerializer(assignment, context={'user': user}).data,
            upserted_instances=[event, assignment],
            user=user,
        )
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='staff/renotify')
    def renotify_staff(self, request, pk=None):
        """Bulk re-notify assigned staff with rate-limiting."""
        event = self.get_object()
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or (user.is_staff_role and event.is_supervised_by(user))):
            return Response(
                {"detail": "Only organizers, owners, or event supervisors can re-notify staff."},
                status=status.HTTP_403_FORBIDDEN,
            )

        raw_ids = request.data.get('staff_ids')
        if not raw_ids or not isinstance(raw_ids, list):
            return Response(
                {"detail": "staff_ids must be a non-empty list of staff user IDs.", "code": "invalid_staff_ids"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        from .models import EventStaff
        assignments = list(EventStaff.objects.filter(event=event, staff_id__in=raw_ids).select_related('staff'))
        if not assignments:
            return Response(
                {"detail": "No matching staff assignments found for this event.", "code": "no_staff_found"},
                status=status.HTTP_404_NOT_FOUND,
            )

        readd = bool(request.data.get('readd') or request.data.get('force'))
        now = timezone.now()
        throttle_window = timedelta(minutes=5)
        renotified_staff = []
        updated_assignments = []
        skipped_rate_limited = []
        cascade_needed = False

        from notifications.services import notify
        from sync.models import ChangeLog
        from sync.service import record_changes_bulk
        for es in assignments:
            if not es.staff or not es.staff.is_active:
                continue
            was_declined = es.response_status == EventStaff.ResponseStatus.DECLINED
            if not (readd or was_declined) and es.notified_at and (now - es.notified_at < throttle_window):
                skipped_rate_limited.append(es.staff_id)
                continue

            if was_declined or readd:
                es.response_status = EventStaff.ResponseStatus.ACCEPTED
                es.declined_at = None
                es.decline_reason_code = ''
                es.decline_note = ''
                es.responded_at = None
                es.seen_at = None
                es.replaced_by = None
                if not es.accepted_at:
                    es.accepted_at = now
                event.assigned_staff.add(es.staff)
                cascade_needed = True

            notify(
                'event_assigned',
                recipients=es.staff,
                params={
                    'event_id': event.id,
                    'event_title': event.title,
                    'gate_name': es.gate_name or 'Main Gate',
                    'role': es.role,
                    'shift_start': es.shift_start.isoformat() if es.shift_start else None,
                    'shift_end': es.shift_end.isoformat() if es.shift_end else None,
                    'venue_name': event.effective_venue_name,
                },
                event=event,
                skip_dedupe=True,
            )
            es.notified_at = now
            es.version = (es.version or 1) + 1
            es.save(update_fields=[
                'response_status', 'declined_at', 'decline_reason_code', 'decline_note',
                'responded_at', 'seen_at', 'replaced_by', 'accepted_at',
                'notified_at', 'version', 'updated_at',
            ])
            renotified_staff.append(es.staff_id)
            updated_assignments.append(es)

        upserted = list(updated_assignments)
        if cascade_needed:
            event.version = (event.version or 1) + 1
            event.save(update_fields=['version', 'updated_at'])
            upserted.insert(0, event)

            extra_logs = []
            if event.venue_id:
                extra_logs.append({
                    'entity': 'venues',
                    'object_id': event.venue_id,
                    'op': ChangeLog.Operation.UPSERT,
                    'version': getattr(event.venue, 'version', 1) or 1,
                })
            for t in event.tables.all():
                extra_logs.append({
                    'entity': 'tables',
                    'object_id': t.id,
                    'op': ChangeLog.Operation.UPSERT,
                    'version': getattr(t, 'version', 1) or 1,
                })
            for eg in event.guests.all():
                extra_logs.append({
                    'entity': 'event_guests',
                    'object_id': eg.id,
                    'op': ChangeLog.Operation.UPSERT,
                    'version': getattr(eg, 'version', 1) or 1,
                })
            for task in event.tasks.filter(assigned_to_id__in=renotified_staff):
                extra_logs.append({
                    'entity': 'tasks',
                    'object_id': task.id,
                    'op': ChangeLog.Operation.UPSERT,
                    'version': getattr(task, 'version', 1) or 1,
                })
            if extra_logs:
                record_changes_bulk(extra_logs)

        payload = {
            "renotified_count": len(renotified_staff),
            "renotified_staff_ids": renotified_staff,
            "skipped_rate_limited": skipped_rate_limited,
        }
        envelope = create_mutation_envelope_for_instances(
            data=payload,
            upserted_instances=upserted,
            user=user,
        )
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='generate-tables')
    def generate_tables(self, request, pk=None):
        """Batch generate tables for an event (count, capacity, start_number, shape, zone)."""
        event = self.get_object()
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can generate tables."},
                status=status.HTTP_403_FORBIDDEN,
            )

        try:
            count = int(request.data.get('count', 10))
            capacity = int(request.data.get('capacity', 8))
            start_number = int(request.data.get('start_number', 1))
        except (ValueError, TypeError):
            return Response(
                {"detail": "count, capacity, and start_number must be integers."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if count <= 0 or count > 100:
            return Response({"count": ["Count must be between 1 and 100."]}, status=status.HTTP_400_BAD_REQUEST)
        if capacity <= 0 or capacity > 50:
            return Response({"capacity": ["Capacity must be between 1 and 50."]}, status=status.HTTP_400_BAD_REQUEST)
        if start_number < 1:
            return Response({"start_number": ["Start number must be positive."]}, status=status.HTTP_400_BAD_REQUEST)

        shape = request.data.get('shape', 'round')
        zone = (request.data.get('zone') or '').strip()

        from .seating_service import generate_tables_for_event
        created_tables = generate_tables_for_event(
            event=event,
            count=count,
            capacity=capacity,
            start_number=start_number,
            shape=shape,
            zone=zone,
        )

        envelope = create_mutation_envelope_for_instances(
            data=TableSerializer(created_tables, many=True).data,
            upserted_instances=created_tables,
            user=request.user,
            parent_event_id=event.id,
        )
        return Response(envelope, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=['post'], url_path='copy-tables')
    def copy_tables(self, request, pk=None):
        """Copies table layout and capacities from a source event."""
        event = self.get_object()
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can copy tables."},
                status=status.HTTP_403_FORBIDDEN,
            )

        source_event_id = request.data.get('source_event_id')
        if not source_event_id:
            return Response({"source_event_id": ["This field is required."]}, status=status.HTTP_400_BAD_REQUEST)

        owning_id = _owning_organizer_id(request.user)
        source_event = Event.objects.filter(id=source_event_id, organizer_id=owning_id).first()
        if not source_event:
            return Response({"source_event_id": ["Source event not found in this workspace."]}, status=status.HTTP_404_NOT_FOUND)

        from .seating_service import copy_tables_from_event
        created_tables = copy_tables_from_event(event, source_event)

        envelope = create_mutation_envelope_for_instances(
            data=TableSerializer(created_tables, many=True).data,
            upserted_instances=created_tables,
            user=request.user,
            parent_event_id=event.id,
        )
        return Response(envelope, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=['post'], url_path='auto-seat')
    def auto_seat(self, request, pk=None):
        """
        Runs the deterministic auto-seating algorithm with group clustering.
        Body: { mode, keep_groups, spare_seats, only_unseated, dry_run, plan_version }
        """
        event = self.get_object()
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can run auto-seating."},
                status=status.HTTP_403_FORBIDDEN,
            )

        mode = request.data.get('mode', 'balanced')
        keep_groups = request.data.get('keep_groups', True)
        if isinstance(keep_groups, str):
            keep_groups = keep_groups.lower() in ('true', '1')

        try:
            spare_seats = int(request.data.get('spare_seats', 0))
        except (ValueError, TypeError):
            spare_seats = 0

        only_unseated = request.data.get('only_unseated', True)
        if isinstance(only_unseated, str):
            only_unseated = only_unseated.lower() in ('true', '1')

        dry_run = request.data.get('dry_run', False)
        if isinstance(dry_run, str):
            dry_run = dry_run.lower() in ('true', '1')

        plan_version = request.data.get('plan_version')
        if plan_version is not None:
            try:
                plan_version = int(plan_version)
            except (ValueError, TypeError):
                plan_version = None

        from .seating_service import auto_seat_guests_for_event
        result = auto_seat_guests_for_event(
            event=event,
            mode=mode,
            keep_groups=keep_groups,
            spare_seats=spare_seats,
            only_unseated=only_unseated,
            dry_run=dry_run,
            plan_version=plan_version,
        )

        return Response(result, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='clear-seating')
    def clear_seating(self, request, pk=None):
        """Unseats all non-locked guests for the event."""
        event = self.get_object()
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can clear seating."},
                status=status.HTTP_403_FORBIDDEN,
            )

        with transaction.atomic():
            cleared_count = event.guests.filter(seat_locked=False, table__isnull=False).update(
                table=None,
                updated_at=timezone.now(),
            )
            event.version = (event.version or 1) + 1
            event.save(update_fields=['version', 'updated_at'])

        return Response({
            'success': True,
            'cleared_count': cleared_count,
            'new_plan_version': event.version,
        }, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='guests/add')
    def add_guests(self, request, pk=None):
        """
        POST /api/events/events/{id}/guests/add/
        Body:
        {
            "guest_ids": [1, 2, 3],
            "group_ids": [4, 5],
            "source_event_id": 6,
            "only_confirmed_from_source": false,
            "default_allowed_companions": null
        }
        """
        event = self.get_object()
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can add guests to events."},
                status=status.HTTP_403_FORBIDDEN,
            )

        from guests.models import Guest, GuestGroup
        from .models import EventGuest, GuestSource, RSVPStatus
        import uuid

        guest_ids = request.data.get('guest_ids') or []
        group_ids = request.data.get('group_ids') or []
        source_event_id = request.data.get('source_event_id')
        only_confirmed = bool(request.data.get('only_confirmed_from_source', False))
        comp_override = request.data.get('default_allowed_companions')

        resolved_guest_map = {}  # guest_id -> (Guest instance, source)
        new_from_groups_count = 0

        # 1. Resolve directly supplied guest_ids
        if guest_ids:
            for g in Guest.objects.filter(id__in=guest_ids, is_active=True):
                resolved_guest_map[g.id] = (g, GuestSource.MANUAL)

        # 2. Resolve from group_ids
        if group_ids:
            group_guests = Guest.objects.filter(groups__id__in=group_ids, is_active=True).distinct()
            for g in group_guests:
                if g.id not in resolved_guest_map:
                    resolved_guest_map[g.id] = (g, GuestSource.GROUP)
                    new_from_groups_count += 1

        # 3. Resolve from source_event_id
        if source_event_id:
            source_qs = EventGuest.objects.filter(event_id=source_event_id)
            if only_confirmed:
                source_qs = source_qs.filter(rsvp_status=RSVPStatus.CONFIRMED)

            for eg in source_qs:
                if eg.guest_id:
                    if eg.guest_id not in resolved_guest_map:
                        g = Guest.objects.filter(id=eg.guest_id, is_active=True).first()
                        if g:
                            resolved_guest_map[g.id] = (g, GuestSource.PREVIOUS_EVENT)
                else:
                    from events.text_utils import normalize_phone_number
                    norm_phone = normalize_phone_number(eg.snapshot_phone) or eg.snapshot_phone
                    g, _ = Guest.objects.get_or_create(
                        phone=norm_phone,
                        defaults={
                            'name': eg.snapshot_name,
                            'default_companions': eg.allowed_companions,
                            'created_by': user,
                        }
                    )
                    if g.id not in resolved_guest_map:
                        resolved_guest_map[g.id] = (g, GuestSource.PREVIOUS_EVENT)

        # 4. Check against existing attendees in target event
        existing_guest_ids = set(
            EventGuest.objects.filter(event=event, guest__isnull=False).values_list('guest_id', flat=True)
        )
        existing_phones = set(
            EventGuest.objects.filter(event=event).values_list('snapshot_phone', flat=True)
        )

        added_guests = []
        already_in_event_count = 0
        skipped_count = 0

        with transaction.atomic():
            for gid, (g, src) in resolved_guest_map.items():
                if gid in existing_guest_ids or g.phone in existing_phones:
                    already_in_event_count += 1
                    skipped_count += 1
                    continue

                allowed_comp = comp_override if comp_override is not None else g.default_companions
                try:
                    allowed_comp = max(0, int(allowed_comp))
                except (ValueError, TypeError):
                    allowed_comp = 0

                eg = EventGuest.objects.create(
                    event=event,
                    guest=g,
                    snapshot_name=g.name,
                    snapshot_phone=g.phone,
                    allowed_companions=allowed_comp,
                    do_not_message=bool(getattr(g, 'do_not_message', False)),
                    opted_out_at=getattr(g, 'opted_out_at', None),
                    confirmed_companions=0,
                    rsvp_status=RSVPStatus.PENDING,
                    source=src,
                    qr_token=uuid.uuid4(),
                    rsvp_token=uuid.uuid4(),
                )
                added_guests.append(eg)

        res_data = {
            "added_count": len(added_guests),
            "added": len(added_guests),
            "already_in_event_count": already_in_event_count,
            "already_in_event": already_in_event_count,
            "new_from_groups_count": new_from_groups_count,
            "new_from_groups": new_from_groups_count,
            "skipped_count": skipped_count,
            "skipped": skipped_count,
            "added_guests": GuestSerializer(added_guests, many=True, context={'request': request}).data,
        }
        envelope = create_mutation_envelope_for_instances(
            data=res_data,
            upserted_instances=added_guests,
            user=request.user,
            parent_event_id=event.id,
        )
        return Response(envelope, status=status.HTTP_201_CREATED if added_guests else status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-delete')
    def bulk_delete(self, request):
        """
        Bulk deletes multiple events within the active tenant schema.
        Events with invited guests are protected and reported in 'failed'.
        Events with 0 guests are deleted in a single transaction.
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        owning_id = _owning_organizer_id(request.user)
        events = list(Event.objects.filter(id__in=clean_ids, organizer_id=owning_id))
        if not events:
            return Response({"deleted_count": 0, "deleted_ids": [], "failed": []}, status=status.HTTP_200_OK)

        events_with_guests = set(
            Event.objects.filter(id__in=clean_ids, guests__isnull=False).values_list('id', flat=True)
        )

        deletable_events = []
        failed = []

        for ev in events:
            if ev.id in events_with_guests:
                failed.append({
                    "id": ev.id,
                    "title": ev.title,
                    "code": "event_has_guests",
                    "reason": "Cannot delete event because guests have already been invited. Cancel the event instead.",
                })
            else:
                deletable_events.append(ev)

        deleted_ids = []
        if deletable_events:
            deletable_ids = [ev.id for ev in deletable_events]
            with transaction.atomic():
                Event.objects.filter(id__in=deletable_ids).delete()
                try:
                    from sync.service import record_changes_bulk
                    record_changes_bulk([
                        {
                            'entity': 'events',
                            'object_id': eid,
                            'op': 'delete',
                            'version': 1,
                        }
                        for eid in deletable_ids
                    ])
                except Exception:
                    pass
            deleted_ids = deletable_ids

        resp_data = {
            "deleted_count": len(deleted_ids),
            "deleted_ids": deleted_ids,
            "failed_count": len(failed),
            "failed": failed,
        }

        try:
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            envelope = build_mutation_envelope(
                data=resp_data,
                changes={},
                deleted={'events': deleted_ids},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-cancel')
    def bulk_cancel(self, request):
        """
        Bulk cancels multiple events within the active tenant schema.
        Body: { "ids": [1, 2, 3], "reason": "Severe weather" }
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        reason = (request.data.get('reason') or '').strip()
        owning_id = _owning_organizer_id(request.user)
        events = list(Event.objects.filter(id__in=clean_ids, organizer_id=owning_id))
        if not events:
            return Response({"cancelled_count": 0, "cancelled_ids": []}, status=status.HTTP_200_OK)

        now = timezone.now()
        cancelled_ids = [ev.id for ev in events]

        with transaction.atomic():
            for ev in events:
                ev.status = EventStatus.CANCELLED
                ev.cancelled_at = now
                ev.cancel_reason = reason
                ev.version = (ev.version or 1) + 1
                ev.save(update_fields=['status', 'cancelled_at', 'cancel_reason', 'version', 'updated_at'])

            try:
                from sync.service import record_changes_bulk
                record_changes_bulk([
                    {
                        'entity': 'events',
                        'object_id': ev.id,
                        'op': 'upsert',
                        'version': ev.version,
                    }
                    for ev in events
                ])
            except Exception:
                pass

        resp_data = {
            "cancelled_count": len(cancelled_ids),
            "cancelled_ids": cancelled_ids,
        }

        try:
            from sync.serializers import SyncRegistry
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            serialized_events = SyncRegistry.serialize_instances('events', events, user=request.user)
            envelope = build_mutation_envelope(
                data=resp_data,
                changes={'events': serialized_events},
                deleted={},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)


class TableViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    serializer_class = TableSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffReadOnly]

    def get_queryset(self):
        from django.db.models.functions import Coalesce
        owning_id = _owning_organizer_id(self.request.user)
        qs = Table.objects.filter(event__organizer_id=owning_id).annotate(
            annotated_guest_count=Count('guests', distinct=True),
            annotated_companion_sum=Coalesce(Sum('guests__confirmed_companions'), 0),
        )
        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(event_id=event_id)
        return qs.order_by('table_number')

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        if instance.guests.exists():
            return Response(
                {
                    "detail": f"Cannot delete table {instance.table_number} because guests are assigned to it.",
                    "code": "table_has_guests",
                    "guests_count": instance.guests.count(),
                },
                status=status.HTTP_409_CONFLICT,
            )
        return super().destroy(request, *args, **kwargs)


class GuestViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    serializer_class = GuestSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrStaffReadOnly]
    pagination_class = StandardResultsSetPagination

    def get_scope_queryset(self):
        user = self.request.user
        owning_id = _owning_organizer_id(user)
        if user.is_staff_role:
            from .models import EventStaff, EventStatus
            assigned_event_ids = EventStaff.objects.filter(
                staff=user,
                event__is_active=True,
                capabilities__contains='view_guests',
            ).exclude(event__status=EventStatus.DRAFT).values_list('event_id', flat=True)
            qs = Guest.objects.filter(event_id__in=assigned_event_ids)
        elif user.is_organizer_role or user.is_admin_role or user.is_owner_role:
            qs = Guest.objects.filter(event__organizer_id=owning_id)
        else:
            return Guest.objects.none()

        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(event_id=event_id)
        return qs

    def get_queryset(self):
        qs = self.get_scope_queryset()
        valid_phone_regex = r'^(\+?[1-9]\d{6,14}|0\d{8,14})$'

        rsvp_status = self.request.query_params.get('rsvp_status')
        if rsvp_status and rsvp_status != 'all':
            qs = qs.filter(rsvp_status=rsvp_status)

        invite_status = self.request.query_params.get('invite_status')
        if invite_status and invite_status != 'all':
            qs = qs.filter(whatsapp_status=invite_status)

        table_param = self.request.query_params.get('table')
        if table_param and table_param != 'all':
            if table_param == 'assigned':
                qs = qs.filter(table__isnull=False)
            elif table_param == 'unassigned':
                qs = qs.filter(table__isnull=True)
            elif str(table_param).isdigit():
                qs = qs.filter(table_id=int(table_param))

        has_comp = self.request.query_params.get('has_companions')
        if has_comp is not None:
            if str(has_comp).lower() in ('true', '1'):
                qs = qs.filter(Q(allowed_companions__gt=0) | Q(confirmed_companions__gt=0))
            elif str(has_comp).lower() in ('false', '0'):
                qs = qs.filter(allowed_companions=0, confirmed_companions=0)

        is_checked_in = self.request.query_params.get('is_checked_in')
        if is_checked_in is not None:
            if str(is_checked_in).lower() in ('true', '1'):
                qs = qs.filter(is_checked_in=True)
            elif str(is_checked_in).lower() in ('false', '0'):
                qs = qs.filter(is_checked_in=False)

        needs_fixing = self.request.query_params.get('needs_fixing')
        if needs_fixing is not None and str(needs_fixing).lower() in ('true', '1'):
            qs = qs.filter(~Q(snapshot_phone__regex=valid_phone_regex))

        search = self.request.query_params.get('search')
        if search and search.strip():
            search_term = search.strip()
            from .text_utils import normalize_arabic_text
            norm_search = normalize_arabic_text(search_term)
            qs = qs.filter(
                Q(snapshot_name__icontains=search_term) |
                Q(snapshot_name__icontains=norm_search) |
                Q(snapshot_phone__icontains=search_term)
            )

        ordering = self.request.query_params.get('ordering')
        if ordering:
            if ordering == 'name':
                qs = qs.order_by('snapshot_name')
            elif ordering == '-name':
                qs = qs.order_by('-snapshot_name')
            elif ordering in ('snapshot_name', '-snapshot_name', 'created_at', '-created_at', 'rsvp_status', '-rsvp_status'):
                qs = qs.order_by(ordering)
            else:
                qs = qs.order_by('snapshot_name')
        else:
            qs = qs.order_by('snapshot_name')

        return qs.select_related('table', 'event')

    def perform_update(self, serializer):
        user = self.request.user
        instance = serializer.instance
        if user.is_staff_role:
            from .models import EventStaff
            from rest_framework import exceptions
            assignment = EventStaff.objects.filter(event=instance.event, staff=user).first()
            if not assignment:
                raise exceptions.PermissionDenied("You are not assigned to this event.")

            if 'rsvp_status' in self.request.data and not assignment.has_capability('edit_rsvp'):
                raise exceptions.PermissionDenied({
                    "detail": "You do not have the 'edit_rsvp' capability for this event.",
                    "code": "missing_capability",
                })

            if 'table' in self.request.data and not assignment.has_capability('seat_guests'):
                raise exceptions.PermissionDenied({
                    "detail": "You do not have the 'seat_guests' capability for this event.",
                    "code": "missing_capability",
                })

        serializer.save()

    def list(self, request, *args, **kwargs):
        scope_qs = self.get_scope_queryset()
        valid_phone_regex = r'^(\+?[1-9]\d{6,14}|0\d{8,14})$'
        three_days_ago = timezone.now() - timezone.timedelta(days=3)

        # Single aggregate query for all facets and people totals
        facet_agg = scope_qs.aggregate(
            all=Count('id'),
            confirmed=Count('id', filter=Q(rsvp_status='confirmed')),
            declined=Count('id', filter=Q(rsvp_status='declined')),
            pending=Count('id', filter=Q(rsvp_status='pending')),
            checked_in=Count('id', filter=Q(is_checked_in=True)),
            unassigned_confirmed=Count('id', filter=Q(rsvp_status='confirmed', table__isnull=True)),
            no_reply_3d=Count('id', filter=Q(
                Q(rsvp_status='pending') &
                (Q(rsvp_sent_at__lte=three_days_ago) | (Q(rsvp_sent_at__isnull=True) & Q(created_at__lte=three_days_ago)))
            )),
            failed_invites=Count('id', filter=Q(whatsapp_status='failed')),
            invalid_phone=Count('id', filter=~Q(snapshot_phone__regex=valid_phone_regex)),
            total_allowed_comp=Sum('allowed_companions'),
            total_confirmed_comp=Sum('confirmed_companions', filter=Q(rsvp_status='confirmed')),
        )

        all_count = facet_agg['all'] or 0
        total_invited = all_count + (facet_agg['total_allowed_comp'] or 0)
        confirmed_total = (facet_agg['confirmed'] or 0) + (facet_agg['total_confirmed_comp'] or 0)

        facets = {
            'all': all_count,
            'confirmed': facet_agg['confirmed'] or 0,
            'declined': facet_agg['declined'] or 0,
            'pending': facet_agg['pending'] or 0,
            'checked_in': facet_agg['checked_in'] or 0,
            'unassigned_confirmed': facet_agg['unassigned_confirmed'] or 0,
            'no_reply_3d': facet_agg['no_reply_3d'] or 0,
            'failed_invites': facet_agg['failed_invites'] or 0,
            'invalid_phone': facet_agg['invalid_phone'] or 0,
        }

        people_totals = {
            'total_invited': total_invited,
            'confirmed_total': confirmed_total,
        }

        queryset = self.filter_queryset(self.get_queryset())
        page = self.paginate_queryset(queryset)
        if page is not None:
            serializer = self.get_serializer(page, many=True)
            response = self.get_paginated_response(serializer.data)
            response.data['facets'] = facets
            response.data['people_totals'] = people_totals
            return response

        serializer = self.get_serializer(queryset, many=True)
        return Response({
            'results': serializer.data,
            'count': queryset.count(),
            'facets': facets,
            'people_totals': people_totals,
        })

    def perform_update(self, serializer):
        if 'rsvp_status' in serializer.validated_data:
            serializer.save(rsvp_responded_at=timezone.now(), rsvp_source=RSVPSource.MANUAL)
        else:
            serializer.save()

    @action(detail=False, methods=['post'], url_path='move')
    def move(self, request):
        """
        POST /api/events/guests/move/
        Body: { guest_ids: [1, 2], table_id: 5 | null, force: false }
        Atomically moves guests between tables or unseats them (table_id=None).
        """
        user = request.user
        guest_ids = request.data.get('guest_ids', [])
        table_id = request.data.get('table_id')
        force = bool(request.data.get('force', False))

        if not guest_ids:
            return Response({"guest_ids": ["At least one guest ID is required."]}, status=status.HTTP_400_BAD_REQUEST)

        owning_id = _owning_organizer_id(user)
        first_guest = Guest.objects.filter(id__in=guest_ids).select_related('event').first()
        if not first_guest:
            return Response({"detail": "Guests not found."}, status=status.HTTP_404_NOT_FOUND)

        event = first_guest.event
        if user.is_staff_role:
            from .models import EventStaff
            assignment = EventStaff.objects.filter(event=event, staff=user).first()
            if not assignment or not assignment.has_capability('seat_guests'):
                return Response(
                    {"detail": "You do not have the 'seat_guests' capability for this event.", "code": "missing_capability"},
                    status=status.HTTP_403_FORBIDDEN,
                )
        elif not (user.is_organizer_role or user.is_owner_role or user.is_admin_role or event.organizer_id == owning_id):
            return Response({"detail": "Permission denied."}, status=status.HTTP_403_FORBIDDEN)

        from .seating_service import move_guests_atomically
        result = move_guests_atomically(
            event=event,
            guest_ids=guest_ids,
            target_table_id=table_id,
            force=force,
        )

        return Response(result, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='toggle-lock')
    def toggle_lock(self, request, pk=None):
        """Toggles seat_locked for an EventGuest."""
        guest = self.get_object()
        user = request.user
        event = guest.event

        if user.is_staff_role:
            from .models import EventStaff
            assignment = EventStaff.objects.filter(event=event, staff=user).first()
            if not assignment or not assignment.has_capability('seat_guests'):
                return Response(
                    {"detail": "You do not have the 'seat_guests' capability for this event.", "code": "missing_capability"},
                    status=status.HTTP_403_FORBIDDEN,
                )

        guest.seat_locked = not guest.seat_locked
        guest.version = (guest.version or 1) + 1
        guest.save(update_fields=['seat_locked', 'version', 'updated_at'])

        return Response({
            'id': guest.id,
            'seat_locked': guest.seat_locked,
        }, status=status.HTTP_200_OK)


class BulkActionGuestsView(APIView):
    """
    POST /api/events/guests/bulk-action/ or /api/guests/bulk-action/
    Body:
    {
        "event": 12,
        "ids": [1, 2, 3],
        "action": "delete" | "assign_table" | "set_rsvp",
        "payload": { "table_id": 4, "rsvp_status": "confirmed" }
    }
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        user = request.user
        owning_id = _owning_organizer_id(user)
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can perform bulk actions."},
                status=status.HTTP_403_FORBIDDEN,
            )

        ids = request.data.get('ids', [])
        action = request.data.get('action')
        payload = request.data.get('payload') or {}
        event_id = request.data.get('event')

        if not ids or not isinstance(ids, list):
            return Response({"ids": ["Expected a non-empty list of IDs."]}, status=status.HTTP_400_BAD_REQUEST)

        if len(ids) > 500:
            return Response({"ids": ["Batch size cannot exceed 500 items."]}, status=status.HTTP_400_BAD_REQUEST)

        if action not in ('delete', 'assign_table', 'set_rsvp'):
            return Response({"action": [f"Invalid action '{action}'."]}, status=status.HTTP_400_BAD_REQUEST)

        guests_qs = EventGuest.objects.filter(id__in=ids, event__organizer_id=owning_id)
        if event_id:
            guests_qs = guests_qs.filter(event_id=event_id)

        valid_ids = set(guests_qs.values_list('id', flat=True))
        failed = []
        for requested_id in ids:
            if requested_id not in valid_ids:
                failed.append({"id": requested_id, "reason": "Guest not found or does not belong to your organization."})

        done = 0
        skipped = len(failed)
        upserted_instances = []
        deleted_entities = {}

        with transaction.atomic():
            if action == 'delete':
                deleted_entities['event_guests'] = list(valid_ids)
                done = guests_qs.delete()[0]
            elif action == 'set_rsvp':
                new_status = payload.get('rsvp_status')
                if new_status not in RSVPStatus.values:
                    return Response({"payload": [f"Invalid rsvp_status '{new_status}'."]}, status=status.HTTP_400_BAD_REQUEST)
                done = guests_qs.update(
                    rsvp_status=new_status,
                    rsvp_source=RSVPSource.MANUAL,
                    rsvp_responded_at=timezone.now(),
                )
                upserted_instances = list(EventGuest.objects.filter(id__in=valid_ids))
            elif action == 'assign_table':
                table_id = payload.get('table_id')
                if table_id is None:
                    done = guests_qs.update(table=None)
                else:
                    try:
                        table = Table.objects.select_for_update().get(id=table_id, event__organizer_id=owning_id)
                    except Table.DoesNotExist:
                        return Response({"payload": ["Table not found."]}, status=status.HTTP_404_NOT_FOUND)

                    current_seated = table.event_guests.exclude(id__in=valid_ids).count() + (
                        table.event_guests.exclude(id__in=valid_ids).aggregate(c=Sum('confirmed_companions'))['c'] or 0
                    )
                    needed_seats = 0
                    for g in guests_qs:
                        comp = g.confirmed_companions if g.rsvp_status == 'confirmed' else g.allowed_companions
                        needed_seats += (1 + comp)

                    if current_seated + needed_seats > table.capacity:
                        return Response(
                            {
                                "detail": f"Table {table.table_number} does not have enough seats (capacity: {table.capacity}, already seated: {current_seated}, needed: {needed_seats}).",
                                "code": "table_capacity_exceeded",
                            },
                            status=status.HTTP_400_BAD_REQUEST,
                        )

                    done = guests_qs.update(table=table)
                upserted_instances = list(EventGuest.objects.filter(id__in=valid_ids))

        res_data = {
            "done": done,
            "skipped": skipped,
            "failed": failed,
        }
        envelope = create_mutation_envelope_for_instances(
            data=res_data,
            upserted_instances=upserted_instances,
            deleted_entities=deleted_entities,
            user=request.user,
            parent_event_id=event_id,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class ExportEventGuestsView(APIView):
    """
    GET /api/events/guests/export/?event=&filters...
    Streams CSV output with formula injection sanitization.
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        user = request.user
        owning_id = _owning_organizer_id(user)
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response({"detail": "Only organizers or owners can export guests."}, status=status.HTTP_403_FORBIDDEN)

        event_id = request.query_params.get('event')
        qs = EventGuest.objects.filter(event__organizer_id=owning_id)
        if event_id:
            qs = qs.filter(event_id=event_id)

        rsvp_status = request.query_params.get('rsvp_status')
        if rsvp_status and rsvp_status != 'all':
            qs = qs.filter(rsvp_status=rsvp_status)

        table_param = request.query_params.get('table')
        if table_param:
            if table_param == 'assigned':
                qs = qs.filter(table__isnull=False)
            elif table_param == 'unassigned':
                qs = qs.filter(table__isnull=True)
            elif str(table_param).isdigit():
                qs = qs.filter(table_id=int(table_param))

        search = request.query_params.get('search')
        if search and search.strip():
            qs = qs.filter(Q(snapshot_name__icontains=search.strip()) | Q(snapshot_phone__icontains=search.strip()))

        qs = qs.select_related('table', 'event').order_by('snapshot_name')

        import csv
        from django.http import HttpResponse

        response = HttpResponse(content_type='text/csv; charset=utf-8')
        response['Content-Disposition'] = 'attachment; filename="event_guests.csv"'
        response.write('\ufeff')

        writer = csv.writer(response)
        writer.writerow(['Name', 'Phone', 'Companions', 'RSVP Status', 'Table', 'Invitation Status'])

        def sanitize(val):
            if val is None:
                return ''
            s = str(val)
            if s and s[0] in ('=', '+', '-', '@'):
                return f"'{s}"
            return s

        for g in qs:
            table_str = g.table.table_number if g.table else ''
            comp = g.confirmed_companions if g.rsvp_status == 'confirmed' else g.allowed_companions
            writer.writerow([
                sanitize(g.name),
                sanitize(g.phone),
                sanitize(comp),
                sanitize(g.rsvp_status),
                sanitize(table_str),
                sanitize(g.whatsapp_status),
            ])

        return response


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
        with transaction.atomic():
            guest = get_object_or_404(Guest.objects.select_for_update(), qr_token=qr_token)
            if not guest.is_confirmed:
                guest.is_confirmed = True
                guest.rsvp_source = RSVPSource.PUBLIC_LINK
                guest.version = (guest.version or 1) + 1
                guest.save(update_fields=['rsvp_status', 'rsvp_source', 'rsvp_responded_at', 'version', 'updated_at'])
                try:
                    from sync.service import record_change
                    from sync.models import ChangeLog
                    record_change(
                        entity='event_guests',
                        object_id=guest.id,
                        op=ChangeLog.Operation.UPSERT,
                        version=guest.version,
                        parent_event_id=guest.event_id,
                    )
                except Exception:
                    pass
        return Response(GuestRSVPSerializer(guest).data, status=status.HTTP_200_OK)


class CheckInView(APIView):
    """
    POST /api/events/check-in/
    Body:
      - Personal guest QR: {"qr_token": "...", "companions_count": 2}
      - Event Pass QR (`GFP1:<uuid>`): {"qr_token": "GFP1:<uuid>", "party_size": 2, "source": "scan"|"manual"}
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        owning_id = _owning_organizer_id(request.user)
        if owning_id is None:
            return Response(
                {"detail": "Only gate staff or the organizer can perform check-ins."},
                status=status.HTTP_403_FORBIDDEN,
            )

        from .pass_service import is_pass_qr_payload, record_pass_entry
        raw_pass_token = request.data.get('pass_token') or request.data.get('qr_token') or ''
        if request.data.get('pass_token') or is_pass_qr_payload(raw_pass_token):
            with transaction.atomic():
                outcome = record_pass_entry(
                    raw_token=str(raw_pass_token),
                    user=request.user,
                    owning_organizer_id=owning_id,
                    party_size=request.data.get('party_size', 1),
                    scanned_at=request.data.get('scanned_at'),
                    idempotency_key=request.headers.get('Idempotency-Key') or request.headers.get('X-Idempotency-Key'),
                    gate_name=request.data.get('gate_name', ''),
                    device_info=request.data.get('device_info', ''),
                    source=request.data.get('source') or ('manual' if request.data.get('is_manual') else 'scan'),
                    offline_batch=False,
                    confirm_override=bool(request.data.get('confirm_override', True)),
                    endpoint_path=request.path,
                )
            if not outcome.ok:
                return Response(
                    {
                        "detail": outcome.message,
                        "code": outcome.code,
                        "flags": outcome.flags,
                        "entered_count": outcome.entered_count,
                        "quota": outcome.quota,
                    },
                    status=outcome.http_status,
                )
            res_data = {
                "detail": outcome.message,
                "code": outcome.code,
                "flags": outcome.flags,
                "entered_count": outcome.entered_count,
                "quota": outcome.quota,
                "pass": EventPassSerializer(outcome.pass_obj, context={'request': request}).data,
                "checkin_log": CheckInLogSerializer(outcome.log).data if outcome.log else None,
            }
            upserted = [outcome.pass_obj] + ([outcome.log] if outcome.log else [])
            envelope = create_mutation_envelope_for_instances(
                data=res_data,
                upserted_instances=upserted,
                user=request.user,
                parent_event_id=outcome.pass_obj.event_id,
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)

        serializer = QRScanSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        qr_token = serializer.validated_data['qr_token']
        companions_count = serializer.validated_data['companions_count']

        with transaction.atomic():
            try:
                guest = Guest.objects.select_for_update().get(qr_token=qr_token)
            except Guest.DoesNotExist:
                return Response({"detail": "Invalid QR code."}, status=status.HTTP_404_NOT_FOUND)

            if guest.event.organizer_id != owning_id:
                return Response({"detail": "This guest belongs to a different event."},
                                 status=status.HTTP_403_FORBIDDEN)

            if request.user.is_staff_role:
                from .models import EventStaff, EventStatus
                if guest.event.status == EventStatus.DRAFT:
                    return Response({"detail": "Cannot check in guests on a draft event."}, status=status.HTTP_403_FORBIDDEN)
                assignment = EventStaff.objects.filter(event=guest.event, staff=request.user).first()
                is_manual = bool(request.data.get('is_manual', False))
                required_cap = 'manual_checkin' if is_manual else 'scan_tickets'
                if not assignment or not assignment.has_capability(required_cap):
                    return Response(
                        {"detail": f"You do not have the '{required_cap}' capability for this event.", "code": "missing_capability"},
                        status=status.HTTP_403_FORBIDDEN,
                    )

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

            gate_name = request.data.get('gate_name', '')
            scanned_at_raw = request.data.get('scanned_at')
            scanned_at = parse_datetime(scanned_at_raw) if scanned_at_raw else timezone.now()
            if not scanned_at:
                scanned_at = timezone.now()

            guest.is_checked_in = True
            guest.version = (guest.version or 1) + 1
            guest.save(update_fields=['is_checked_in', 'version', 'updated_at'])

            log = CheckInLog.objects.create(
                guest=guest,
                staff=request.user,
                companions_count=companions_count,
                gate_name=gate_name,
                scanned_at=scanned_at,
            )

        res_data = {
            "detail": "Checked in successfully.",
            "guest": GuestSerializer(guest).data,
            "checkin_log": CheckInLogSerializer(log).data,
        }
        envelope = create_mutation_envelope_for_instances(
            data=res_data,
            upserted_instances=[guest, log],
            user=request.user,
            parent_event_id=guest.event_id,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class CheckInSyncView(APIView):
    """
    POST /api/events/check-in/sync/
    Batch offline scans synchronization.
    Conflict resolution: Earliest scanned_at wins. Duplicate scans return original scan metadata.
    Never returns 500 on per-item unexpected errors.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        owning_id = _owning_organizer_id(request.user)
        if owning_id is None:
            return Response(
                {"detail": "Only gate staff, supervisors, or the organizer can sync check-ins."},
                status=status.HTTP_403_FORBIDDEN,
            )

        scans = request.data.get('scans', [])
        if not isinstance(scans, list):
            return Response({"scans": ["Expected a list of scan items."]}, status=status.HTTP_400_BAD_REQUEST)

        from .pass_service import is_pass_qr_payload, record_pass_entry

        results = []
        checked_in_guests = []
        checked_in_logs = []
        updated_passes_map = {}
        parent_event_ids = set()

        with transaction.atomic():
            for item in scans:
                key = item.get('idempotency_key') or ''
                qr_token = item.get('qr_token') or ''
                pass_token = item.get('pass_token') or ''
                item_type = item.get('type') or ''
                guest_id = item.get('guest_id')
                comp_count = item.get('companions_count', 0)
                gate_name = item.get('gate_name', '')
                device_info = item.get('device_info', '')
                scanned_at_raw = item.get('scanned_at')
                is_manual = bool(item.get('is_manual', False))

                if item_type == 'pass_entry' or pass_token or is_pass_qr_payload(qr_token):
                    pass_raw = pass_token or qr_token
                    source = item.get('source') or ('manual' if is_manual else 'scan')
                    outcome = record_pass_entry(
                        raw_token=pass_raw,
                        user=request.user,
                        owning_organizer_id=owning_id,
                        party_size=item.get('party_size', 1),
                        scanned_at=scanned_at_raw,
                        idempotency_key=key or None,
                        gate_name=gate_name,
                        device_info=device_info,
                        source=source,
                        offline_batch=True,
                        confirm_override=True,
                        endpoint_path=request.path,
                    )
                    res_item = {
                        'idempotency_key': key,
                        'type': 'pass_entry',
                        'status': outcome.status,
                        'code': outcome.code,
                        'pass_id': outcome.pass_obj.id if outcome.pass_obj else None,
                        'entered_count': outcome.entered_count,
                        'quota': outcome.quota,
                        'flags': outcome.flags,
                        'message': outcome.message,
                    }
                    if outcome.pass_obj:
                        updated_passes_map[outcome.pass_obj.id] = outcome.pass_obj
                        parent_event_ids.add(outcome.pass_obj.event_id)
                    if outcome.log:
                        checked_in_logs.append(outcome.log)
                    results.append(res_item)
                    continue

                if key:
                    existing_record = IdempotencyRecord.objects.filter(key=key).first()
                    if existing_record and existing_record.response_data:
                        results.append(existing_record.response_data)
                        continue

                try:
                    if qr_token:
                        guest = Guest.objects.select_for_update().get(qr_token=qr_token)
                    elif guest_id:
                        guest = Guest.objects.select_for_update().get(id=guest_id)
                    else:
                        res_item = {
                            'idempotency_key': key,
                            'status': 'error',
                            'code': 'missing_identifier',
                            'message': 'Either qr_token or guest_id must be provided.',
                        }
                        results.append(res_item)
                        continue
                except Guest.DoesNotExist:
                    res_item = {
                        'idempotency_key': key,
                        'status': 'error',
                        'code': 'not_found',
                        'message': 'Invalid QR code or guest not found.',
                    }
                    results.append(res_item)
                    continue
                except Exception as ex:
                    res_item = {
                        'idempotency_key': key,
                        'status': 'error',
                        'code': 'exception',
                        'message': str(ex),
                    }
                    results.append(res_item)
                    continue

                if guest.event.organizer_id != owning_id:
                    res_item = {
                        'idempotency_key': key,
                        'status': 'error',
                        'code': 'forbidden',
                        'message': 'Guest belongs to a different event or tenant.',
                    }
                    results.append(res_item)
                    continue

                # Capability check
                if request.user.is_staff_role:
                    is_supervisor = (
                        getattr(request.user, 'default_role', '') == 'supervisor'
                        and guest.event.is_supervised_by(request.user)
                    )
                    if not is_supervisor:
                        if guest.event.status == EventStatus.DRAFT:
                            res_item = {
                                'idempotency_key': key,
                                'status': 'error',
                                'code': 'draft_event',
                                'message': 'Cannot check in guests on a draft event.',
                            }
                            results.append(res_item)
                            continue

                        assignment = EventStaff.objects.filter(event=guest.event, staff=request.user).first()
                        req_cap = 'manual_checkin' if is_manual else 'scan_tickets'
                        if not assignment or not assignment.has_capability(req_cap):
                            res_item = {
                                'idempotency_key': key,
                                'status': 'error',
                                'code': 'missing_capability',
                                'message': f"You do not have the '{req_cap}' capability for this event.",
                            }
                            results.append(res_item)
                            continue

                # Parse scanned_at
                parsed_scanned_at = parse_datetime(scanned_at_raw) if scanned_at_raw else None
                if not parsed_scanned_at:
                    parsed_scanned_at = timezone.now()

                # Duplicate / conflict check
                existing_log = CheckInLog.objects.filter(guest=guest).order_by('scanned_at', 'timestamp').first()
                if guest.is_checked_in or existing_log:
                    existing_time = (existing_log.scanned_at or existing_log.timestamp) if existing_log else None
                    if existing_log and existing_time and parsed_scanned_at < existing_time:
                        # Earliest scanned_at wins! Update existing log to reflect the true earlier scan.
                        existing_log.scanned_at = parsed_scanned_at
                        existing_log.staff = request.user
                        if gate_name:
                            existing_log.gate_name = gate_name
                        existing_log.companions_count = comp_count
                        existing_log.save(update_fields=['scanned_at', 'staff', 'gate_name', 'companions_count'])
                        checked_in_guests.append(guest)
                        checked_in_logs.append(existing_log)
                        parent_event_ids.add(guest.event_id)
                        res_item = {
                            'idempotency_key': key,
                            'status': 'success',
                            'code': 'checkin_updated_earlier_scan',
                            'guest_id': guest.id,
                            'message': 'Checked in successfully (earlier scan recorded).',
                        }
                    else:
                        staff_name = ''
                        if existing_log and existing_log.staff:
                            staff_name = existing_log.staff.get_full_name() or existing_log.staff.email
                        orig_gate = existing_log.gate_name if existing_log else ''
                        orig_time = (
                            existing_log.scanned_at.isoformat() if (existing_log and existing_log.scanned_at)
                            else (existing_log.timestamp.isoformat() if existing_log else None)
                        )
                        res_item = {
                            'idempotency_key': key,
                            'status': 'duplicate',
                            'code': 'already_checked_in',
                            'guest_id': guest.id,
                            'message': 'Ticket already checked in.',
                            'staff_name': staff_name,
                            'gate_name': orig_gate,
                            'scanned_at': orig_time,
                        }
                    if key:
                        IdempotencyRecord.objects.update_or_create(
                            key=key,
                            defaults={
                                'endpoint': request.path,
                                'response_status': 200,
                                'response_data': res_item,
                            }
                        )
                    results.append(res_item)
                    continue

                if comp_count > guest.allowed_companions:
                    comp_count = guest.allowed_companions

                guest.is_checked_in = True
                guest.version = (guest.version or 1) + 1
                guest.save(update_fields=['is_checked_in', 'version', 'updated_at'])

                log = CheckInLog.objects.create(
                    guest=guest,
                    staff=request.user,
                    companions_count=comp_count,
                    gate_name=gate_name,
                    scanned_at=parsed_scanned_at,
                )

                checked_in_guests.append(guest)
                checked_in_logs.append(log)
                parent_event_ids.add(guest.event_id)

                res_item = {
                    'idempotency_key': key,
                    'status': 'success',
                    'code': 'checked_in',
                    'guest_id': guest.id,
                    'message': 'Checked in successfully.',
                }
                if key:
                    IdempotencyRecord.objects.update_or_create(
                        key=key,
                        defaults={
                            'endpoint': request.path,
                            'response_status': 200,
                            'response_data': res_item,
                        }
                    )
                results.append(res_item)

        touched_events = (
            list(Event.objects.filter(id__in=parent_event_ids))
            if len(parent_event_ids) > 1
            else []
        )
        envelope = create_mutation_envelope_for_instances(
            data={'results': results},
            upserted_instances=checked_in_guests + checked_in_logs + list(updated_passes_map.values()) + touched_events,
            user=request.user,
            parent_event_id=list(parent_event_ids)[0] if len(parent_event_ids) == 1 else None,
        )
        return Response(envelope, status=status.HTTP_200_OK)


class CheckInUndoView(APIView):
    """
    POST /api/events/check-in/undo/
    Body: {"guest_id": 123} or {"qr_token": "..."}
    Undoes a recent check-in.
    Regular staff window: within 60s of scan.
    Supervisors / Organizers: window unrestricted.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        owning_id = _owning_organizer_id(request.user)
        if owning_id is None:
            return Response(
                {"detail": "Only gate staff, supervisors, or the organizer can undo check-ins."},
                status=status.HTTP_403_FORBIDDEN,
            )

        guest_id = request.data.get('guest_id')
        qr_token = request.data.get('qr_token')

        if qr_token:
            guest = Guest.objects.filter(qr_token=qr_token).first()
        elif guest_id:
            guest = Guest.objects.filter(id=guest_id).first()
        else:
            return Response(
                {"detail": "Either guest_id or qr_token is required.", "code": "missing_parameter"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not guest:
            return Response({"detail": "Guest not found.", "code": "not_found"}, status=status.HTTP_404_NOT_FOUND)

        if guest.event.organizer_id != owning_id:
            return Response({"detail": "Forbidden.", "code": "forbidden"}, status=status.HTTP_403_FORBIDDEN)

        user = request.user
        is_organizer = (user.is_organizer_role or user.is_owner_role or user.is_admin_role)
        is_supervisor = (
            user.is_staff_role
            and getattr(user, 'default_role', '') == 'supervisor'
            and guest.event.is_supervised_by(user)
        )

        if not (is_organizer or is_supervisor):
            if user.is_staff_role:
                assignment = EventStaff.objects.filter(event=guest.event, staff=user).first()
                if not assignment or not (
                    assignment.has_capability('scan_tickets') or assignment.has_capability('manual_checkin')
                ):
                    return Response(
                        {"detail": "You do not have capability to undo check-ins for this event.", "code": "missing_capability"},
                        status=status.HTTP_403_FORBIDDEN,
                    )
            else:
                return Response({"detail": "Forbidden.", "code": "forbidden"}, status=status.HTTP_403_FORBIDDEN)

        if not guest.is_checked_in:
            return Response(
                {"detail": "Guest is not checked in.", "code": "not_checked_in"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        log = CheckInLog.objects.filter(guest=guest).order_by('-timestamp').first()

        # Check undo window for regular staff (60 seconds + 10s grace for network latency)
        if not (is_organizer or is_supervisor):
            if log:
                reference_time = log.scanned_at or log.timestamp
                elapsed = (timezone.now() - reference_time).total_seconds()
                if elapsed > 70:
                    return Response(
                        {
                            "detail": "Undo window has expired (60s limit). Please contact your supervisor.",
                            "code": "undo_window_expired",
                        },
                        status=status.HTTP_400_BAD_REQUEST,
                    )

        with transaction.atomic():
            guest.is_checked_in = False
            guest.version = (guest.version or 1) + 1
            guest.save(update_fields=['is_checked_in', 'version', 'updated_at'])

            log_id = log.id if log else None
            if log:
                log.delete()

            from sync.service import record_change
            record_change(
                entity='guests',
                object_id=guest.id,
                op=ChangeLog.Operation.UPSERT,
                version=guest.version,
                parent_event_id=guest.event_id,
            )
            if log_id:
                record_change(
                    entity='checkin_logs',
                    object_id=log_id,
                    op=ChangeLog.Operation.DELETE,
                    version=1,
                    parent_event_id=guest.event_id,
                )

        from sync.serializers import SyncRegistry
        from sync.service import get_current_cursor

        res_data = {
            "detail": "Check-in undone successfully.",
            "guest": GuestSerializer(guest).data,
        }
        changes = {
            'event_guests': SyncRegistry.serialize_instances('event_guests', [guest], user=user),
        }
        deleted = {
            'checkin_logs': [log_id] if log_id else [],
        }
        envelope = build_mutation_envelope(
            data=res_data,
            changes=changes,
            deleted=deleted,
            cursor=get_current_cursor(),
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class TaskViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    serializer_class = TaskSerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        user = self.request.user
        owning_id = _owning_organizer_id(user)
        if user.is_staff_role:
            if getattr(user, 'default_role', '') == 'supervisor':
                qs = Task.objects.filter(
                    Q(event__created_by=user) | Q(event__supervisors=user) | Q(event__assigned_staff=user)
                ).distinct()
            else:
                qs = Task.objects.filter(assigned_to=user, event__assigned_staff=user)
        elif user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            qs = Task.objects.filter(event__organizer_id=owning_id)
        else:
            return Task.objects.none()

        return qs.select_related('event', 'assigned_to', 'completed_by', 'created_by')

    def filter_queryset(self, queryset):
        user = self.request.user
        params = self.request.query_params

        # Event filter
        event_id = params.get('event')
        if event_id:
            try:
                queryset = queryset.filter(event_id=int(event_id))
            except (ValueError, TypeError):
                pass

        # Assignee filter: 'me', 'unassigned', or specific user id
        assigned_to_param = params.get('assigned_to')
        if assigned_to_param:
            if assigned_to_param == 'me':
                queryset = queryset.filter(assigned_to=user)
            elif assigned_to_param == 'unassigned':
                queryset = queryset.filter(assigned_to__isnull=True)
            else:
                try:
                    queryset = queryset.filter(assigned_to_id=int(assigned_to_param))
                except (ValueError, TypeError):
                    pass

        # Priority filter
        priority = params.get('priority')
        if priority in ('low', 'medium', 'high'):
            queryset = queryset.filter(priority=priority)

        # Due timeframe filter: 'today', 'this_week', 'none'
        due = params.get('due')
        if due == 'today':
            today = timezone.localdate()
            queryset = queryset.filter(due_at__date=today)
        elif due == 'this_week':
            today = timezone.localdate()
            queryset = queryset.filter(due_at__date__gte=today, due_at__date__lte=today + timezone.timedelta(days=7))
        elif due == 'none':
            queryset = queryset.filter(due_at__isnull=True)

        # Search filter with Arabic normalization
        search = params.get('search', '').strip()
        if search:
            from .text_utils import normalize_arabic_text
            normalized = normalize_arabic_text(search)
            queryset = queryset.filter(
                Q(title__icontains=search) | Q(title__icontains=normalized)
            )

        # Store filtered queryset before status filter for facet computation
        self._facets_queryset = queryset

        # Status filter: 'done', 'overdue', 'open'
        status_param = params.get('status')
        now = timezone.now()
        if status_param == 'done':
            queryset = queryset.filter(is_completed=True)
        elif status_param == 'overdue':
            queryset = queryset.filter(is_completed=False, due_at__isnull=False, due_at__lt=now)
        elif status_param == 'open':
            queryset = queryset.filter(
                Q(is_completed=False, due_at__isnull=True) | Q(is_completed=False, due_at__gte=now)
            )

        # Ordering
        ordering = params.get('ordering')
        if ordering in ('due_at', '-due_at', 'priority', '-priority', 'created_at', '-created_at'):
            queryset = queryset.order_by(ordering)
        else:
            queryset = queryset.order_by('due_at', '-priority', '-created_at')

        return queryset

    def list(self, request, *args, **kwargs):
        queryset = self.filter_queryset(self.get_queryset())

        now = timezone.now()
        facets_qs = getattr(self, '_facets_queryset', queryset)
        aggs = facets_qs.aggregate(
            open=Count('id', filter=Q(is_completed=False, due_at__isnull=True) | Q(is_completed=False, due_at__gte=now)),
            overdue=Count('id', filter=Q(is_completed=False, due_at__isnull=False, due_at__lt=now)),
            done=Count('id', filter=Q(is_completed=True)),
        )
        facets = {
            'open': aggs['open'] or 0,
            'overdue': aggs['overdue'] or 0,
            'done': aggs['done'] or 0,
        }

        page = self.paginate_queryset(queryset)
        if page is not None:
            serializer = self.get_serializer(page, many=True)
            response = self.get_paginated_response(serializer.data)
            response.data['facets'] = facets
            return response

        serializer = self.get_serializer(queryset, many=True)
        return Response({'results': serializer.data, 'facets': facets}, status=status.HTTP_200_OK)

    def perform_create(self, serializer):
        user = self.request.user
        event = serializer.validated_data.get('event')
        if user.is_staff_role:
            if getattr(user, 'default_role', '') == 'supervisor':
                if not (event and event.is_supervised_by(user)):
                    from rest_framework import exceptions
                    raise exceptions.PermissionDenied(
                        {"detail": "You can only create tasks for events you supervise.", "code": "supervisor_unauthorized_event"}
                    )
            else:
                from rest_framework import exceptions
                raise exceptions.PermissionDenied(
                    {"detail": "Staff members cannot create tasks.", "code": "staff_cannot_create_tasks"}
                )
        serializer.save(created_by=user, version=1)

    def perform_update(self, serializer):
        from rest_framework import exceptions
        user = self.request.user
        instance = serializer.instance

        # Concurrency check if expected_version provided in request
        expected_version = self.request.data.get('expected_version')
        if expected_version is not None and instance.version != int(expected_version):
            raise exceptions.ValidationError(
                {"detail": "Task was modified by another user. Please refresh and retry.", "code": "version_conflict"}
            )

        if user.is_staff_role:
            is_supervisor = (
                getattr(user, 'default_role', '') == 'supervisor'
                and instance.event.is_supervised_by(user)
            )
            if not is_supervisor:
                from .models import EventStaff
                assignment = EventStaff.objects.filter(event=instance.event, staff=user).first()
                if not assignment or not assignment.has_capability('complete_tasks'):
                    raise exceptions.PermissionDenied({
                        "detail": "You do not have the 'complete_tasks' capability for this event.",
                        "code": "missing_capability",
                    })

                # Regular staff may only modify is_completed
                allowed_keys = {'is_completed', 'expected_version'}
                for k in self.request.data.keys():
                    if k not in allowed_keys:
                        raise exceptions.PermissionDenied(
                            {"detail": "Staff members can only toggle task completion.", "code": "staff_cannot_edit_task_details"}
                        )

        new_completed = serializer.validated_data.get('is_completed', instance.is_completed)
        if new_completed and not instance.is_completed:
            serializer.save(completed_at=timezone.now(), completed_by=user)
        elif not new_completed and instance.is_completed:
            serializer.save(completed_at=None, completed_by=None)
        else:
            serializer.save()

    def perform_destroy(self, instance):
        user = self.request.user
        if user.is_staff_role:
            is_supervisor = (
                getattr(user, 'default_role', '') == 'supervisor'
                and instance.event.is_supervised_by(user)
            )
            if not is_supervisor:
                from rest_framework import exceptions
                raise exceptions.PermissionDenied(
                    {"detail": "Staff members cannot delete tasks.", "code": "staff_cannot_delete_tasks"}
                )
        super().perform_destroy(instance)

    @action(detail=True, methods=['post'])
    def complete(self, request, pk=None):
        task = self.get_object()
        user = request.user
        if user.is_staff_role:
            from .models import EventStaff
            assignment = EventStaff.objects.filter(event_id=task.event_id, staff=user).first()
            if not assignment or not assignment.has_capability('complete_tasks'):
                return Response(
                    {"detail": "You do not have the 'complete_tasks' capability for this event.", "code": "missing_capability"},
                    status=status.HTTP_403_FORBIDDEN,
                )

        from sync.service import record_change, get_current_cursor
        from sync.serializers import SyncRegistry
        from sync.models import ChangeLog

        if not task.is_completed:
            task.is_completed = True
            task.completed_at = timezone.now()
            task.completed_by = request.user
            task.version = (task.version or 1) + 1
            task.save(update_fields=['is_completed', 'completed_at', 'completed_by', 'version', 'updated_at'])

            record_change(
                entity='tasks',
                object_id=task.id,
                op=ChangeLog.Operation.UPSERT,
                version=task.version,
                parent_event_id=task.event_id,
            )

        changes = {
            'tasks': SyncRegistry.serialize_instances('tasks', [task], user=request.user)
        }
        if task.event_id:
            ev = Event.objects.filter(id=task.event_id).first()
            if ev:
                changes['events'] = SyncRegistry.serialize_instances('events', [ev], user=request.user)

        serializer = self.get_serializer(task)
        envelope = build_mutation_envelope(
            data=serializer.data,
            changes=changes,
            deleted={},
            cursor=get_current_cursor(),
        )
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'])
    def reopen(self, request, pk=None):
        task = self.get_object()
        user = request.user
        if user.is_staff_role:
            from .models import EventStaff
            assignment = EventStaff.objects.filter(event_id=task.event_id, staff=user).first()
            if not assignment or not assignment.has_capability('complete_tasks'):
                return Response(
                    {"detail": "You do not have the 'complete_tasks' capability for this event.", "code": "missing_capability"},
                    status=status.HTTP_403_FORBIDDEN,
                )

        from sync.service import record_change, get_current_cursor
        from sync.serializers import SyncRegistry
        from sync.models import ChangeLog

        if task.is_completed:
            task.is_completed = False
            task.completed_at = None
            task.completed_by = None
            task.version = (task.version or 1) + 1
            task.save(update_fields=['is_completed', 'completed_at', 'completed_by', 'version', 'updated_at'])

            record_change(
                entity='tasks',
                object_id=task.id,
                op=ChangeLog.Operation.UPSERT,
                version=task.version,
                parent_event_id=task.event_id,
            )

        changes = {
            'tasks': SyncRegistry.serialize_instances('tasks', [task], user=request.user)
        }
        if task.event_id:
            ev = Event.objects.filter(id=task.event_id).first()
            if ev:
                changes['events'] = SyncRegistry.serialize_instances('events', [ev], user=request.user)

        serializer = self.get_serializer(task)
        envelope = build_mutation_envelope(
            data=serializer.data,
            changes=changes,
            deleted={},
            cursor=get_current_cursor(),
        )
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-update-status')
    def bulk_update_status(self, request):
        """
        Bulk updates completion status of multiple tasks.
        Body: { "ids": [1, 2], "is_completed": true }
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        is_completed = request.data.get('is_completed')
        if is_completed is None:
            return Response({"is_completed": ["This field is required (boolean)."]}, status=status.HTTP_400_BAD_REQUEST)
        is_completed = bool(is_completed)

        tasks = list(self.get_queryset().filter(id__in=clean_ids))
        if not tasks:
            return Response({"updated_count": 0, "updated_ids": []}, status=status.HTTP_200_OK)

        now = timezone.now()
        parent_event_ids = set()
        updated_ids = [t.id for t in tasks]

        with transaction.atomic():
            for t in tasks:
                t.is_completed = is_completed
                t.completed_at = now if is_completed else None
                t.completed_by = request.user if is_completed else None
                t.version = (t.version or 1) + 1
                t.save(update_fields=['is_completed', 'completed_at', 'completed_by', 'version', 'updated_at'])
                if t.event_id:
                    parent_event_ids.add(t.event_id)

            try:
                from sync.service import record_changes_bulk
                record_changes_bulk([
                    {
                        'entity': 'tasks',
                        'object_id': t.id,
                        'op': 'upsert',
                        'version': t.version,
                        'parent_event_id': t.event_id,
                    }
                    for t in tasks
                ])
            except Exception:
                pass

        resp_data = {
            "updated_count": len(updated_ids),
            "updated_ids": updated_ids,
            "is_completed": is_completed,
        }

        try:
            from sync.serializers import SyncRegistry
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            changes = {
                'tasks': SyncRegistry.serialize_instances('tasks', tasks, user=request.user)
            }
            if parent_event_ids:
                events = list(Event.objects.filter(id__in=parent_event_ids))
                if events:
                    changes['events'] = SyncRegistry.serialize_instances('events', events, user=request.user)

            envelope = build_mutation_envelope(
                data=resp_data,
                changes=changes,
                deleted={},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-delete')
    def bulk_delete(self, request):
        """
        Bulk deletes multiple tasks within the active tenant schema. Organizer/Owner only.
        """
        user = request.user
        if user.is_staff_role:
            if getattr(user, 'default_role', '') != 'supervisor':
                return Response({"detail": "Staff members cannot delete tasks."}, status=status.HTTP_403_FORBIDDEN)

        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        tasks = list(self.get_queryset().filter(id__in=clean_ids))
        if not tasks:
            return Response({"deleted_count": 0, "deleted_ids": []}, status=status.HTTP_200_OK)

        deleted_ids = [t.id for t in tasks]
        with transaction.atomic():
            Task.objects.filter(id__in=deleted_ids).delete()
            try:
                from sync.service import record_changes_bulk
                record_changes_bulk([
                    {
                        'entity': 'tasks',
                        'object_id': tid,
                        'op': 'delete',
                        'version': 1,
                    }
                    for tid in deleted_ids
                ])
            except Exception:
                pass

        resp_data = {
            "deleted_count": len(deleted_ids),
            "deleted_ids": deleted_ids,
        }
        try:
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            envelope = build_mutation_envelope(
                data=resp_data,
                changes={},
                deleted={'tasks': deleted_ids},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)


class StaffShiftViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    serializer_class = StaffShiftSerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        user = self.request.user
        owning_id = _owning_organizer_id(user)
        if user.is_staff_role:
            return StaffShift.objects.filter(staff=user)
        elif user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            qs = StaffShift.objects.filter(event__organizer_id=owning_id)
            event_id = self.request.query_params.get('event')
            if event_id:
                qs = qs.filter(event_id=event_id)
            return qs
        return StaffShift.objects.none()


class GeoSearchView(APIView):
    """
    Proxies geocoding requests to Photon (OSM data).
    Authenticated owner/organizer only; throttled to 30 requests/min per user.
    Never returns 500 on upstream failure (returns degraded: True).
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        user = request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response(
                {"detail": "Only organizers or owners can search places."},
                status=status.HTTP_403_FORBIDDEN,
            )

        # Rate limiting: 30 requests per minute per user
        from django.core.cache import cache
        cache_key = f"geo_search_rate_{user.pk}"
        count = cache.get(cache_key, 0)
        if count >= 30:
            return Response(
                {"detail": "Too many requests. Please wait a minute before trying again."},
                status=status.HTTP_429_TOO_MANY_REQUESTS,
            )
        cache.set(cache_key, count + 1, timeout=60)

        query = request.query_params.get('q', '').strip()
        if len(query) < 3:
            return Response({"results": [], "degraded": False}, status=status.HTTP_200_OK)

        lat = None
        lng = None
        lat_param = request.query_params.get('lat')
        lng_param = request.query_params.get('lng') or request.query_params.get('lon')
        if lat_param and lng_param:
            try:
                lat = float(lat_param)
                lng = float(lng_param)
            except (ValueError, TypeError):
                pass

        limit = 5
        limit_param = request.query_params.get('limit')
        if limit_param:
            try:
                limit = int(limit_param)
            except (ValueError, TypeError):
                pass

        from .geo import GeoSearchProvider
        provider = GeoSearchProvider()
        result = provider.search(query=query, lat=lat, lng=lng, limit=limit)
        return Response(result, status=status.HTTP_200_OK)


class EventHostViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    """
    CRUD for EventHost contacts (`event_pass` events).
    Strictly restricted to Organizer / Owner / Admin roles; gate staff never access host contacts.
    """
    serializer_class = EventHostSerializer
    permission_classes = [permissions.IsAuthenticated, IsOrganizerOrOwner]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        user = self.request.user
        owning_id = _owning_organizer_id(user)
        if owning_id is None and not (user.is_owner_role or user.is_admin_role):
            return EventHost.objects.none()
        qs = EventHost.objects.select_related('event')
        if owning_id is not None:
            qs = qs.filter(event__organizer_id=owning_id)
        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(event_id=event_id)
        return qs

    def perform_create(self, serializer):
        event = serializer.validated_data['event']
        owning_id = _owning_organizer_id(self.request.user)
        if owning_id is not None and event.organizer_id != owning_id:
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied('Event belongs to another organizer.')
        serializer.save(version=1)


class EventPassViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    """
    CRUD + rotate/revoke/mark-sent actions for EventPass.
    """
    serializer_class = EventPassSerializer
    permission_classes = [permissions.IsAuthenticated, IsSupervisorOrOrganizer]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        user = self.request.user
        if user.is_staff_role:
            if getattr(user, 'default_role', '') == 'supervisor':
                qs = EventPass.objects.filter(
                    Q(event__created_by=user) | Q(event__supervisors=user) | Q(event__assigned_staff=user)
                ).distinct()
            else:
                qs = EventPass.objects.filter(
                    event__event_staff_assignments__staff=user,
                    event__event_staff_assignments__response_status='accepted',
                ).exclude(event__status=EventStatus.DRAFT).distinct()
        elif user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            owning_id = _owning_organizer_id(user)
            qs = EventPass.objects.all()
            if owning_id is not None:
                qs = qs.filter(event__organizer_id=owning_id)
        else:
            return EventPass.objects.none()

        qs = qs.select_related('event', 'host')
        event_id = self.request.query_params.get('event')
        if event_id:
            qs = qs.filter(event_id=event_id)
        return qs

    def perform_create(self, serializer):
        event = serializer.validated_data['event']
        owning_id = _owning_organizer_id(self.request.user)
        if owning_id is not None and event.organizer_id != owning_id:
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied('Event belongs to another organizer.')
        serializer.save(version=1)

    @action(detail=True, methods=['post'], url_path='rotate')
    def rotate(self, request, pk=None):
        """Issues a new UUID token, moves current token -> previous_token, keeps entered_count."""
        import uuid as uuid_lib
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        event_pass = self.get_object()
        with transaction.atomic():
            locked = EventPass.objects.select_for_update().select_related('event').get(pk=event_pass.pk)
            locked.previous_token = locked.token
            locked.token = uuid_lib.uuid4()
            locked.version = (locked.version or 1) + 1
            locked.save(update_fields=['previous_token', 'token', 'version', 'updated_at'])

        envelope = create_mutation_envelope_for_instances(
            data=EventPassSerializer(locked, context={'request': request}).data,
            upserted_instances=[locked],
            user=request.user,
            parent_event_id=locked.event_id,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='revoke')
    def revoke(self, request, pk=None):
        """Revokes a pass (idempotent if already revoked)."""
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        event_pass = self.get_object()
        with transaction.atomic():
            locked = EventPass.objects.select_for_update().select_related('event').get(pk=event_pass.pk)
            if locked.revoked_at is None:
                locked.revoked_at = timezone.now()
                locked.version = (locked.version or 1) + 1
                locked.save(update_fields=['revoked_at', 'version', 'updated_at'])

        envelope = create_mutation_envelope_for_instances(
            data=EventPassSerializer(locked, context={'request': request}).data,
            upserted_instances=[locked],
            user=request.user,
            parent_event_id=locked.event_id,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='mark-sent')
    def mark_sent(self, request, pk=None):
        """Stamps card_sent_at idempotently."""
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        event_pass = self.get_object()
        with transaction.atomic():
            locked = EventPass.objects.select_for_update().select_related('event').get(pk=event_pass.pk)
            if locked.card_sent_at is None:
                locked.card_sent_at = timezone.now()
                locked.version = (locked.version or 1) + 1
                locked.save(update_fields=['card_sent_at', 'version', 'updated_at'])

        envelope = create_mutation_envelope_for_instances(
            data=EventPassSerializer(locked, context={'request': request}).data,
            upserted_instances=[locked],
            user=request.user,
            parent_event_id=locked.event_id,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)
