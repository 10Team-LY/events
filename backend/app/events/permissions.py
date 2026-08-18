from rest_framework import permissions


def _owning_organizer_id(user):
    """The Organizer id whose events this user (Organizer or Staff) belongs to."""
    if user.is_organizer_role:
        return user.id
    if user.is_staff_role:
        return user.created_by_id
    return None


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