import uuid
from datetime import time, timedelta
from django.conf import settings
from django.db import models
from django.db.models import Q
from django.utils import timezone


def generate_qr_token():
    """Legacy helper preserved for migration 0002 compatibility."""
    return str(uuid.uuid4())


class EventStatus(models.TextChoices):
    DRAFT = 'draft', 'Draft'
    UPCOMING = 'upcoming', 'Upcoming'
    LIVE = 'live', 'Live'
    FINISHED = 'finished', 'Finished'
    CANCELLED = 'cancelled', 'Cancelled'


class TaskPriority(models.TextChoices):
    LOW = 'low', 'Low'
    MEDIUM = 'medium', 'Medium'
    HIGH = 'high', 'High'


class TaskSource(models.TextChoices):
    MANUAL = 'manual', 'Manual'
    SUGGESTED = 'suggested', 'Suggested'


class TaskStatus(models.TextChoices):
    OPEN = 'open', 'Open'
    OVERDUE = 'overdue', 'Overdue'
    DONE = 'done', 'Done'


class RSVPStatus(models.TextChoices):
    PENDING = 'pending', 'Pending'
    CONFIRMED = 'confirmed', 'Confirmed'
    DECLINED = 'declined', 'Declined'


class RSVPSource(models.TextChoices):
    MANUAL = 'manual', 'Manual'
    WHATSAPP = 'whatsapp', 'WhatsApp'
    PUBLIC_LINK = 'public_link', 'Public Link'


class WhatsAppStatus(models.TextChoices):
    NOT_SENT = 'not_sent', 'Not Sent'
    QUEUED = 'queued', 'Queued'
    SENT = 'sent', 'Sent'
    DELIVERED = 'delivered', 'Delivered'
    READ = 'read', 'Read'
    FAILED = 'failed', 'Failed'


class GuestSource(models.TextChoices):
    MANUAL = 'manual', 'Manual'
    IMPORT = 'import', 'Import'
    GROUP = 'group', 'Group'
    PREVIOUS_EVENT = 'previous_event', 'Previous Event'


class AccessMode(models.TextChoices):
    EVENT_PASS = 'event_pass', 'Event Pass'
    PERSONAL_INVITES = 'personal_invites', 'Personal Invites'


class CheckInSource(models.TextChoices):
    SCAN = 'scan', 'Scan'
    MANUAL = 'manual', 'Manual'


class Venue(models.Model):
    name = models.CharField(max_length=200)
    name_normalized = models.CharField(max_length=200, blank=True, db_index=True)
    description = models.TextField(blank=True)
    address = models.CharField(max_length=300)
    city = models.CharField(max_length=100, blank=True, default='')
    latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    maps_url = models.URLField(max_length=500, blank=True)
    place_id = models.CharField(max_length=255, blank=True, default='')
    maps_source_url = models.URLField(max_length=500, blank=True, default='')
    location_source = models.CharField(
        max_length=20,
        choices=[('pin', 'Pin'), ('gps', 'GPS'), ('link', 'Link')],
        blank=True,
        default='',
    )
    location_confirmed_at = models.DateTimeField(null=True, blank=True)
    capacity = models.PositiveIntegerField(null=True, blank=True)
    contact_phone = models.CharField(max_length=30, blank=True)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_venue'
        ordering = ['name']
        constraints = [
            models.UniqueConstraint(
                fields=['name', 'city'],
                name='unique_venue_name_city',
            ),
        ]

    def __str__(self):
        if self.city:
            return f"{self.name} ({self.city})"
        return self.name

    def save(self, *args, **kwargs):
        from .text_utils import normalize_arabic_text
        self.name_normalized = normalize_arabic_text(self.name)
        super().save(*args, **kwargs)

    @property
    def directions_urls(self):
        from .maps import build_directions_urls
        return build_directions_urls(self.latitude, self.longitude, self.place_id)

    @property
    def directions_url_google(self):
        return self.directions_urls['directions_url_google']

    @property
    def directions_url_apple(self):
        return self.directions_urls['directions_url_apple']

    @property
    def directions_url_waze(self):
        return self.directions_urls['directions_url_waze']

    @property
    def view_url_google(self):
        return self.directions_urls['view_url_google']


