from django.db import models
from django.conf import settings
from notifications.types import NotificationCategory


class Device(models.Model):
    """
    Device token registry for FCM push notifications within tenant schema.
    Tokens are unique per device. If an existing token is registered by a different user
    (e.g., phone reassigned or new login), it is cleanly reassigned to the active user.
    """
    class Platform(models.TextChoices):
        ANDROID = 'android', 'Android'
        IOS = 'ios', 'iOS'
        WEB = 'web', 'Web'

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='devices',
    )
    token = models.CharField(
        max_length=512,
        unique=True,
        db_index=True,
        help_text="FCM device registration token",
    )
    platform = models.CharField(
        max_length=20,
        choices=Platform.choices,
        default=Platform.ANDROID,
    )
    locale = models.CharField(
        max_length=10,
        default='ar',
        help_text="User device language preference (ar or en)",
    )
    app_version = models.CharField(
        max_length=50,
        blank=True,
        default='',
    )
    last_seen_at = models.DateTimeField(auto_now=True)
    version = models.PositiveIntegerField(default=1)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'notifications_device'
        ordering = ['-updated_at']

    def __str__(self):
        return f"{self.user.username} ({self.platform}): {self.token[:16]}..."

    @classmethod
    def register_or_reassign(
        cls,
        user,
        token: str,
        platform: str = 'android',
        locale: str = 'ar',
        app_version: str = '',
    ) -> 'Device':
        """
        Idempotent device registration: Reassigns existing token to the current user
        if previously owned by another user.
        """
        device, created = cls.objects.get_or_create(
            token=token,
            defaults={
                'user': user,
                'platform': platform,
                'locale': locale,
                'app_version': app_version,
            },
        )
        if not created:
            device.user = user
            device.platform = platform
            device.locale = locale
            device.app_version = app_version
            device.version = (device.version or 1) + 1
            device.save(update_fields=['user', 'platform', 'locale', 'app_version', 'version', 'updated_at'])

        # Enforce single active device per user: prune prior devices for this user
        cls.objects.filter(user=user).exclude(token=token).delete()

        return device


class Notification(models.Model):
    """
    In-app Notification Inbox row.
    Stores type and params (not pre-rendered text); Flutter app renders localized
    human-readable text dynamically from ARB resource catalogs.
    Delivered and synchronized via the sync engine (SyncRegistry + ChangeLog).
    """
    recipient = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='notifications',
        db_index=True,
    )
    type = models.CharField(
        max_length=64,
        db_index=True,
        help_text="Notification type matching NOTIFICATION_TYPES specification",
    )
    params = models.JSONField(
        default=dict,
        blank=True,
        help_text="Payload parameters (event_id, counts, etc.)",
    )
    event = models.ForeignKey(
        'events.Event',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='notifications',
    )
    is_read = models.BooleanField(
        default=False,
        db_index=True,
    )
    read_at = models.DateTimeField(
        null=True,
        blank=True,
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        db_index=True,
    )
    version = models.PositiveIntegerField(
        default=1,
    )
    updated_at = models.DateTimeField(
        auto_now=True,
    )

    class Meta:
        db_table = 'notifications_notification'
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['recipient', 'is_read', '-created_at'], name='notif_recip_read_created_idx'),
        ]

    def __str__(self):
        return f"[{self.type}] To: {self.recipient.username} (read={self.is_read})"


class NotificationPreference(models.Model):
    """
    User notification preferences per category.
    Critical categories cannot be disabled by user preferences.
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='notification_preferences',
    )
    category = models.CharField(
        max_length=32,
        choices=NotificationCategory.choices,
    )
    enabled = models.BooleanField(
        default=True,
    )
    quiet_hours_enabled = models.BooleanField(
        default=False,
    )
    quiet_hours_start = models.TimeField(
        null=True,
        blank=True,
    )
    quiet_hours_end = models.TimeField(
        null=True,
        blank=True,
    )

    class Meta:
        db_table = 'notifications_preference'
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'category'],
                name='unique_user_notification_category',
            )
        ]

    def __str__(self):
        return f"{self.user.username} - {self.category}: {'enabled' if self.enabled else 'disabled'}"
