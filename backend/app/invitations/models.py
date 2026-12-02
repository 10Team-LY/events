import uuid

from django.conf import settings
from django.db import models
from django.db.models import Q


class InvitationCardAsset(models.Model):
    """
    Cached server-rendered invitation card PNG per tenant event / guest / pass.
    Regenerated only when config_hash changes; cleaned up by delete signals and
    the 30-day post-event Celery Beat retention task.
    """
    event = models.ForeignKey(
        'events.Event',
        on_delete=models.CASCADE,
        related_name='card_assets',
    )
    event_guest = models.ForeignKey(
        'events.EventGuest',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='card_assets',
    )
    event_pass = models.ForeignKey(
        'events.EventPass',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='card_assets',
    )
    config_hash = models.CharField(max_length=64, db_index=True)
    file_path = models.CharField(max_length=500)
    width = models.PositiveIntegerField(default=1080)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'invitations_card_asset'
        ordering = ['-created_at']
        constraints = [
            models.CheckConstraint(
                condition=Q(event_guest__isnull=False) | Q(event_pass__isnull=False),
                name='invitation_asset_guest_or_pass',
            ),
            models.UniqueConstraint(
                fields=['event', 'event_guest', 'config_hash'],
                condition=Q(event_guest__isnull=False),
                name='uniq_card_asset_guest_hash',
            ),
            models.UniqueConstraint(
                fields=['event', 'event_pass', 'config_hash'],
                condition=Q(event_pass__isnull=False),
                name='uniq_card_asset_pass_hash',
            ),
        ]

    def __str__(self):
        target = f'guest={self.event_guest_id}' if self.event_guest_id else f'pass={self.event_pass_id}'
        return f'CardAsset(event={self.event_id}, {target}, width={self.width})'


class InvitationDeliveryStatus(models.TextChoices):
    QUEUED = 'queued', 'Queued'
    SENDING = 'sending', 'Sending'
    RETRYING = 'retrying', 'Retrying'
    SENT = 'sent', 'Sent'
    DELIVERED = 'delivered', 'Delivered'
    READ = 'read', 'Read'
    FAILED = 'failed', 'Failed'
    CANCELLED = 'cancelled', 'Cancelled'


class InvitationMessageKind(models.TextChoices):
    RSVP_TEMPLATE = 'rsvp_template', 'RSVP Template'
    QR_SESSION_CARD = 'qr_session_card', '24h Session QR Card'
    REMINDER_NO_REPLY = 'reminder_no_reply', 'No-Reply Reminder'
    REMINDER_DAY_BEFORE = 'reminder_day_before', 'Day-Before Reminder'