class Event(models.Model):
    """
    An event belongs to one Organizer. Since each Organizer has their own
    Postgres schema (django-tenants), there is only ever one Organizer's
    events in this table at query time — but we still keep the FK so an
    Organizer's Staff (also in the same schema) can be scoped to only the
    events THAT organizer created.
    """
    organizer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='events',
        limit_choices_to={'role': 'organizer'},
    )
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='created_events',
    )
    supervisors = models.ManyToManyField(
        settings.AUTH_USER_MODEL,
        related_name='supervised_events',
        blank=True,
    )
    assigned_staff = models.ManyToManyField(
        settings.AUTH_USER_MODEL,
        through='EventStaff',
        through_fields=('event', 'staff'),
        related_name='assigned_events',
        blank=True,
    )
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    date = models.DateTimeField()
    ends_at = models.DateTimeField(null=True, blank=True)
    expected_guests = models.PositiveIntegerField(default=0)
    details_changed_after_invite = models.BooleanField(default=False)
    cancelled_at = models.DateTimeField(null=True, blank=True)
    cancel_reason = models.TextField(blank=True)
    venue = models.ForeignKey(
        Venue,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='events',
    )
    venue_name = models.CharField(max_length=200)
    venue_address = models.CharField(max_length=300, blank=True)
    is_active = models.BooleanField(default=True)
    status = models.CharField(
        max_length=20,
        choices=EventStatus.choices,
        default=EventStatus.UPCOMING,
        db_index=True,
    )
    access_mode = models.CharField(
        max_length=30,
        choices=AccessMode.choices,
        default=AccessMode.PERSONAL_INVITES,
        db_index=True,
    )
    invitation_config = models.JSONField(default=dict, blank=True)
    send_window_start = models.TimeField(default=time(9, 0))
    send_window_end = models.TimeField(default=time(22, 0))
    send_timezone = models.CharField(max_length=64, default='Africa/Tripoli')
    wizard_step = models.PositiveSmallIntegerField(default=1)
    published_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_event'
        ordering = ['-date']
        # Note: In multi-tenant PostgreSQL (django-tenants), btree_gist extension cannot be
        # reliably loaded across tenant schemas without cluster-level superuser grants.
        # As planned per spec, venue conflict prevention is authoritatively guaranteed via
        # select_for_update() row locking on Venue during event publish, with half-open [start, end)
        # overlap validation in availability_service.py.

    def __str__(self):
        return f"{self.title} ({self.date:%Y-%m-%d})"

    @property
    def is_draft(self):
        return self.status == EventStatus.DRAFT

    def is_supervised_by(self, user):
        if not user or not user.is_authenticated:
            return False
        if getattr(user, 'is_organizer_role', False) or getattr(user, 'is_owner_role', False) or getattr(user, 'is_admin_role', False):
            return True
        return self.created_by_id == user.id or self.supervisors.filter(id=user.id).exists()

    @property
    def is_live(self):
        return self.status == EventStatus.LIVE

    @property
    def is_upcoming(self):
        return self.status == EventStatus.UPCOMING

    @property
    def is_finished(self):
        return self.status == EventStatus.FINISHED

    @property
    def starts_at(self):
        return self.date

    @starts_at.setter
    def starts_at(self, value):
        self.date = value

    @property
    def duration(self):
        if self.date and self.ends_at:
            return self.ends_at - self.date
        return None

    @property
    def duration_minutes(self):
        if self.date and self.ends_at:
            return int((self.ends_at - self.date).total_seconds() // 60)
        return None

    @property
    def effective_venue_name(self):
        if self.venue and self.venue.name:
            return self.venue.name
        return self.venue_name

    def save(self, *args, **kwargs):
        if self.date and not self.ends_at:
            self.ends_at = self.date + timedelta(hours=4)
        if self.venue and not self.venue_name:
            self.venue_name = self.venue.name
        if self.venue and not self.venue_address and self.venue.address:
            self.venue_address = self.venue.address
        super().save(*args, **kwargs)

    @property
    def effective_venue_address(self):
        if self.venue and self.venue.address:
            return self.venue.address
        return self.venue_address

    @property
    def effective_maps_url(self):
        if self.venue and self.venue.maps_url:
            return self.venue.maps_url
        return None

    @property
    def effective_latitude(self):
        if self.venue and self.venue.latitude is not None:
            return self.venue.latitude
        return None

    @property
    def effective_longitude(self):
        if self.venue and self.venue.longitude is not None:
            return self.venue.longitude
        return None

    @property
    def event_guests(self):
        return self.guests


class Table(models.Model):
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='tables')
    table_number = models.CharField(max_length=20)
    name = models.CharField(max_length=100, blank=True, default='')
    capacity = models.PositiveIntegerField(default=8)
    shape = models.CharField(
        max_length=20,
        choices=[('round', 'Round'), ('rect', 'Rectangular')],
        default='round',
    )
    zone = models.CharField(max_length=100, blank=True, default='')
    pos_x = models.FloatField(null=True, blank=True)
    pos_y = models.FloatField(null=True, blank=True)
    created_at = models.DateTimeField(default=timezone.now)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_table'
        unique_together = ('event', 'table_number')
        ordering = ['table_number']

    def __str__(self):
        return f"Table {self.table_number} ({self.name or self.shape}) — {self.event.title}"

    @property
    def seated_count(self):
        """Universal seat accounting: declined=0, confirmed=1+confirmed_comp, pending=1+allowed_comp."""
        from .seating_service import calculate_party_seats
        total = 0
        for g in self.guests.all():
            total += calculate_party_seats(g.rsvp_status, g.confirmed_companions, g.allowed_companions)
        return total

    @property
    def available_seats(self):
        return max(0, self.capacity - self.seated_count)

    @property
    def is_full(self):
        return self.seated_count >= self.capacity

    @property
    def event_guests(self):
        return self.guests


