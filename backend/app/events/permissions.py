from rest_framework import permissions


def _owning_organizer_id(user):
    """The Organizer id whose events this user (Organizer or Staff) belongs to."""
    if user.is_organizer_role:
        return user.id
    if user.is_staff_role:
        return user.created_by_id
    return None


class IsOrganizerOrOwner(permissions.BasePermission):
    """Strictly restricts access to Organizer, Owner, or Admin roles."""

    def has_permission(self, request, view):
        user = request.user
        return bool(
            user
            and user.is_authenticated
            and (user.is_organizer_role or user.is_owner_role or user.is_admin_role)
        )

    def has_object_permission(self, request, view, obj):
        if not self.has_permission(request, view):
            return False
        event = obj if hasattr(obj, 'organizer') else getattr(obj, 'event', None)
        if not event:
            return True
        return _owning_organizer_id(request.user) == event.organizer_id or request.user.is_owner_role or request.user.is_admin_role


class IsOrganizerOrStaffReadOnly(permissions.BasePermission):
    """
    - Organizer: full CRUD, but only on events/tables/guests under events
      THEY created.
    - Staff: read-only, scoped to events created by the Organizer who
      created that Staff account. Staff also gets write access ONLY
      through the dedicated check-in action (handled separately in the view).
    """

    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated)

    def has_object_permission(self, request, view, obj):
        event = obj if hasattr(obj, 'organizer') else obj.event
        owning_id = _owning_organizer_id(request.user)
        if owning_id != event.organizer_id:
            return False
        if request.user.is_staff_role:
            return request.method in permissions.SAFE_METHODS
        return True


class IsOrganizerOrStaffVenuePermission(permissions.BasePermission):
    """
    - Organizer / Owner / Admin: Full CRUD on venues within the tenant schema.
    - Staff: Read-only access to venues associated with their assigned events.
    """

    def has_permission(self, request, view):
        if not (request.user and request.user.is_authenticated):
            return False
        if request.user.is_staff_role:
            return request.method in permissions.SAFE_METHODS
        return True

    def has_object_permission(self, request, view, obj):
        if request.user.is_staff_role:
            if request.method not in permissions.SAFE_METHODS:
                return False
            return obj.events.filter(assigned_staff=request.user).exists()
        return True


class IsSupervisorOrOrganizer(permissions.BasePermission):
    """
    - Organizer / Owner / Admin: Full CRUD on events within the tenant schema.
    - Staff:
      - If default_role == 'supervisor' or has 'create_events' capability:
        - Can create events (POST).
        - Can update, publish, cancel, delete (if 0 guests) ONLY events they created or supervise (event.is_supervised_by(user)).
        - Cannot access or modify other supervisors' events.
      - Regular Staff:
        - Read-only on assigned active events (excluding drafts). No create, update, or delete.
    """

    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        if user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            return True
        if not user.is_staff_role:
            return False

        if request.method in permissions.SAFE_METHODS:
            return True

        # Write operations (POST, etc.)
        if getattr(user, 'default_role', '') == 'supervisor':
            return True

        return False

    def has_object_permission(self, request, view, obj):
        user = request.user
        if user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            return True
        if not user.is_staff_role:
            return False

        event = obj if hasattr(obj, 'status') and hasattr(obj, 'organizer') else getattr(obj, 'event', None)
        if not event:
            return False

        if request.method in permissions.SAFE_METHODS:
            if getattr(user, 'default_role', '') == 'supervisor':
                return event.is_supervised_by(user) or event.assigned_staff.filter(id=user.id).exists()
            return event.assigned_staff.filter(id=user.id).exists() and event.status != 'draft'

        # Write operations (PUT, PATCH, DELETE)
        if getattr(user, 'default_role', '') == 'supervisor':
            return event.is_supervised_by(user)

        return False


class HasEventCapability(permissions.BasePermission):
    """
    Enforces that staff users possess a specific capability on an Event's EventStaff assignment.
    Organizers, owners, and admins always pass.
    Supervisors can act on drafts they created/supervise. Regular staff never see or act on draft events.
    """
    required_capability = None

    def __init__(self, required_capability=None):
        if required_capability:
            self.required_capability = required_capability

    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        if user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            return True
        if not user.is_staff_role:
            return False

        cap = getattr(view, 'required_capability', self.required_capability)
        if not cap:
            return True

        # Resolve event id from view kwargs or query parameters
        event_id = (
            view.kwargs.get('event_id')
            or view.kwargs.get('event_pk')
            or view.kwargs.get('pk')
            or request.query_params.get('event')
            or (request.data.get('event') if isinstance(request.data, dict) else None)
        )
        if not event_id:
            return True

        from .models import EventStaff, EventStatus, Event
        if getattr(user, 'default_role', '') == 'supervisor':
            event = Event.objects.filter(id=event_id, is_active=True).first()
            if event and event.is_supervised_by(user):
                assignment = EventStaff.objects.filter(event_id=event_id, staff_id=user.id).first()
                if assignment:
                    return assignment.has_capability(cap)
                return True
            return False

        assignment = EventStaff.objects.filter(
            event_id=event_id,
            staff_id=user.id,
            event__is_active=True,
        ).exclude(event__status=EventStatus.DRAFT).first()

        if not assignment:
            return False

        return assignment.has_capability(cap)

    def has_object_permission(self, request, view, obj):
        user = request.user
        if user.is_organizer_role or user.is_owner_role or user.is_admin_role:
            return True
        if not user.is_staff_role:
            return False

        from .models import EventStatus
        event = obj if hasattr(obj, 'status') and hasattr(obj, 'organizer') else getattr(obj, 'event', None)
        if not event or not event.is_active:
            return False

        if getattr(user, 'default_role', '') == 'supervisor':
            if event.is_supervised_by(user):
                cap = getattr(view, 'required_capability', self.required_capability)
                if not cap:
                    return True
                assignment = event.event_staff_assignments.filter(staff_id=user.id).first()
                if assignment:
                    return assignment.has_capability(cap)
                return True
            return False

        if event.status == EventStatus.DRAFT:
            return False

        cap = getattr(view, 'required_capability', self.required_capability)
        if not cap:
            return True

        assignment = event.event_staff_assignments.filter(staff_id=user.id).first()
        if not assignment:
            return False

        return assignment.has_capability(cap)
