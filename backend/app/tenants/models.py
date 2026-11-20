import uuid
from django.db import models
from django.utils.text import slugify
from django_tenants.models import TenantMixin, DomainMixin


class Client(TenantMixin):
    """
    One row = one Organizer's company/subscription = one Postgres schema.
    The row with schema_name='public' is the special shared schema that
    holds the Admin (platform owner) accounts and this tenant registry
    itself — it is bootstrapped once via the create_public_tenant command.
    """

    class ProvisioningStatus(models.TextChoices):
        PENDING = 'pending', 'Pending'            # row inserted, schema not created yet
        PROVISIONING = 'provisioning', 'Provisioning'  # Celery task is working on it
        READY = 'ready', 'Ready'                  # schema + first user created successfully
        FAILED = 'failed', 'Failed'                # Celery task hit an error — see provisioning_error

    slug = models.UUIDField(default=uuid.uuid4, editable=False, unique=True)
    first_name = models.CharField(max_length=30)
    last_name = models.CharField(max_length=30)
    name = models.CharField(max_length=60, help_text="Organizer display name (auto-generated)")
    contact_email = models.EmailField()
    contact_phone = models.CharField(max_length=20, blank=True)

    paid_until = models.DateField(null=True, blank=True)
    on_trial = models.BooleanField(default=True)
    is_active = models.BooleanField(default=False)  # flipped True once provisioning succeeds
    created_on = models.DateField(auto_now_add=True)
    plan = models.ForeignKey('SubscriptionPlan', on_delete=models.SET_NULL, null=True, blank=True, related_name='tenants')

    provisioning_status = models.CharField(
        max_length=20, choices=ProvisioningStatus.choices, default=ProvisioningStatus.PENDING,
    )
    provisioning_error = models.TextField(blank=True)

    # IMPORTANT: schema creation is now handled explicitly by the Celery
    # task in tenants/tasks.py (provision_tenant_schema), NOT automatically
    # inside .save(). This keeps CREATE SCHEMA + migrations off the HTTP
    # request path, so concurrent signups can't race or block each other.
    auto_create_schema = False

    class Meta:
        db_table = 'tenants_client'
        constraints = [
            models.UniqueConstraint(
                fields=['contact_email'],
                condition=models.Q(contact_email__gt=''),
                name='unique_organizer_contact_email',
            ),
            models.UniqueConstraint(
                fields=['contact_phone'],
                condition=models.Q(contact_phone__gt=''),
                name='unique_organizer_contact_phone',
            ),
        ]

    def save(self, *args, **kwargs):
        if self.first_name or self.last_name:
            self.name = f"{self.first_name} {self.last_name}".strip()
        
        if not self.schema_name and self.name:
            # Generate a schema name from the name, ensuring it's valid
            base_schema = slugify(self.name).replace("-", "_")[:40]
            # Must start with a letter for PostgreSQL schema names
            if not base_schema or not base_schema[0].isalpha():
                base_schema = f"t_{base_schema}"
            # Ensure unique schema name using part of slug if needed
            self.schema_name = f"{base_schema}_{str(self.slug)[:8]}"
        
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.name} ({self.schema_name}) [{self.provisioning_status}]"


class Domain(DomainMixin):
    """Maps a hostname (e.g. acme.yourapp.com) to a Client/tenant."""
    class Meta:
        db_table = 'tenants_domain'