class EventGuest(models.Model):
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='guests')
    guest = models.ForeignKey(
        'guests.Guest',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='event_attendances',
    )
    table = models.ForeignKey(
        Table, on_delete=models.SET_NULL, null=True, blank=True, related_name='guests'
    )
    seat_locked = models.BooleanField(default=False)

    snapshot_name = models.CharField(max_length=150)
    snapshot_phone = models.CharField(max_length=20)
    allowed_companions = models.PositiveIntegerField(default=0)
    confirmed_companions = models.PositiveIntegerField(default=0)

    qr_token = models.UUIDField(
        default=uuid.uuid4, unique=True, editable=False, db_index=True,
    )
    rsvp_token = models.UUIDField(
        default=uuid.uuid4, unique=True, editable=False, db_index=True,
    )

    rsvp_status = models.CharField(
        max_length=20,
        choices=RSVPStatus.choices,
        default=RSVPStatus.PENDING,
        db_index=True,
    )
    rsvp_source = models.CharField(
        max_length=20,
        choices=RSVPSource.choices,
        default=RSVPSource.MANUAL,
    )
    rsvp_sent_at = models.DateTimeField(null=True, blank=True)
    rsvp_responded_at = models.DateTimeField(null=True, blank=True)

    whatsapp_status = models.CharField(
        max_length=20,
        choices=WhatsAppStatus.choices,
        default=WhatsAppStatus.NOT_SENT,
        db_index=True,
    )
    whatsapp_error = models.TextField(blank=True)
    whatsapp_sent_at = models.DateTimeField(null=True, blank=True)
    whatsapp_delivered_at = models.DateTimeField(null=True, blank=True)
    whatsapp_read_at = models.DateTimeField(null=True, blank=True)
    whatsapp_failed_at = models.DateTimeField(null=True, blank=True)
    do_not_message = models.BooleanField(default=False, db_index=True)
    opted_out_at = models.DateTimeField(null=True, blank=True)

    source = models.CharField(
        max_length=20,
        choices=GuestSource.choices,
        default=GuestSource.MANUAL,
    )

    is_checked_in = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_eventguest'
        ordering = ['snapshot_name']
        constraints = [
            models.UniqueConstraint(
                fields=['event', 'guest'],
                name='unique_event_guest_attendance',
                condition=models.Q(guest__isnull=False),
            ),
            models.UniqueConstraint(
                fields=['event', 'snapshot_phone'],
                name='unique_event_snapshot_phone',
            ),
        ]
        indexes = [
            models.Index(fields=['event', 'rsvp_status']),
            models.Index(fields=['event', 'whatsapp_status']),
        ]

    def __str__(self):
        return f"{self.name} — {self.event.title}"

    @property
    def name(self):
        return self.snapshot_name

    @name.setter
    def name(self, value):
        self.snapshot_name = value

    @property
    def phone(self):
        return self.snapshot_phone

    @phone.setter
    def phone(self, value):
        self.snapshot_phone = value

    @property
    def is_confirmed(self):
        return self.rsvp_status == RSVPStatus.CONFIRMED

    @is_confirmed.setter
    def is_confirmed(self, value):
        if value:
            self.rsvp_status = RSVPStatus.CONFIRMED
            if not self.rsvp_responded_at:
                from django.utils import timezone
                self.rsvp_responded_at = timezone.now()
        elif self.rsvp_status == RSVPStatus.CONFIRMED:
            self.rsvp_status = RSVPStatus.PENDING

    @property
    def confirmed_at(self):
        return self.rsvp_responded_at

    def save(self, *args, **kwargs):
        if self.guest:
            if not self.snapshot_name:
                self.snapshot_name = self.guest.name
            if not self.snapshot_phone:
                self.snapshot_phone = self.guest.phone
        if self.snapshot_phone:
            from .text_utils import normalize_phone_number
            norm = normalize_phone_number(self.snapshot_phone)
            if norm:
                self.snapshot_phone = norm
        super().save(*args, **kwargs)


