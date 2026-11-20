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

ALL_CAPABILITIES = [
    CAP_SCAN_TICKETS,
    CAP_MANUAL_CHECKIN,
    CAP_VIEW_GUESTS,
    CAP_VIEW_PHONE_NUMBERS,
    CAP_EDIT_RSVP,
    CAP_SEAT_GUESTS,
    CAP_COMPLETE_TASKS,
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
        'description_en': 'Full operations access including tasks, phones, and table management.',
        'description_ar': 'صلاحيات تشغيلية كاملة تشمل إدارة المهام وأرقام الهواتف والطاولات.',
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
