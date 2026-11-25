from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('accounts', '0003_alter_user_role'),
    ]

    operations = [
        migrations.AddField(
            model_name='user',
            name='full_name',
            field=models.CharField(blank=True, max_length=150),
        ),
        migrations.AddField(
            model_name='user',
            name='must_change_password',
            field=models.BooleanField(
                default=False,
                help_text='Requires user to change their password on first login.',
            ),
        ),
        migrations.AddField(
            model_name='user',
            name='temp_password_expires_at',
            field=models.DateTimeField(
                blank=True,
                help_text='Expiry timestamp for temporary passwords.',
                null=True,
            ),
        ),
        migrations.AddField(
            model_name='user',
            name='disabled_at',
            field=models.DateTimeField(
                blank=True,
                help_text='Timestamp when the staff account was deactivated.',
                null=True,
            ),
        ),
        migrations.AddField(
            model_name='user',
            name='invited_at',
            field=models.DateTimeField(
                blank=True,
                help_text='Timestamp when the staff account was created/invited.',
                null=True,
            ),
        ),
        migrations.AddField(
            model_name='user',
            name='token_version',
            field=models.PositiveIntegerField(
                default=1,
                help_text='Incremented on password change, reset, or deactivation to invalidate older JWTs.',
            ),
        ),
        migrations.AddConstraint(
            model_name='user',
            constraint=models.UniqueConstraint(
                condition=models.Q(phone_number__gt=''),
                fields=['phone_number'],
                name='unique_tenant_user_phone',
            ),
        ),
    ]

