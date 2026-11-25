from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('tenants', '0007_platformauditlog_platformsettings_subscriptionplan_and_more'),
    ]

    operations = [
        migrations.AlterField(
            model_name='userdirectory',
            name='phone_number',
            field=models.CharField(blank=True, max_length=20, null=True),
        ),
        migrations.AlterField(
            model_name='userdirectory',
            name='email',
            field=models.EmailField(blank=True, help_text='Email across schemas.', max_length=254, null=True),
        ),
        migrations.AddConstraint(
            model_name='client',
            constraint=models.UniqueConstraint(
                condition=models.Q(contact_email__gt=''),
                fields=['contact_email'],
                name='unique_organizer_contact_email',
            ),
        ),
        migrations.AddConstraint(
            model_name='client',
            constraint=models.UniqueConstraint(
                condition=models.Q(contact_phone__gt=''),
                fields=['contact_phone'],
                name='unique_organizer_contact_phone',
            ),
        ),
        migrations.AddConstraint(
            model_name='userdirectory',
            constraint=models.UniqueConstraint(
                condition=models.Q(role__in=['organizer', 'owner'], phone_number__isnull=False, phone_number__gt=''),
                fields=['phone_number'],
                name='unique_organizer_phone_userdir',
            ),
        ),
        migrations.AddConstraint(
            model_name='userdirectory',
            constraint=models.UniqueConstraint(
                condition=models.Q(role__in=['organizer', 'owner'], email__isnull=False, email__gt=''),
                fields=['email'],
                name='unique_organizer_email_userdir',
            ),
        ),
        migrations.AddConstraint(
            model_name='userdirectory',
            constraint=models.UniqueConstraint(
                condition=models.Q(role='staff', phone_number__isnull=False, phone_number__gt=''),
                fields=['tenant', 'phone_number'],
                name='unique_staff_phone_per_tenant_userdir',
            ),
        ),
        migrations.AddConstraint(
            model_name='userdirectory',
            constraint=models.UniqueConstraint(
                condition=models.Q(role='staff', email__isnull=False, email__gt=''),
                fields=['tenant', 'email'],
                name='unique_staff_email_per_tenant_userdir',
            ),
        ),
    ]
