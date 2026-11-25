from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('accounts', '0004_add_staff_management_fields'),
    ]

    operations = [
        migrations.RemoveConstraint(
            model_name='user',
            name='unique_tenant_user_phone',
        ),
        migrations.AddConstraint(
            model_name='user',
            constraint=models.UniqueConstraint(
                condition=models.Q(role='staff', phone_number__gt=''),
                fields=['phone_number'],
                name='unique_tenant_staff_phone',
            ),
        ),
        migrations.AddConstraint(
            model_name='user',
            constraint=models.UniqueConstraint(
                condition=models.Q(role='staff', email__gt=''),
                fields=['email'],
                name='unique_tenant_staff_email',
            ),
        ),
    ]
