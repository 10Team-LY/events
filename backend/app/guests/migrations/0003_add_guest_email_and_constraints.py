from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('guests', '0002_guest_version_guestgroup_updated_at_and_more'),
    ]

    operations = [
        migrations.AddField(
            model_name='guest',
            name='email',
            field=models.EmailField(blank=True, db_index=True, default='', max_length=254),
        ),
        migrations.RemoveConstraint(
            model_name='guest',
            name='unique_tenant_guest_phone',
        ),
        migrations.AddConstraint(
            model_name='guest',
            constraint=models.UniqueConstraint(
                condition=models.Q(phone__gt=''),
                fields=['phone'],
                name='unique_tenant_guest_phone',
            ),
        ),
        migrations.AddConstraint(
            model_name='guest',
            constraint=models.UniqueConstraint(
                condition=models.Q(email__gt=''),
                fields=['email'],
                name='unique_tenant_guest_email',
            ),
        ),
    ]
