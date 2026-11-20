from datetime import timedelta
from django.db.models import Count, Q
from django.utils import timezone
from rest_framework import permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Venue, Event, Guest, Task, StaffShift, EventStatus
from .permissions import _owning_organizer_id
from .serializers import EventSerializer, TaskSerializer, StaffShiftSerializer


class DashboardView(APIView):
    """
    GET /api/events/dashboard/
    Single aggregated endpoint minimizing network round-trips for the mobile Home Dashboard.
    Provides:
      - hub_summary: High-level KPI summary for the top 2-column Hub Tiles (Events & Venues).
      - event: Details of the selected (or default) event.
      - counts & percentages: Attendee & check-in metrics.
      - needs_attention: Urgent alerts (e.g. pending RSVPs, unconfirmed VIPs).
      - my_tasks: Active tasks assigned to the authenticated user.
      - my_shift: Staff shift for today (if assigned).
      - quick_actions: Permitted quick actions.
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        user = request.user
        now = timezone.now()
        today = timezone.localdate()

        # 1. Accessible events query based on role
        if user.is_staff_role:
            accessible_events = user.assigned_events.exclude(status=EventStatus.DRAFT).select_related('venue')
        else:
            owning_id = _owning_organizer_id(user)
            accessible_events = Event.objects.filter(organizer_id=owning_id).select_related('venue')

        # 2. Hub Summary: Events KPI & Countdown (drafts strictly excluded from hub tile counts)
        published_events = accessible_events.exclude(status=EventStatus.DRAFT)
        upcoming_events_qs = published_events.filter(status='upcoming')
        upcoming_count = upcoming_events_qs.count()
        total_events_count = published_events.count()

        # Find the next relevant event: either live right now or upcoming, closest to now
        next_event = (
            published_events.filter(status__in=['live', 'upcoming'])
            .order_by('-status', 'date')
            .first()
        )
        if not next_event:
            # Fallback to nearest upcoming or recent event
            next_event = published_events.order_by('-date').first()

        next_event_data = None
        if next_event:
            event_local_date = timezone.localtime(next_event.date).date()
            days_remaining = (event_local_date - today).days

            next_event_data = {
                "id": next_event.id,
                "title": next_event.title,
                "date": next_event.date.isoformat(),
                "status": next_event.status,
                "days_remaining": days_remaining,
                "is_live": next_event.status == 'live',
            }

        hub_summary = {
            "events": {
                "upcoming_count": upcoming_count,
                "total_count": total_events_count,
                "next_event": next_event_data,
            }
        }

        # Add drafts summary for organizers/owners
        if not user.is_staff_role:
            drafts_qs = accessible_events.filter(status=EventStatus.DRAFT)
            drafts_count = drafts_qs.count()
            latest_draft = drafts_qs.order_by('-updated_at').first()
            hub_summary["drafts"] = {
                "count": drafts_count,
                "latest_draft_id": latest_draft.id if latest_draft else None,
                "latest_draft_step": latest_draft.wizard_step if latest_draft else None,
                "latest_draft_title": latest_draft.title if latest_draft else None,
            }

        # Venues KPI: Owner / Organizer only (omitted for Staff)
        if user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            venues_qs = Venue.objects.all()
            total_active_venues = venues_qs.filter(is_active=True).count()
            venues_without_location = venues_qs.filter(
                is_active=True
            ).filter(Q(latitude__isnull=True) | Q(longitude__isnull=True)).count()

            hub_summary["venues"] = {
                "total_active": total_active_venues,
                "without_location": venues_without_location,
            }

        # 3. Selected event resolution (?event=<id>)
        event_id = request.query_params.get('event')
        selected_event = None
        if event_id:
            try:
                selected_event = accessible_events.filter(id=int(event_id)).first()
            except (ValueError, TypeError):
                selected_event = None

        if not selected_event:
            # Default to next event, live event, or first accessible
            selected_event = next_event or accessible_events.first()

        # 4. Event Attendee Metrics & Alerts (if an event is selected)
        event_data = None
        counts = {
            "total_invited": 0,
            "confirmed": 0,
            "awaiting": 0,
            "declined": 0,
            "checked_in": 0,
        }
        percentages = {
            "confirmed_pct": 0.0,
            "checked_in_pct": 0.0,
        }
        needs_attention = []

        if selected_event:
            event_data = EventSerializer(selected_event).data

            guests_qs = Guest.objects.filter(event=selected_event)
            guest_aggregates = guests_qs.aggregate(
                total=Count('id'),
                confirmed=Count('id', filter=Q(rsvp_status='confirmed')),
                awaiting=Count('id', filter=Q(rsvp_status='pending')),
                declined=Count('id', filter=Q(rsvp_status='declined')),
                checked_in=Count('id', filter=Q(is_checked_in=True)),
            )

            total_invited = guest_aggregates['total'] or 0
            confirmed = guest_aggregates['confirmed'] or 0
            awaiting = guest_aggregates['awaiting'] or 0
            declined = guest_aggregates['declined'] or 0
            checked_in = guest_aggregates['checked_in'] or 0

            confirmed_pct = (confirmed / total_invited * 100.0) if total_invited > 0 else 0.0
            checked_in_pct = (checked_in / confirmed * 100.0) if confirmed > 0 else (
                (checked_in / total_invited * 100.0) if total_invited > 0 else 0.0
            )

            counts = {
                "total_invited": total_invited,
                "confirmed": confirmed,
                "awaiting": awaiting,
                "declined": declined,
                "checked_in": checked_in,
            }
            percentages = {
                "confirmed_pct": round(confirmed_pct, 1),
                "checked_in_pct": round(checked_in_pct, 1),
            }

            # Needs Attention items
            if awaiting > 0:
                needs_attention.append({
                    "id": "pending_rsvp",
                    "title": f"{awaiting} Invitations Pending",
                    "description": "Guests have not yet responded to invitations.",
                    "severity": "warning",
                    "type": "rsvp",
                })

            unseated_vip = guests_qs.filter(
                rsvp_status='confirmed',
                table__isnull=True
            ).count()
            if unseated_vip > 0:
                needs_attention.append({
                    "id": "unseated_guests",
                    "title": f"{unseated_vip} Confirmed Guests Unassigned",
                    "description": "Confirmed guests without assigned tables.",
                    "severity": "info",
                    "type": "seating",
                })

        # 5. Tasks metrics & aggregation for hub_summary and dashboard
        owning_id = _owning_organizer_id(user)
        if user.is_staff_role:
            tasks_qs = Task.objects.filter(assigned_to=user)
            if selected_event:
                tasks_qs = tasks_qs.filter(event=selected_event)
            staff_aggs = tasks_qs.aggregate(
                my_open=Count('id', filter=Q(is_completed=False, due_at__isnull=True) | Q(is_completed=False, due_at__gte=now)),
                my_overdue=Count('id', filter=Q(is_completed=False, due_at__isnull=False, due_at__lt=now)),
            )
            next_due_task = tasks_qs.filter(is_completed=False).order_by('due_at').first()
            hub_summary["tasks"] = {
                "my_open_count": staff_aggs['my_open'] or 0,
                "my_overdue_count": staff_aggs['my_overdue'] or 0,
                "next_due": {
                    "id": next_due_task.id,
                    "title": next_due_task.title,
                    "due_at": next_due_task.due_at.isoformat() if next_due_task.due_at else None,
                    "priority": next_due_task.priority,
                } if next_due_task else None,
            }
            if (staff_aggs['my_overdue'] or 0) > 0:
                needs_attention.append({
                    "id": "overdue_tasks",
                    "title": f"{staff_aggs['my_overdue']} Tasks Overdue",
                    "description": "Tasks that have passed their deadline.",
                    "severity": "danger",
                    "type": "tasks",
                    "actions": ["mark_done"],
                })
        else:
            tasks_qs = Task.objects.filter(event__organizer_id=owning_id)
            if selected_event:
                tasks_qs = tasks_qs.filter(event=selected_event)
            owner_aggs = tasks_qs.aggregate(
                team_total=Count('id'),
                team_done=Count('id', filter=Q(is_completed=True)),
                overdue_count=Count('id', filter=Q(is_completed=False, due_at__isnull=False, due_at__lt=now)),
            )
            hub_summary["tasks"] = {
                "team_total": owner_aggs['team_total'] or 0,
                "team_done": owner_aggs['team_done'] or 0,
                "overdue_count": owner_aggs['overdue_count'] or 0,
            }
            if (owner_aggs['overdue_count'] or 0) > 0:
                needs_attention.append({
                    "id": "overdue_tasks",
                    "title": f"{owner_aggs['overdue_count']} Overdue Tasks",
                    "description": "Team tasks that require attention.",
                    "severity": "danger",
                    "type": "tasks",
                    "actions": ["mark_done", "reassign"],
                })

        # Return active user tasks for fast list view
        my_tasks_qs = Task.objects.filter(assigned_to=user)
        if selected_event:
            my_tasks_qs = my_tasks_qs.filter(event=selected_event)
        tasks_data = TaskSerializer(my_tasks_qs[:10], many=True).data

        # 6. Staff Shift for today
        shift_data = None
        if user.is_staff_role and selected_event:
            shift = StaffShift.objects.filter(
                staff=user,
                event=selected_event,
                start_time__date__lte=today,
                end_time__date__gte=today,
            ).first()
            if shift:
                shift_data = StaffShiftSerializer(shift).data

        # 7. Quick Actions catalog
        quick_actions = ["scan_ticket", "gate_lookup", "venue_info"]
        if user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            quick_actions = ["create_venue", "create_event", "add_task"] + quick_actions

        return Response(
            {
                "hub_summary": hub_summary,
                "event": event_data,
                "counts": counts,
                "percentages": percentages,
                "needs_attention": needs_attention,
                "my_tasks": tasks_data,
                "my_shift": shift_data,
                "quick_actions": quick_actions,
            },
            status=status.HTTP_200_OK,
        )

