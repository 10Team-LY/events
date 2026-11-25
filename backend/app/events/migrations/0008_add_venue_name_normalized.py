from django.db import migrations, models


def backfill_name_normalized(apps, schema_editor):
    Venue = apps.get_model('events', 'Venue')
    from events.text_utils import normalize_arabic_text
    for venue in Venue.objects.all():
        venue.name_normalized = normalize_arabic_text(venue.name)
        venue.save(update_fields=['name_normalized'])


class Migration(migrations.Migration):

    dependencies = [
        ('events', '0007_add_venue_location_fields'),
    ]

    operations = [
        migrations.AddField(
            model_name='venue',
            name='name_normalized',
            field=models.CharField(blank=True, db_index=True, default='', max_length=200),
        ),
        migrations.RunPython(
            backfill_name_normalized,
            reverse_code=migrations.RunPython.noop,
        ),
    ]