Guest = EventGuest


class TaskQuerySet(models.QuerySet):
    def with_status(self):
        now = timezone.now()
        return self.annotate(
            annotated_status=models.Case(
                models.When(is_completed=True, then=models.Value(TaskStatus.DONE.value)),
                models.When(
                    models.Q(is_completed=False) & models.Q(due_at__isnull=False) & models.Q(due_at__lt=now),
                    then=models.Value(TaskStatus.OVERDUE.value),
                ),
                default=models.Value(TaskStatus.OPEN.value),
                output_field=models.CharField(),
            )
        )


class Task(models.Model):
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='tasks')
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    assigned_to = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='assigned_tasks',
    )
    due_at = models.DateTimeField(null=True, blank=True, db_column='due_date', db_index=True)
    is_completed = models.BooleanField(default=False)
    completed_at = models.DateTimeField(null=True, blank=True)
    completed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='completed_tasks',
    )
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='created_tasks',
    )
    priority = models.CharField(
        max_length=20,
        choices=TaskPriority.choices,
        default=TaskPriority.MEDIUM,
    )
    source = models.CharField(
        max_length=20,
        choices=TaskSource.choices,
        default=TaskSource.MANUAL,
    )
    suggested_key = models.CharField(max_length=100, null=True, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    objects = TaskQuerySet.as_manager()

    class Meta:
        db_table = 'events_task'
        ordering = ['due_at', '-priority', '-created_at']
        indexes = [
            models.Index(fields=['event', 'is_completed']),
            models.Index(fields=['assigned_to', 'is_completed']),
            models.Index(fields=['due_at']),
        ]

    def __str__(self):
        return f"{self.title} ({self.priority}) — {self.event.title}"

    @property
    def due_date(self):
        return self.due_at

    @due_date.setter
    def due_date(self, value):
        self.due_at = value

    @property
    def status(self):
        if hasattr(self, 'annotated_status'):
            return self.annotated_status
        if self.is_completed:
            return TaskStatus.DONE
        if self.due_at and self.due_at < timezone.now():
            return TaskStatus.OVERDUE
        return TaskStatus.OPEN


class StaffShift(models.Model):
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='staff_shifts')
    staff = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='staff_shifts',
        limit_choices_to={'role': 'staff'},
    )
    gate_name = models.CharField(max_length=100)
    start_time = models.DateTimeField()
    end_time = models.DateTimeField()
    instructions = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_staffshift'
        ordering = ['start_time']

    def __str__(self):
        return f"{self.staff.username} @ {self.gate_name} ({self.event.title})"


