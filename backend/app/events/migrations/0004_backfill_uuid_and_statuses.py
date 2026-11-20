import uuid
from django.db import migrations


def backfill_uuids_and_data(apps, schema_editor):
    Guest = apps.get_model('events', 'Guest')
    CheckInLog = apps.get_model('events', 'CheckInLog')

    # Backfill Guests
    for guest in Guest.objects.all():
        raw_token = getattr(guest, 'qr_token', None)
        token_uuid = None
        if raw_token:
            try:
                token_uuid = uuid.UUID(str(raw_token))
            except (ValueError, AttributeError, TypeError):
                token_uuid = uuid.uuid4()
        else:
            token_uuid = uuid.uuid4()

        guest.qr_token_uuid = token_uuid

        # Map is_confirmed to rsvp_status if confirmed
        if getattr(guest, 'is_confirmed', False):
            guest.rsvp_status = 'confirmed'
            guest.rsvp_responded_at = getattr(guest, 'confirmed_at', None)

        guest.save()

    # Backfill CheckInLog
    for log in CheckInLog.objects.all():
        if not log.idempotency_key:
            log.idempotency_key = uuid.uuid4()
        if not log.scanned_at and hasattr(log, 'timestamp'):
            log.scanned_at = log.timestamp
        log.save()


class Migration(migrations.Migration):

    dependencies = [
        ('events', '0003_add_event_task_shift_and_guest_fields'),
    ]

    operations = [
        migrations.RunPython(backfill_uuids_and_data, reverse_code=migrations.RunPython.noop),
    ]
