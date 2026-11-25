import django.db.models.deletion
from django.conf import settings
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
        ('events', '0002_alter_guest_qr_token'),
    ]

    operations = [
        migrations.AddField(
            model_name='event',
            name='assigned_staff',
            field=models.ManyToManyField(
                blank=True,
                limit_choices_to={'role': 'staff'},
                related_name='assigned_events',
                to=settings.AUTH_USER_MODEL,
            ),
        ),
        migrations.AddField(
            model_name='event',
            name='status',
            field=models.CharField(
                choices=[
                    ('upcoming', 'Upcoming'),
                    ('live', 'Live'),
                    ('finished', 'Finished'),
                    ('cancelled', 'Cancelled'),
                ],
                db_index=True,
                default='upcoming',
                max_length=20,
            ),
        ),
        migrations.CreateModel(
            name='Task',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                ('title', models.CharField(max_length=200)),
                ('description', models.TextField(blank=True)),
                ('due_date', models.DateTimeField(blank=True, null=True)),
                ('is_completed', models.BooleanField(default=False)),
                ('completed_at', models.DateTimeField(blank=True, null=True)),
                ('priority', models.CharField(
                    choices=[('low', 'Low'), ('medium', 'Medium'), ('high', 'High')],
                    default='medium',
                    max_length=20,
                )),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                ('assigned_to', models.ForeignKey(
                    blank=True,
                    null=True,
                    on_delete=django.db.models.deletion.SET_NULL,
                    related_name='assigned_tasks',
                    to=settings.AUTH_USER_MODEL,
                )),
                ('event', models.ForeignKey(
                    on_delete=django.db.models.deletion.CASCADE,
                    related_name='tasks',
                    to='events.event',
                )),
            ],
            options={
                'db_table': 'events_task',
                'ordering': ['due_date', '-priority'],
            },
        ),
        migrations.CreateModel(
            name='StaffShift',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                ('gate_name', models.CharField(max_length=100)),
                ('start_time', models.DateTimeField()),
                ('end_time', models.DateTimeField()),
                ('instructions', models.TextField(blank=True)),
                ('created_at', models.DateTimeField(auto_now_add=True)),
                ('event', models.ForeignKey(
                    on_delete=django.db.models.deletion.CASCADE,
                    related_name='staff_shifts',
                    to='events.event',
                )),
                ('staff', models.ForeignKey(
                    limit_choices_to={'role': 'staff'},
                    on_delete=django.db.models.deletion.CASCADE,
                    related_name='staff_shifts',
                    to=settings.AUTH_USER_MODEL,
                )),
            ],
            options={
                'db_table': 'events_staffshift',
                'ordering': ['start_time'],
            },
        ),
        migrations.AddField(
            model_name='checkinlog',
            name='idempotency_key',
            field=models.UUIDField(blank=True, editable=False, null=True),
        ),
        migrations.AddField(
            model_name='checkinlog',
            name='scanned_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='checkinlog',
            name='device_info',
            field=models.CharField(blank=True, default='', max_length=255),
        ),
        migrations.AddField(
            model_name='guest',
            name='qr_token_uuid',
            field=models.UUIDField(blank=True, editable=False, null=True),
        ),
        migrations.AddField(
            model_name='guest',
            name='rsvp_status',
            field=models.CharField(
                choices=[('pending', 'Pending'), ('confirmed', 'Confirmed'), ('declined', 'Declined')],
                db_index=True,
                default='pending',
                max_length=20,
            ),
        ),
        migrations.AddField(
            model_name='guest',
            name='rsvp_sent_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='guest',
            name='rsvp_responded_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='guest',
            name='confirmed_companions',
            field=models.PositiveIntegerField(default=0),
        ),
        migrations.AddField(
            model_name='guest',
            name='whatsapp_status',
            field=models.CharField(
                choices=[
                    ('not_sent', 'Not Sent'),
                    ('queued', 'Queued'),
                    ('sent', 'Sent'),
                    ('delivered', 'Delivered'),
                    ('failed', 'Failed'),
                ],
                db_index=True,
                default='not_sent',
                max_length=20,
            ),
        ),
        migrations.AddField(
            model_name='guest',
            name='whatsapp_error',
            field=models.TextField(blank=True, default=''),
        ),
        migrations.AddField(
            model_name='guest',
            name='whatsapp_sent_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='guest',
            name='source',
            field=models.CharField(
                choices=[('manual', 'Manual'), ('import', 'Import')],
                default='manual',
                max_length=20,
            ),
        ),
    ]
