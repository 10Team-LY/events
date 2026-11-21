from datetime import timedelta
from django.db.models import Count, Q, Sum
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from events.models import (
    Event, EventStatus, Venue, Table, EventGuest, Task, StaffShift
)
from guests.models import Guest, GuestGroup, GuestGroupMembership
from accounts.models import User
from notifications.models import Notification
from .service import get_current_cursor, is_cursor_expired
from .serializers import SyncRegistry
from .models import ChangeLog


SYNC_DIRECTORY_FULL_LIMIT = 3000
SYNC_EVENT_GUESTS_WINDOW_DAYS = 30
SYNC_EVENTS_PAST_DAYS = 90
SYNC_EVENTS_FUTURE_DAYS = 365
DEFAULT_CHANGES_LIMIT = 500
MAX_CHANGES_LIMIT = 2000


class BootstrapSyncView(APIView):
    """
    GET /api/sync/bootstrap/
    Returns full snapshot scoped to the authenticated user's role and tenant schema.
    Strictly authenticated via JWT Bearer token.
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        is_staff = getattr(user, 'is_staff_role', False) or (getattr(user, 'role', '') == 'staff')
        tenant_slug = str(request.tenant.slug) if hasattr(request, 'tenant') and hasattr(request.tenant, 'slug') else ''

        cursor = get_current_cursor()
        now = timezone.now()
        server_time = now.isoformat()
        events_window_start = now - timedelta(days=SYNC_EVENTS_PAST_DAYS)
        events_window_end = now + timedelta(days=SYNC_EVENTS_FUTURE_DAYS)

        if is_staff:
            # Gate staff: Scoped strictly to assigned events only within sync window
            events_qs = Event.objects.filter(
                is_active=True,
                assigned_staff=user,
                date__gte=events_window_start,
                date__lte=events_window_end,
            )
            venues_qs = Venue.objects.filter(events__in=events_qs).distinct()
            tables_qs = Table.objects.filter(event__in=events_qs)
            event_guests_qs = EventGuest.objects.filter(event__in=events_qs)
            tasks_qs = Task.objects.filter(
                assigned_to=user,
                event__in=events_qs,
            )
            shifts_qs = StaffShift.objects.filter(
                Q(staff=user) | Q(event__in=events_qs)
            ).distinct()
            notifications_qs = Notification.objects.filter(recipient=user).order_by('-created_at')[:100]

            payload = {
                'cursor': cursor,
                'server_time': server_time,
                'tenant_slug': tenant_slug,
                'directory_mode': 'disabled',
                'directory_total': 0,
                'data': {
                    'venues': SyncRegistry.serialize_instances('venues', venues_qs, user=user),
                    'events': SyncRegistry.serialize_instances('events', events_qs, user=user),
                    'tables': SyncRegistry.serialize_instances('tables', tables_qs, user=user),
                    'guests': [],
                    'guest_groups': [],
                    'guest_group_memberships': [],
                    'event_guests': SyncRegistry.serialize_instances('event_guests', event_guests_qs, user=user),
                    'tasks': SyncRegistry.serialize_instances('tasks', tasks_qs, user=user),
                    'staff_shifts': SyncRegistry.serialize_instances('staff_shifts', shifts_qs, user=user),
                    'staff': [],
                    'notifications': SyncRegistry.serialize_instances('notifications', notifications_qs, user=user),
                }
            }
            return Response(payload, status=status.HTTP_200_OK)

        # Organizer / Owner / Admin: Full tenant data within sync window
        # Tier 1
        venues_qs = Venue.objects.filter(is_active=True)
        events_qs = Event.objects.filter(
            is_active=True,
            date__gte=events_window_start,
            date__lte=events_window_end,
        )
        groups_qs = GuestGroup.objects.annotate(member_count=Count('memberships'))
        memberships_qs = GuestGroupMembership.objects.all()
        tables_qs = Table.objects.all()
        tasks_qs = Task.objects.all()
        shifts_qs = StaffShift.objects.all()

        # Tier 2: Directory guests
        total_directory_guests = Guest.objects.filter(is_active=True).count()
        if total_directory_guests <= SYNC_DIRECTORY_FULL_LIMIT:
            directory_mode = 'full'
            guests_qs = Guest.objects.filter(is_active=True).prefetch_related('groups')
            serialized_guests = SyncRegistry.serialize_instances('guests', guests_qs, user=user)
        else:
            directory_mode = 'paged'
            serialized_guests = []

        # Tier 3: Event guests (Live + within window)
        now = timezone.now()
        window_end = now + timedelta(days=SYNC_EVENT_GUESTS_WINDOW_DAYS)
        active_events = events_qs.filter(
            Q(status=EventStatus.LIVE) |
            Q(status=EventStatus.UPCOMING, date__lte=window_end)
        )
        event_guests_qs = EventGuest.objects.filter(event__in=active_events)

        payload = {
            'cursor': cursor,
            'server_time': server_time,
            'tenant_slug': tenant_slug,
            'directory_mode': directory_mode,
            'directory_total': total_directory_guests,
            'data': {
                'venues': SyncRegistry.serialize_instances('venues', venues_qs, user=user),
                'events': SyncRegistry.serialize_instances('events', events_qs, user=user),
                'tables': SyncRegistry.serialize_instances('tables', tables_qs, user=user),
                'guests': serialized_guests,
                'guest_groups': SyncRegistry.serialize_instances('guest_groups', groups_qs, user=user),
                'guest_group_memberships': SyncRegistry.serialize_instances('guest_group_memberships', memberships_qs, user=user),
                'event_guests': SyncRegistry.serialize_instances('event_guests', event_guests_qs, user=user),
                'tasks': SyncRegistry.serialize_instances('tasks', tasks_qs, user=user),
                'staff_shifts': SyncRegistry.serialize_instances('staff_shifts', shifts_qs, user=user),
                'staff': SyncRegistry.serialize_instances('staff', User.objects.filter(role=User.Role.STAFF), user=user),
                'notifications': SyncRegistry.serialize_instances('notifications', Notification.objects.filter(recipient=user).order_by('-created_at')[:100], user=user),
            }
        }
        return Response(payload, status=status.HTTP_200_OK)


class ChangesSyncView(APIView):
    """
    GET /api/sync/changes/?since=<cursor>&limit=500
    Returns delta changes since the specified cursor.
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        since_param = request.query_params.get('since')
        if since_param is None:
            return Response(
                {'detail': 'Query parameter "since" is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            since = int(since_param)
        except (ValueError, TypeError):
            return Response(
                {'detail': 'Query parameter "since" must be an integer.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Check cursor expiration
        if is_cursor_expired(since):
            return Response(
                {'detail': 'Sync cursor has expired. Client must re-bootstrap.', 'code': 'cursor_expired'},
                status=status.HTTP_410_GONE,
            )

        try:
            limit = int(request.query_params.get('limit', DEFAULT_CHANGES_LIMIT))
            limit = min(max(1, limit), MAX_CHANGES_LIMIT)
        except (ValueError, TypeError):
            limit = DEFAULT_CHANGES_LIMIT

        logs = list(ChangeLog.objects.filter(seq__gt=since).order_by('seq')[:limit])
        if not logs:
            current_cursor = get_current_cursor()
            return Response({
                'cursor': max(since, current_cursor),
                'has_more': False,
                'changes': {},
                'deleted': {},
            }, status=status.HTTP_200_OK)

        new_cursor = logs[-1].seq
        has_more = ChangeLog.objects.filter(seq__gt=new_cursor).exists()

        is_staff = getattr(user, 'is_staff_role', False) or (getattr(user, 'role', '') == 'staff')

        # Partition changes into upserts and deletes per entity
        upserts_by_entity = {}
        deleted_by_entity = {}

        for log in logs:
            entity = log.entity
            if is_staff and entity in ('guests', 'guest_groups', 'guest_group_memberships', 'staff'):
                # Staff have no access to directory, groups, or staff management
                continue

            if log.op == ChangeLog.Operation.DELETE:
                deleted_by_entity.setdefault(entity, set()).add(log.object_id)
                if entity in upserts_by_entity:
                    upserts_by_entity[entity].discard(log.object_id)
            else:
                upserts_by_entity.setdefault(entity, set()).add(log.object_id)
                if entity in deleted_by_entity:
                    deleted_by_entity[entity].discard(log.object_id)

        # Serialize upserted objects
        changes_data = {}
        for entity, obj_ids in upserts_by_entity.items():
            if not obj_ids:
                continue
            entity_info = SyncRegistry.ENTITIES.get(entity)
            if not entity_info:
                continue
            model_cls = entity_info['model']
            qs = model_cls.objects.filter(id__in=obj_ids)

            # Role-scoping for staff
            if is_staff:
                if entity == 'events':
                    qs = qs.filter(assigned_staff=user)
                elif entity == 'event_guests':
                    qs = qs.filter(event__assigned_staff=user)
                elif entity == 'venues':
                    qs = qs.filter(events__assigned_staff=user).distinct()
                elif entity == 'tables':
                    qs = qs.filter(event__assigned_staff=user)
                elif entity == 'tasks':
                    qs = qs.filter(assigned_to=user, event__assigned_staff=user)
                elif entity == 'staff_shifts':
                    qs = qs.filter(Q(staff=user) | Q(event__assigned_staff=user)).distinct()

            if entity == 'notifications':
                qs = qs.filter(recipient=user)

            if entity == 'guest_groups':
                qs = qs.annotate(member_count=Count('memberships'))

            serialized = SyncRegistry.serialize_instances(entity, qs, user=user)
            if serialized:
                changes_data[entity] = serialized

        # Format deleted dict
        deleted_data = {
            entity: list(ids) for entity, ids in deleted_by_entity.items() if ids
        }

        tenant_slug = str(request.tenant.slug) if hasattr(request, 'tenant') and hasattr(request.tenant, 'slug') else ''

        return Response({
            'cursor': new_cursor,
            'tenant_slug': tenant_slug,
            'has_more': has_more,
            'changes': changes_data,
            'deleted': deleted_data,
        }, status=status.HTTP_200_OK)
