from datetime import timedelta
from django.db.models import Count, Q, Sum
from django.utils import timezone
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from events.models import (
    Event, EventStatus, Venue, Table, EventGuest, Task, StaffShift,
    EventStaff, CheckInLog, EventHost, EventPass,
)
from guests.models import Guest, GuestGroup, GuestGroupMembership
from accounts.models import User
from notifications.models import Notification, NotificationWatermark
from .service import get_current_cursor, is_cursor_expired
from .serializers import SyncRegistry
from .models import ChangeLog


def _get_unseen_notification_count(user):
    watermark = NotificationWatermark.objects.filter(user=user).first()
    if watermark and watermark.last_seen_at:
        return Notification.objects.filter(recipient=user, created_at__gt=watermark.last_seen_at).count()
    return Notification.objects.filter(recipient=user).count()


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
        tenant = getattr(request, 'tenant', None)
        if tenant is not None and getattr(tenant, 'deletion_requested_at', None) is not None:
            return Response(
                {'detail': 'Workspace is unavailable.', 'code': 'token_revoked'},
                status=status.HTTP_401_UNAUTHORIZED,
            )
        user = request.user
        is_staff = getattr(user, 'is_staff_role', False) or (getattr(user, 'role', '') == 'staff')
        tenant_slug = str(request.tenant.slug) if hasattr(request, 'tenant') and hasattr(request.tenant, 'slug') else ''

        cursor = get_current_cursor()
        now = timezone.now()
        server_time = now.isoformat()
        events_window_start = now - timedelta(days=SYNC_EVENTS_PAST_DAYS)
        events_window_end = now + timedelta(days=SYNC_EVENTS_FUTURE_DAYS)

        if is_staff:
            is_supervisor = getattr(user, 'default_role', '') == 'supervisor'
            if is_supervisor:
                events_qs = Event.objects.filter(
                    Q(created_by=user) | Q(supervisors=user) | Q(assigned_staff=user) | Q(staff_shifts__staff=user),
                    is_active=True,
                ).distinct()
                venues_qs = Venue.objects.filter(is_active=True)
                # Read-only directory guests for attendee selection in wizard
                directory_guests_qs = Guest.objects.filter(is_active=True).prefetch_related('groups')
                serialized_guests = SyncRegistry.serialize_instances('guests', directory_guests_qs, user=user)
                directory_mode = 'full'
                directory_total = directory_guests_qs.count()
                tasks_qs = Task.objects.filter(
                    Q(event__in=events_qs) | Q(assigned_to=user)
                ).distinct()
                event_staff_qs = EventStaff.objects.filter(
                    event__in=events_qs
                ).select_related('staff')
            else:
                events_qs = Event.objects.filter(
                    Q(event_staff_assignments__staff=user, event_staff_assignments__response_status='accepted') | Q(staff_shifts__staff=user),
                    is_active=True,
                ).exclude(status=EventStatus.DRAFT).distinct()
                venues_qs = Venue.objects.filter(events__in=events_qs).distinct()
                serialized_guests = []
                directory_mode = 'disabled'
                directory_total = 0
                tasks_qs = Task.objects.filter(
                    assigned_to=user,
                    event__in=events_qs,
                )
                event_staff_qs = EventStaff.objects.filter(
                    Q(staff=user) | Q(event__in=events_qs)
                ).select_related('staff').distinct()

            tables_qs = Table.objects.filter(event__in=events_qs)
            event_guests_qs = EventGuest.objects.filter(event__in=events_qs)
            shifts_qs = StaffShift.objects.filter(
                Q(staff=user) | Q(event__in=events_qs)
            ).distinct()
            event_passes_qs = EventPass.objects.filter(event__in=events_qs).select_related('event')
            checkin_logs_qs = CheckInLog.objects.filter(
                Q(guest__event__in=events_qs) | Q(event_pass__event__in=events_qs)
            ).select_related('guest', 'event_pass', 'staff')[:500]
            notifications_qs = Notification.objects.filter(recipient=user).order_by('-created_at')[:20]

            payload = {
                'cursor': cursor,
                'server_time': server_time,
                'tenant_slug': tenant_slug,
                'directory_mode': directory_mode,
                'directory_total': directory_total,
                'notif_unseen_count': _get_unseen_notification_count(user),
                'data': {
                    'venues': SyncRegistry.serialize_instances('venues', venues_qs, user=user),
                    'events': SyncRegistry.serialize_instances('events', events_qs, user=user),
                    'tables': SyncRegistry.serialize_instances('tables', tables_qs, user=user),
                    'guests': serialized_guests,
                    'guest_groups': [],
                    'guest_group_memberships': [],
                    'event_guests': SyncRegistry.serialize_instances('event_guests', event_guests_qs, user=user),
                    'tasks': SyncRegistry.serialize_instances('tasks', tasks_qs, user=user),
                    'staff_shifts': SyncRegistry.serialize_instances('staff_shifts', shifts_qs, user=user),
                    'event_staff': SyncRegistry.serialize_instances('event_staff', event_staff_qs, user=user),
                    'event_hosts': [],
                    'event_passes': SyncRegistry.serialize_instances('event_passes', event_passes_qs, user=user),
                    'checkin_logs': SyncRegistry.serialize_instances('checkin_logs', checkin_logs_qs, user=user),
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
        event_staff_qs = EventStaff.objects.all().select_related('staff')
        event_hosts_qs = EventHost.objects.all()
        event_passes_qs = EventPass.objects.all().select_related('event', 'host')
        checkin_logs_qs = CheckInLog.objects.all().select_related('guest', 'event_pass', 'staff')[:500]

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
            'notif_unseen_count': _get_unseen_notification_count(user),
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
                'event_staff': SyncRegistry.serialize_instances('event_staff', event_staff_qs, user=user),
                'event_hosts': SyncRegistry.serialize_instances('event_hosts', event_hosts_qs, user=user),
                'event_passes': SyncRegistry.serialize_instances('event_passes', event_passes_qs, user=user),
                'checkin_logs': SyncRegistry.serialize_instances('checkin_logs', checkin_logs_qs, user=user),
                'staff': SyncRegistry.serialize_instances('staff', User.objects.filter(role=User.Role.STAFF), user=user),
                'notifications': SyncRegistry.serialize_instances('notifications', Notification.objects.filter(recipient=user).order_by('-created_at')[:20], user=user),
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
        tenant = getattr(request, 'tenant', None)
        if tenant is not None and getattr(tenant, 'deletion_requested_at', None) is not None:
            return Response(
                {'detail': 'Workspace is unavailable.', 'code': 'token_revoked'},
                status=status.HTTP_401_UNAUTHORIZED,
            )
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
        is_supervisor = is_staff and getattr(user, 'default_role', '') == 'supervisor'

        # Partition changes into upserts and deletes per entity
        upserts_by_entity = {}
        deleted_by_entity = {}

        for log in logs:
            entity = log.entity
            if is_staff and entity in ('guest_groups', 'guest_group_memberships', 'staff', 'event_hosts'):
                # Staff never sync groups, staff management, or EventHost contacts/phones
                continue
            if is_staff and not is_supervisor and entity == 'guests':
                # Regular staff have no access to directory contacts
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
                if is_supervisor:
                    if entity == 'events':
                        qs = qs.filter(Q(created_by=user) | Q(supervisors=user) | Q(assigned_staff=user) | Q(staff_shifts__staff=user)).distinct()
                    elif entity == 'event_guests':
                        qs = qs.filter(Q(event__created_by=user) | Q(event__supervisors=user) | Q(event__assigned_staff=user) | Q(event__staff_shifts__staff=user)).distinct()
                    elif entity == 'tables':
                        qs = qs.filter(Q(event__created_by=user) | Q(event__supervisors=user) | Q(event__assigned_staff=user) | Q(event__staff_shifts__staff=user)).distinct()
                    elif entity == 'tasks':
                        qs = qs.filter(Q(event__created_by=user) | Q(event__supervisors=user) | Q(assigned_to=user)).distinct()
                    elif entity == 'staff_shifts':
                        qs = qs.filter(Q(event__created_by=user) | Q(event__supervisors=user) | Q(staff=user) | Q(event__assigned_staff=user)).distinct()
                    elif entity == 'event_staff':
                        qs = qs.filter(Q(event__created_by=user) | Q(event__supervisors=user) | Q(staff=user) | Q(event__assigned_staff=user)).distinct()
                    elif entity == 'event_passes':
                        qs = qs.filter(Q(event__created_by=user) | Q(event__supervisors=user) | Q(event__assigned_staff=user) | Q(event__staff_shifts__staff=user)).distinct()
                    elif entity == 'checkin_logs':
                        qs = qs.filter(
                            Q(guest__event__created_by=user) | Q(guest__event__supervisors=user) | Q(guest__event__assigned_staff=user) | Q(guest__event__staff_shifts__staff=user) |
                            Q(event_pass__event__created_by=user) | Q(event_pass__event__supervisors=user) | Q(event_pass__event__assigned_staff=user) | Q(event_pass__event__staff_shifts__staff=user)
                        ).distinct()
                else:
                    accepted_event_q = Q(event_staff_assignments__staff=user, event_staff_assignments__response_status='accepted') | Q(staff_shifts__staff=user)
                    if entity == 'events':
                        qs = qs.filter(accepted_event_q).exclude(status=EventStatus.DRAFT).distinct()
                    elif entity == 'event_guests':
                        qs = qs.filter(Q(event__event_staff_assignments__staff=user, event__event_staff_assignments__response_status='accepted') | Q(event__staff_shifts__staff=user)).distinct()
                    elif entity == 'venues':
                        qs = qs.filter(Q(events__event_staff_assignments__staff=user, events__event_staff_assignments__response_status='accepted') | Q(events__staff_shifts__staff=user)).distinct()
                    elif entity == 'tables':
                        qs = qs.filter(Q(event__event_staff_assignments__staff=user, event__event_staff_assignments__response_status='accepted') | Q(event__staff_shifts__staff=user)).distinct()
                    elif entity == 'tasks':
                        qs = qs.filter(assigned_to=user).filter(Q(event__event_staff_assignments__staff=user, event__event_staff_assignments__response_status='accepted') | Q(event__staff_shifts__staff=user)).distinct()
                    elif entity == 'staff_shifts':
                        qs = qs.filter(Q(staff=user) | Q(event__event_staff_assignments__staff=user, event__event_staff_assignments__response_status='accepted')).distinct()
                    elif entity == 'event_staff':
                        qs = qs.filter(Q(staff=user) | Q(event__event_staff_assignments__staff=user, event__event_staff_assignments__response_status='accepted')).distinct()
                    elif entity == 'event_passes':
                        qs = qs.filter(Q(event__event_staff_assignments__staff=user, event__event_staff_assignments__response_status='accepted') | Q(event__staff_shifts__staff=user)).exclude(event__status=EventStatus.DRAFT).distinct()
                    elif entity == 'checkin_logs':
                        qs = qs.filter(
                            Q(guest__event__event_staff_assignments__staff=user, guest__event__event_staff_assignments__response_status='accepted') |
                            Q(guest__event__staff_shifts__staff=user) |
                            Q(event_pass__event__event_staff_assignments__staff=user, event_pass__event__event_staff_assignments__response_status='accepted') |
                            Q(event_pass__event__staff_shifts__staff=user)
                        ).distinct()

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
            'notif_unseen_count': _get_unseen_notification_count(user),
            'has_more': has_more,
            'changes': changes_data,
            'deleted': deleted_data,
        }, status=status.HTTP_200_OK)
