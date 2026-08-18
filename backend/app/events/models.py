import secrets

from django.conf import settings
from django.db import models


def generate_qr_token():
    """URL-safe unique token embedded in each guest's QR code / RSVP link."""
    return secrets.token_urlsafe(16)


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
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    date = models.DateTimeField()
    venue_name = models.CharField(max_length=200)
    venue_address = models.CharField(max_length=300, blank=True)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'events_event'
        ordering = ['-date']

    def __str__(self):
        return f"{self.title} ({self.date:%Y-%m-%d})"


class Table(models.Model):
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='tables')
    table_number = models.CharField(max_length=20)
    capacity = models.PositiveIntegerField(default=8)

    class Meta:
        db_table = 'events_table'
        unique_together = ('event', 'table_number')
        ordering = ['table_number']

    def __str__(self):
        return f"Table {self.table_number} — {self.event.title}"

    @property
    def seated_count(self):
        return self.guests.count()

    @property
    def is_full(self):
        return self.seated_count >= self.capacity


class Guest(models.Model):
    event = models.ForeignKey(Event, on_delete=models.CASCADE, related_name='guests')
    table = models.ForeignKey(
        Table, on_delete=models.SET_NULL, null=True, blank=True, related_name='guests'
    )

    name = models.CharField(max_length=150)
    phone = models.CharField(max_length=20)
    allowed_companions = models.PositiveIntegerField(default=0)

    qr_token = models.CharField(
        max_length=64, unique=True, default=generate_qr_token, editable=False,
    )

    is_confirmed = models.BooleanField(default=False)      # RSVP'd via the link
    is_checked_in = models.BooleanField(default=False)     # scanned at the gate
    confirmed_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'events_guest'
        ordering = ['name']

    def __str__(self):
        return f"{self.name} — {self.event.title}"


class CheckInLog(models.Model):
    """
    One row per successful gate scan. Existence of a row for a guest IS
    the anti-double-checkin guard — see events/views.py CheckInView, which
    uses select_for_update() + get_or_create-style logic inside a
    transaction to make double-scanning impossible even under concurrent
    requests from multiple gate devices.
    """
    guest = models.ForeignKey(Guest, on_delete=models.CASCADE, related_name='checkin_logs')
    staff = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        related_name='checkins_performed',
        limit_choices_to={'role': 'staff'},
    )
    companions_count = models.PositiveIntegerField(default=0)
    timestamp = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'events_checkinlog'
        ordering = ['-timestamp']

    def __str__(self):
        return f"Check-in: {self.guest.name} @ {self.timestamp:%H:%M:%S}"