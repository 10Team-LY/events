import uuid
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('events', '0004_backfill_uuid_and_statuses'),
    ]

    operations = [
        # Remove old qr_token CharField
        migrations.RemoveField(
            model_name='guest',
            name='qr_token',
        ),
        # Rename qr_token_uuid to qr_token
        migrations.RenameField(
            model_name='guest',
            old_name='qr_token_uuid',
            new_name='qr_token',
        ),
        # Enforce unique non-null UUID on qr_token
        migrations.AlterField(
            model_name='guest',
            name='qr_token',
            field=models.UUIDField(
                db_index=True,
                default=uuid.uuid4,
                editable=False,
                unique=True,
            ),
        ),
        # Enforce unique non-null UUID on idempotency_key
        migrations.AlterField(
            model_name='checkinlog',
            name='idempotency_key',
            field=models.UUIDField(
                db_index=True,
                default=uuid.uuid4,
                editable=False,
                unique=True,
            ),
        ),
        # Add UniqueConstraint for (event, phone)
        migrations.AddConstraint(
            model_name='guest',
            constraint=models.UniqueConstraint(
                fields=('event', 'phone'),
                name='unique_event_phone',
            ),
        ),
        # Add composite indexes
        migrations.AddIndex(
            model_name='guest',
            index=models.Index(
                fields=['event', 'rsvp_status'],
                name='events_gues_event_i_901c59_idx',
            ),
        ),
        migrations.AddIndex(
            model_name='guest',
            index=models.Index(
                fields=['event', 'whatsapp_status'],
                name='events_gues_event_i_df4b25_idx',
            ),
        ),
    ]
