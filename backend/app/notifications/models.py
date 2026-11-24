import uuid
from django.db import models
from django.conf import settings
from django.utils import timezone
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
            models.Index(fields=['recipient', '-created_at', '-id'], name='notif_recip_cursor_idx'),
        ]

    def __str__(self):
        return f"[{self.type}] To: {self.recipient.username} (read={self.is_read})"


class NotificationWatermark(models.Model):
    """
    Per-user notifications watermark inside tenant schema.
    Tracks last_seen_at for computing unseen_count without loading the full list.
    """
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='notification_watermark',
        primary_key=True,
    )
    last_seen_at = models.DateTimeField(
        default=timezone.now,
        help_text="Timestamp of the latest seen notification by this user",
    )
    updated_at = models.DateTimeField(
        auto_now=True,
    )

    class Meta:
        db_table = 'notifications_watermark'

    def __str__(self):
        return f"Watermark for {self.user.username} @ {self.last_seen_at}"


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


class DeliveryStatus(models.TextChoices):
    QUEUED = 'queued', 'Queued'
    SENDING = 'sending', 'Sending'
    RETRYING = 'retrying', 'Retrying'
    SENT = 'sent', 'Sent'
    FAILED = 'failed', 'Failed'
    EXPIRED = 'expired', 'Expired'


class NotificationDelivery(models.Model):
    """
    Transactional Outbox record for asynchronous, resilient push notification delivery.
    Created inside the same database transaction as the triggering domain action.
    Processed by Celery workers consuming the dedicated 'notifications' queue.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    tenant_slug = models.CharField(max_length=64, db_index=True)
    schema_name = models.CharField(max_length=64, db_index=True)
    recipient = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='push_deliveries',
        null=True,
        blank=True,
    )
    device = models.ForeignKey(
        'notifications.Device',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='deliveries',
    )
    device_token = models.CharField(max_length=512, db_index=True)
    notification = models.ForeignKey(
        'notifications.Notification',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='deliveries',
    )
    notification_type = models.CharField(max_length=64, db_index=True)
    title = models.CharField(max_length=255, blank=True)
    body = models.TextField(blank=True)
    data_payload = models.JSONField(default=dict, blank=True)
    status = models.CharField(
        max_length=20,
        choices=DeliveryStatus.choices,
        default=DeliveryStatus.QUEUED,
        db_index=True,
    )
    attempts = models.PositiveIntegerField(default=0)
    next_retry_at = models.DateTimeField(null=True, blank=True, db_index=True)
    last_error_code = models.CharField(max_length=100, blank=True)
    last_error_message = models.TextField(blank=True)
    provider_message_id = models.CharField(max_length=255, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    sent_at = models.DateTimeField(null=True, blank=True)
    expires_at = models.DateTimeField(db_index=True)
    idempotency_key = models.CharField(max_length=255, unique=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'notifications_delivery'
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['status', 'next_retry_at'], name='notif_deliv_status_retry_idx'),
            models.Index(fields=['schema_name', 'status', '-created_at'], name='notif_deliv_schema_stat_idx'),
        ]

    def __str__(self):
        return f"[{self.status}] {self.notification_type} -> {self.device_token[:16]}... (att={self.attempts})"

