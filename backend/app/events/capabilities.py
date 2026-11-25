"""
Staff Capabilities and Role Presets Module for GuestFlow.

Capabilities are granular, server-enforced permission keys assigned per EventStaff:
- scan_tickets: Gate QR scanning & check-in sync
- manual_checkin: Manual guest check-in override
- view_guests: View attendee list (phones masked unless view_phone_numbers)
- view_phone_numbers: Unmasked guest phone numbers
- edit_rsvp: Manual RSVP status changes
- seat_guests: Move guests between tables
- complete_tasks: Complete assigned tasks for the event
"""

CAP_SCAN_TICKETS = 'scan_tickets'
CAP_MANUAL_CHECKIN = 'manual_checkin'
CAP_VIEW_GUESTS = 'view_guests'
CAP_VIEW_PHONE_NUMBERS = 'view_phone_numbers'
CAP_EDIT_RSVP = 'edit_rsvp'
CAP_SEAT_GUESTS = 'seat_guests'
CAP_COMPLETE_TASKS = 'complete_tasks'

# Supervisor Event Management Capabilities
CAP_CREATE_EVENTS = 'create_events'
CAP_EDIT_OWN_EVENTS = 'edit_own_events'
CAP_MANAGE_EVENT_GUESTS = 'manage_event_guests'
CAP_MANAGE_EVENT_STAFF = 'manage_event_staff'
CAP_MANAGE_EVENT_TABLES = 'manage_event_tables'
CAP_MANAGE_EVENT_TASKS = 'manage_event_tasks'
CAP_VIEW_EVENT_REPORTS = 'view_event_reports'

ALL_CAPABILITIES = [
    CAP_SCAN_TICKETS,
    CAP_MANUAL_CHECKIN,
    CAP_VIEW_GUESTS,
    CAP_VIEW_PHONE_NUMBERS,
    CAP_EDIT_RSVP,
    CAP_SEAT_GUESTS,
    CAP_COMPLETE_TASKS,
    CAP_CREATE_EVENTS,
    CAP_EDIT_OWN_EVENTS,
    CAP_MANAGE_EVENT_GUESTS,
    CAP_MANAGE_EVENT_STAFF,
    CAP_MANAGE_EVENT_TABLES,
    CAP_MANAGE_EVENT_TASKS,
    CAP_VIEW_EVENT_REPORTS,
]

ROLE_PRESETS = {
    'gate_scanner': [
        CAP_SCAN_TICKETS,
        CAP_MANUAL_CHECKIN,
        CAP_VIEW_GUESTS,
    ],
    'reception': [
        CAP_VIEW_GUESTS,
        CAP_MANUAL_CHECKIN,
        CAP_EDIT_RSVP,
        CAP_SEAT_GUESTS,
    ],
    'usher': [
        CAP_VIEW_GUESTS,
        CAP_SEAT_GUESTS,
    ],
    'supervisor': list(ALL_CAPABILITIES),
}

ROLE_METADATA = {
    'gate_scanner': {
        'name_en': 'Gate Scanner',
        'name_ar': 'ماسح البوابة',
        'description_en': 'Scans attendee tickets at entrances and performs manual lookups.',
        'description_ar': 'مسح تذاكر الحضور عند البوابات وإجراء التحقق اليدوي.',
    },
    'reception': {
        'name_en': 'Reception',
        'name_ar': 'الاستقبال',
        'description_en': 'Welcomes guests, manages RSVPs, and assigns seating.',
        'description_ar': 'استقبال الضيوف وتعديل تأكيد الحضور وتوجيه الطاولات.',
    },
    'usher': {
        'name_en': 'Usher',
        'name_ar': 'المشرف الداخلي (منظم مقاعد)',
        'description_en': 'Guides guests to tables and manages seating changes.',
        'description_ar': 'إرشاد الضيوف إلى طاولاتهم وإدارة ترتيبات الجلوس.',
    },
    'supervisor': {
        'name_en': 'Supervisor',
        'name_ar': 'مشرف عام',
        'description_en': 'Can create and supervise events, manage attendees, seating, gate staff, and view reports.',
        'description_ar': 'يمكنه إنشاء الفعاليات والإشراف عليها، وإدارة الحضور والمقاعد وموظفي البوابة، وعرض التقارير.',
    },
}


def get_preset_capabilities(role: str) -> list:
    """Returns the capability list for a role preset, defaulting to gate_scanner."""
    return list(ROLE_PRESETS.get(role, ROLE_PRESETS['gate_scanner']))


def validate_capabilities(capabilities: list) -> list:
    """Filters and validates capability keys against the approved catalog."""
    if not isinstance(capabilities, (list, tuple, set)):
        return []
    valid_set = set(ALL_CAPABILITIES)
    return [cap for cap in capabilities if cap in valid_set]
