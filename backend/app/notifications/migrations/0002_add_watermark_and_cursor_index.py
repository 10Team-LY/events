import django.db.models.deletion
import django.utils.timezone
from django.conf import settings
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
        ('notifications', '0001_initial'),
    ]

    operations = [
        migrations.CreateModel(
            name='NotificationWatermark',
            fields=[
                ('user', models.OneToOneField(
                    on_delete=django.db.models.deletion.CASCADE,
                    primary_key=True,
                    related_name='notification_watermark',
                    serialize=False,
                    to=settings.AUTH_USER_MODEL,
                )),
                ('last_seen_at', models.DateTimeField(
                    default=django.utils.timezone.now,
                    help_text='Timestamp of the latest seen notification by this user',
                )),
                ('updated_at', models.DateTimeField(auto_now=True)),
            ],
            options={
                'db_table': 'notifications_watermark',
            },
        ),
        migrations.AddIndex(
            model_name='notification',
            index=models.Index(
                fields=['recipient', '-created_at', '-id'],
                name='notif_recip_cursor_idx',
            ),
        ),
    ]
