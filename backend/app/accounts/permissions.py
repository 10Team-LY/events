from rest_framework import permissions


class IsAdmin(permissions.BasePermission):
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.is_admin_role)


class IsOrganizer(permissions.BasePermission):
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.is_organizer_role)


class CanManageUsers(permissions.BasePermission):
    """
    Now that each Organizer's company is its own Postgres schema
    (django-tenants), an Organizer can ONLY ever query/see users within
    their own schema — there is no other tenant's data to accidentally
    leak into the queryset, Postgres enforces that at the connection level.

    - Organizer accounts are no longer created through this endpoint —
      that now happens via POST /api/tenants/register/ on the public
      domain (see tenants app), which provisions a new schema and its
      first Organizer user together.
    - Organizer: can create/update/delete Staff accounts within their own
      schema, and view their own profile.
    - Staff: read-only access to their own profile.
    - Admin: only exists in the public schema, where this viewset has no
      Staff/Organizer to manage — Admin instead uses /api/tenants/ to see
      and manage subscribers.
    """

    def has_permission(self, request, view):
        if not (request.user and request.user.is_authenticated):
            return False
        if view.action == 'create':
            target_role = request.data.get('role')
            return request.user.is_organizer_role and target_role == 'staff'
        return True

    def has_object_permission(self, request, view, obj):
        if request.user.is_organizer_role:
            return obj == request.user or obj.created_by_id == request.user.id
        # Staff (and Admin, who has nothing to manage here) can only see themselves
        return obj == request.user