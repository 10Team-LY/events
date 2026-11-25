"""
Role and Granular Permission Registry for GuestFlow.

Encapsulates permission definitions, role-to-permission mappings,
and permission resolution logic in accordance with SOLID principles (SRP, OCP).
"""

from typing import List, Optional


class PermissionCode:
    # Home & Dashboard
    DASHBOARD_READ = "dashboard.read"

    # Events
    EVENTS_READ = "events.read"
    EVENTS_WRITE = "events.write"

    # Guests & Attendance
    GUESTS_READ = "guests.read"
    GUESTS_WRITE = "guests.write"
    GUESTS_EXPORT = "guests.export"

    # Tasks & Duties
    TASKS_READ = "tasks.read"
    TASKS_WRITE = "tasks.write"

    # Staff & Team
    STAFF_READ = "staff.read"
    STAFF_MANAGE = "staff.manage"

    # Analytics
    ANALYTICS_READ = "analytics.read"

    # Settings & Workspace Configuration
    SETTINGS_READ = "settings.read"
    SETTINGS_WRITE = "settings.write"


# Standard Owner permissions (all platform & workspace features)
OWNER_PERMISSIONS: List[str] = [
    PermissionCode.DASHBOARD_READ,
    PermissionCode.EVENTS_READ,
    PermissionCode.EVENTS_WRITE,
    PermissionCode.GUESTS_READ,
    PermissionCode.GUESTS_WRITE,
    PermissionCode.GUESTS_EXPORT,
    PermissionCode.TASKS_READ,
    PermissionCode.TASKS_WRITE,
    PermissionCode.STAFF_READ,
    PermissionCode.STAFF_MANAGE,
    PermissionCode.ANALYTICS_READ,
    PermissionCode.SETTINGS_READ,
    PermissionCode.SETTINGS_WRITE,
]

# Standard Staff permissions (restricted gate & check-in features)
STAFF_PERMISSIONS: List[str] = [
    PermissionCode.DASHBOARD_READ,
    PermissionCode.EVENTS_READ,
    PermissionCode.GUESTS_READ,
    PermissionCode.GUESTS_WRITE,
    PermissionCode.TASKS_READ,
]

# Supervisor Staff permissions (event creation, management, tasks, checkin; excludes staff.manage, venues, analytics, settings)
SUPERVISOR_STAFF_PERMISSIONS: List[str] = [
    PermissionCode.DASHBOARD_READ,
    PermissionCode.EVENTS_READ,
    PermissionCode.EVENTS_WRITE,
    PermissionCode.GUESTS_READ,
    PermissionCode.GUESTS_WRITE,
    PermissionCode.TASKS_READ,
    PermissionCode.TASKS_WRITE,
]


class RolePermissionsService:
    """
    Service responsible for normalizing roles and resolving permissions for users.
    Adheres to Open/Closed Principle: extensible for custom user overrides or DB permissions.
    """

    ROLE_PERMISSIONS_MAP = {
        'owner': OWNER_PERMISSIONS,
        'organizer': OWNER_PERMISSIONS,
        'admin': OWNER_PERMISSIONS,
        'staff': STAFF_PERMISSIONS,
    }

    @classmethod
    def normalize_role(cls, role: Optional[str]) -> str:
        """
        Normalizes internal database roles ('organizer', 'admin', 'staff', 'owner')
        to client-facing standard roles ('owner', 'staff', 'admin').
        """
        if not role:
            return 'staff'
        clean_role = role.strip().lower()
        if clean_role in ('organizer', 'owner'):
            return 'owner'
        if clean_role == 'admin':
            return 'admin'
        if clean_role == 'staff':
            return 'staff'
        return clean_role

    @classmethod
    def get_user_permissions(cls, user) -> List[str]:
        """
        Returns the ordered list of permission strings assigned to the user.
        """
        if not user:
            return []

        # Superuser / platform admin receives all owner permissions
        if getattr(user, 'is_superuser', False) or getattr(user, 'is_admin_role', False):
            return list(OWNER_PERMISSIONS)

        user_role = getattr(user, 'role', None)
        normalized = cls.normalize_role(user_role)
        if normalized == 'staff' and getattr(user, 'default_role', '') == 'supervisor':
            return list(SUPERVISOR_STAFF_PERMISSIONS)
        permissions = cls.ROLE_PERMISSIONS_MAP.get(normalized, STAFF_PERMISSIONS)
        return list(permissions)

    @classmethod
    def has_permission(cls, user, permission_code: str) -> bool:
        """
        Checks if a user possesses a specific granular permission.
        """
        return permission_code in cls.get_user_permissions(user)