class EventStaff(models.Model):
    class Source(models.TextChoices):
        SUGGESTED = 'suggested', 'Suggested'
        MANUAL = 'manual', 'Manual'

    class ResponseStatus(models.TextChoices):
        ACCEPTED = 'accepted', 'Accepted'
        DECLINED = 'declined', 'Declined'

    class DeclineReason(models.TextChoices):
        SICK = 'sick', 'Sick'
        CONFLICT = 'conflict', 'Conflict'
        TRANSPORT = 'transport', 'Transport'
        FAMILY = 'family', 'Family'
        OTHER = 'other', 'Other'

    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='event_staff_assignments')
    staff = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='event_assignments',
        limit_choices_to={'role': 'staff'},
    )
    role = models.CharField(max_length=50, default='gate_scanner')
    capabilities = models.JSONField(default=list, blank=True)
    gate_name = models.CharField(max_length=100, blank=True, default='')
    shift_start = models.DateTimeField(null=True, blank=True)
    shift_end = models.DateTimeField(null=True, blank=True)
    instructions = models.TextField(blank=True, default='')
    source = models.CharField(max_length=20, choices=Source.choices, default=Source.MANUAL)
    response_status = models.CharField(
        max_length=20,
        choices=ResponseStatus.choices,
        default=ResponseStatus.ACCEPTED,
        db_index=True,
    )
    decline_reason_code = models.CharField(
        max_length=30,
        choices=DeclineReason.choices,
        blank=True,
        default='',
    )
    decline_note = models.TextField(blank=True, default='')
    declined_at = models.DateTimeField(null=True, blank=True)
    responded_at = models.DateTimeField(null=True, blank=True)
    notified_at = models.DateTimeField(null=True, blank=True)
    seen_at = models.DateTimeField(null=True, blank=True)
    replaced_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='replaced_staff_assignments',
        limit_choices_to={'role': 'staff'},
    )
    accepted_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_eventstaff'
        unique_together = ('event', 'staff')
        ordering = ['staff__first_name', 'staff__username']
        indexes = [
            models.Index(fields=['event', 'response_status']),
            models.Index(fields=['staff', 'response_status']),
        ]

    def __str__(self):
        return f"{self.staff.username} ({self.role}) @ {self.event.title} [{self.response_status}]"

    @property
    def is_accepted(self):
        return self.response_status == self.ResponseStatus.ACCEPTED

    @property
    def is_declined(self):
        return self.response_status == self.ResponseStatus.DECLINED

    @property
    def is_seen(self):
        return self.seen_at is not None

    def save(self, *args, **kwargs):
        if not self.capabilities:
            from .capabilities import get_preset_capabilities
            self.capabilities = get_preset_capabilities(self.role)
        if self.event:
            if not self.shift_start and self.event.date:
                self.shift_start = self.event.date - timedelta(minutes=60)
            if not self.shift_end and self.event.ends_at:
                self.shift_end = self.event.ends_at + timedelta(minutes=30)
        super().save(*args, **kwargs)

    def has_capability(self, cap: str) -> bool:
        return cap in (self.capabilities or [])