class UserDirectory(models.Model):
    """
    Global routing table living only in the public schema.
    Used by the unified login endpoint to discover which tenant schema a user belongs to
    based on their email or username, without needing an X-Tenant-ID header up front.
    """
    email = models.EmailField(null=True, blank=True, help_text="Email across schemas.")
    phone_number = models.CharField(max_length=20, null=True, blank=True)
    username = models.CharField(max_length=150)
    role = models.CharField(max_length=20)
    tenant = models.ForeignKey(Client, on_delete=models.CASCADE, null=True, blank=True, help_text="Null means Platform Admin in the public schema.")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'tenants_userdirectory'
        constraints = [
            models.UniqueConstraint(
                fields=['phone_number'],
                condition=models.Q(role__in=['organizer', 'owner'], phone_number__isnull=False, phone_number__gt=''),
                name='unique_organizer_phone_userdir',
            ),
            models.UniqueConstraint(
                fields=['email'],
                condition=models.Q(role__in=['organizer', 'owner'], email__isnull=False, email__gt=''),
                name='unique_organizer_email_userdir',
            ),
            models.UniqueConstraint(
                fields=['tenant', 'phone_number'],
                condition=models.Q(role='staff', phone_number__isnull=False, phone_number__gt=''),
                name='unique_staff_phone_per_tenant_userdir',
            ),
            models.UniqueConstraint(
                fields=['tenant', 'email'],
                condition=models.Q(role='staff', email__isnull=False, email__gt=''),
                name='unique_staff_email_per_tenant_userdir',
            ),
        ]

    def __str__(self):
        return f"{self.email} -> {self.tenant.schema_name if self.tenant else 'public'}"


class SubscriptionPlan(models.Model):
    class BillingCycle(models.TextChoices):
        WEEKLY = 'weekly', 'Weekly'
        MONTHLY = 'monthly', 'Monthly'
        YEARLY = 'yearly', 'Yearly'

    name = models.CharField(max_length=50)
    slug = models.SlugField(unique=True)
    description = models.TextField(blank=True)
    price = models.DecimalField(max_digits=10, decimal_places=2, default=0.00)
    currency = models.CharField(max_length=10, default='USD')
    billing_cycle = models.CharField(max_length=20, choices=BillingCycle.choices, default=BillingCycle.MONTHLY)
    max_events = models.IntegerField(default=5, help_text="-1 for unlimited")
    max_guests_per_event = models.IntegerField(default=200, help_text="-1 for unlimited")
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'tenants_subscriptionplan'
        ordering = ['price']

    def __str__(self):
        return f"{self.name} (${self.price}/{self.billing_cycle})"


class PaymentVerification(models.Model):
    class Status(models.TextChoices):
        PENDING = 'pending', 'Pending Review'
        APPROVED = 'approved', 'Approved'
        REJECTED = 'rejected', 'Rejected'

    tenant = models.ForeignKey(Client, on_delete=models.CASCADE, related_name='payments')
    plan = models.ForeignKey(SubscriptionPlan, on_delete=models.SET_NULL, null=True, blank=True)
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    currency = models.CharField(max_length=10, default='USD')
    payment_method = models.CharField(max_length=50, default='bank_transfer')
    reference_number = models.CharField(max_length=100, blank=True)
    receipt_url = models.CharField(max_length=500, blank=True)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING)
    admin_notes = models.TextField(blank=True)
    submitted_by_name = models.CharField(max_length=150, blank=True)
    submitted_by_email = models.CharField(max_length=150, blank=True)
    reviewed_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'tenants_paymentverification'
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.tenant.name} - ${self.amount} ({self.status})"


class PlatformAuditLog(models.Model):
    admin_username = models.CharField(max_length=150)
    action = models.CharField(max_length=100)
    target_type = models.CharField(max_length=50)
    target_id = models.CharField(max_length=100, blank=True)
    details = models.JSONField(default=dict, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'tenants_platformauditlog'
        ordering = ['-created_at']

    def __str__(self):
        return f"[{self.created_at}] {self.admin_username}: {self.action} on {self.target_type}:{self.target_id}"


class PlatformSettings(models.Model):
    maintenance_mode = models.BooleanField(default=False)
    allow_signups = models.BooleanField(default=True)
    default_trial_days = models.PositiveIntegerField(default=14)
    announcement_banner = models.CharField(max_length=255, blank=True)
    support_email = models.EmailField(default='support@guestflow.io')
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'tenants_platformsettings'