class TenantMessagingSettings(models.Model):
    """
    Tenant-schema messaging preference row selecting the active adapter and
    template defaults. Secrets stay out of tenant DB tables (resolved via env
    references or TenantMessagingEndpoint).
    """
    provider = models.CharField(max_length=40, default='placeholder')
    phone_number_id = models.CharField(max_length=128, blank=True)
    waba_id = models.CharField(max_length=128, blank=True)
    template_name = models.CharField(max_length=128, default='marasam_invitation_rsvp')
    reminder_template_name = models.CharField(max_length=128, default='marasam_event_reminder')
    template_lang = models.CharField(max_length=16, default='ar')
    daily_recipient_cap = models.PositiveIntegerField(default=250)
    messaging_tier = models.CharField(max_length=24, default='TIER_250')
    quality_rating = models.CharField(max_length=16, default='GREEN')
    last_spike_alert_at = models.DateTimeField(null=True, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'invitations_messaging_settings'

    def __str__(self):
        return f'MessagingSettings(provider={self.provider})'


class CampaignStatus(models.TextChoices):
    DRAFT = 'draft', 'Draft'
    SCHEDULED = 'scheduled', 'Scheduled'
    SENDING = 'sending', 'Sending'
    PAUSED = 'paused', 'Paused'
    COMPLETED = 'completed', 'Completed'
    CANCELLED = 'cancelled', 'Cancelled'
    FAILED = 'failed', 'Failed'


class InvitationCampaign(models.Model):
    """
    Organizer campaign orchestrating batch WhatsApp invitations (Send Now,
    Scheduled, or Draft) with pause/resume/cancel controls and pacing ETA.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    event = models.ForeignKey(
        'events.Event',
        on_delete=models.CASCADE,
        related_name='invitation_campaigns',
    )
    name = models.CharField(max_length=160, blank=True)
    campaign_kind = models.CharField(max_length=24, default='initial', db_index=True)
    reminder_after_days = models.PositiveSmallIntegerField(default=3)
    target_filter = models.CharField(max_length=24, default='unsent')
    target_guest_ids = models.JSONField(default=list, blank=True)
    message_lang = models.CharField(max_length=16, default='ar')
    status = models.CharField(
        max_length=20,
        choices=CampaignStatus.choices,
        default=CampaignStatus.DRAFT,
        db_index=True,
    )
    scheduled_at = models.DateTimeField(null=True, blank=True, db_index=True)
    deferred_until = models.DateTimeField(null=True, blank=True)
    consent_accepted = models.BooleanField(default=False)
    pacing_seconds = models.FloatField(default=1.5)
    total_targets = models.PositiveIntegerField(default=0)
    queued_count = models.PositiveIntegerField(default=0)
    sent_count = models.PositiveIntegerField(default=0)
    delivered_count = models.PositiveIntegerField(default=0)
    read_count = models.PositiveIntegerField(default=0)
    failed_count = models.PositiveIntegerField(default=0)
    completion_notified_at = models.DateTimeField(null=True, blank=True)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='created_invitation_campaigns',
    )
    started_at = models.DateTimeField(null=True, blank=True)
    completed_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'invitations_campaign'
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['event', '-created_at'], name='inv_camp_event_created_idx'),
            models.Index(fields=['status', 'scheduled_at'], name='inv_camp_status_sched_idx'),
        ]

    def __str__(self):
        return f'Campaign({self.event_id}:{self.status} targets={self.total_targets})'


class InvitationOutbox(models.Model):
    """
    Transactional Outbox for asynchronous MARASAM WhatsApp invitation dispatches
    and post-RSVP 24-hour session QR card deliveries.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    campaign = models.ForeignKey(
        InvitationCampaign,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='outbox_items',
    )
    event = models.ForeignKey(
        'events.Event',
        on_delete=models.CASCADE,
        related_name='invitation_outbox_items',
    )
    event_guest = models.ForeignKey(
        'events.EventGuest',
        on_delete=models.CASCADE,
        related_name='invitation_outbox_items',
    )
    message_kind = models.CharField(
        max_length=32,
        choices=InvitationMessageKind.choices,
        default=InvitationMessageKind.RSVP_TEMPLATE,
        db_index=True,
    )
    provider_name = models.CharField(max_length=48, default='placeholder_whatsapp')
    provider_message_id = models.CharField(max_length=255, blank=True, db_index=True)
    recipient_phone = models.CharField(max_length=24)
    template_name = models.CharField(max_length=128, blank=True)
    language_code = models.CharField(max_length=16, default='ar')
    payload_snapshot = models.JSONField(default=dict, blank=True)
    status = models.CharField(
        max_length=20,
        choices=InvitationDeliveryStatus.choices,
        default=InvitationDeliveryStatus.QUEUED,
        db_index=True,
    )
    attempts = models.PositiveIntegerField(default=0)
    next_retry_at = models.DateTimeField(null=True, blank=True, db_index=True)
    error_code = models.CharField(max_length=100, blank=True)
    error_message = models.TextField(blank=True)
    idempotency_key = models.CharField(max_length=255, unique=True, db_index=True)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='queued_invitations',
    )
    sent_at = models.DateTimeField(null=True, blank=True)
    delivered_at = models.DateTimeField(null=True, blank=True)
    read_at = models.DateTimeField(null=True, blank=True)
    session_window_expires_at = models.DateTimeField(null=True, blank=True)
    version = models.PositiveIntegerField(default=1)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'invitations_outbox'
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['event', 'status'], name='inv_outbox_event_status_idx'),
            models.Index(fields=['status', 'next_retry_at'], name='inv_outbox_status_retry_idx'),
            models.Index(fields=['event_guest', '-created_at'], name='inv_outbox_guest_idx'),
        ]

    def __str__(self):
        return f'InvitationOutbox({self.message_kind}:{self.status} guest={self.event_guest_id})'


class WebhookInboxEvent(models.Model):
    """
    Idempotency + audit trail for incoming messaging provider webhook events
    within a tenant schema.
    """
    provider_event_id = models.CharField(max_length=255, unique=True, db_index=True)
    provider_name = models.CharField(max_length=48, default='placeholder_whatsapp')
    event_type = models.CharField(max_length=40, db_index=True)
    provider_message_id = models.CharField(max_length=255, blank=True, db_index=True)
    payload = models.JSONField(default=dict, blank=True)
    processed = models.BooleanField(default=False)
    processed_at = models.DateTimeField(null=True, blank=True)
    error_message = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'invitations_webhook_inbox'
        ordering = ['-created_at']

    def __str__(self):
        return f'WebhookInbox({self.event_type}:{self.provider_event_id})'


class DailyMessagingUsage(models.Model):
    """
    Tracks distinct recipient phone numbers contacted per local day (Africa/Tripoli)
    inside a tenant schema to enforce daily tier caps and prevent over-limit spikes.
    """
    usage_date = models.DateField(db_index=True)
    recipient_phone = models.CharField(max_length=24)
    first_outbox = models.ForeignKey(
        InvitationOutbox,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='daily_usage_entries',
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'invitations_daily_usage'
        constraints = [
            models.UniqueConstraint(
                fields=['usage_date', 'recipient_phone'],
                name='uniq_daily_usage_date_phone',
            ),
        ]
        indexes = [
            models.Index(fields=['usage_date'], name='inv_daily_usage_date_idx'),
        ]

    def __str__(self):
        return f'DailyUsage({self.usage_date}:{self.recipient_phone[-4:]})'
