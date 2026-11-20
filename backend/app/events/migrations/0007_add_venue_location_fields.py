from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('events', '0007_rename_events_gues_event_i_901c59_idx_events_gues_event_i_5eb88f_idx_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='venue',
            name='place_id',
            field=models.CharField(blank=True, default='', max_length=255),
        ),
        migrations.AddField(
            model_name='venue',
            name='maps_source_url',
            field=models.URLField(blank=True, default='', max_length=500),
        ),
        migrations.AddField(
            model_name='venue',
            name='location_source',
            field=models.CharField(
                blank=True,
                choices=[('pin', 'Pin'), ('gps', 'GPS'), ('link', 'Link')],
                default='',
                max_length=20,
            ),
        ),
        migrations.AddField(
            model_name='venue',
            name='location_confirmed_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
    ]