class EventHost(models.Model):
    """
    Host contact for Event Pass events (e.g., Bride side / Groom side).
    Contains host details only — never guest PII. Organizer/Owner only.
    """
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='hosts')
    name = models.CharField(max_length=150)
    phone = models.CharField(max_length=20, blank=True, default='')
    notes = models.TextField(blank=True, default='')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_eventhost'
        ordering = ['id']

    def save(self, *args, **kwargs):
        if self.phone:
            from .text_utils import normalize_phone_number
            norm = normalize_phone_number(self.phone, default_country_code='218')
            if norm:
                self.phone = norm
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.name} — {self.event.title}"


class EventPass(models.Model):
    """
    Shareable event-level or host-level QR pass (`GFP1:<token>`) with soft quota,
    validity window, atomic entered headcount, and revoke/rotate lifecycle.
    """
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='passes')
    host = models.ForeignKey(
        EventHost,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='passes',
    )
    token = models.UUIDField(default=uuid.uuid4, unique=True, editable=False, db_index=True)
    previous_token = models.UUIDField(null=True, blank=True, db_index=True)
    label = models.CharField(max_length=150, blank=True, default='')
    quota = models.PositiveIntegerField(null=True, blank=True)
    valid_from = models.DateTimeField(null=True, blank=True)
    valid_until = models.DateTimeField(null=True, blank=True)
    revoked_at = models.DateTimeField(null=True, blank=True)
    entered_count = models.PositiveIntegerField(default=0)
    card_sent_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'events_eventpass'
        ordering = ['id']
        indexes = [
            models.Index(fields=['event', 'revoked_at']),
        ]

    def save(self, *args, **kwargs):
        if self.event_id and self.event:
            if not self.valid_from and self.event.date:
                self.valid_from = self.event.date - timedelta(hours=3)
            if not self.valid_until:
                base_end = self.event.ends_at or (
                    (self.event.date + timedelta(hours=4)) if self.event.date else None
                )
                if base_end:
                    self.valid_until = base_end + timedelta(hours=3)
        super().save(*args, **kwargs)

    @property
    def qr_payload(self):
        return f"GFP1:{self.token}"

    @property
    def is_revoked(self):
        return self.revoked_at is not None

    def __str__(self):
        return f"Pass({self.label or self.token}) @ {self.event.title} [{self.entered_count}/{self.quota or '∞'}]"


class CheckInLog(models.Model):
    """
    Gate check-in record for either a personal guest QR (`guest` FK) or an
    Event Pass headcount entry (`event_pass` FK, column `pass_id`).
    """
    guest = models.ForeignKey(
        EventGuest,
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='checkin_logs',
    )
    event_pass = models.ForeignKey(
        EventPass,
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='checkin_logs',
        db_column='pass_id',
    )
    staff = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        related_name='checkins_performed',
        limit_choices_to={'role': 'staff'},
    )
    companions_count = models.PositiveIntegerField(default=0)
    party_size = models.PositiveIntegerField(null=True, blank=True)
    source = models.CharField(
        max_length=20,
        choices=CheckInSource.choices,
        default=CheckInSource.SCAN,
    )
    idempotency_key = models.UUIDField(
        default=uuid.uuid4, unique=True, editable=False, db_index=True,
    )
    scanned_at = models.DateTimeField(null=True, blank=True)
    device_info = models.CharField(max_length=255, blank=True)
    gate_name = models.CharField(max_length=100, blank=True, default='')
    timestamp = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'events_checkinlog'
        ordering = ['-timestamp']
        constraints = [
            models.CheckConstraint(
                condition=Q(guest__isnull=False) | Q(event_pass__isnull=False),
                name='checkinlog_guest_or_pass',
            ),
        ]

    def __str__(self):
        if self.guest_id:
            return f"Check-in: {self.guest.name} @ {self.timestamp:%H:%M:%S}"
        label = self.event_pass.label or str(self.event_pass_id) if self.event_pass_id else 'Pass'
        return f"Pass Check-in: {label} (x{self.party_size or 1}) @ {self.timestamp:%H:%M:%S}"