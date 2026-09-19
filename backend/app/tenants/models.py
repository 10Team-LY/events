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
    email = models.EmailField(unique=True, null=True, blank=True, help_text="Globally unique email across all schemas.")
    phone_number = models.CharField(max_length=20, unique=True, null=True, blank=True)
    username = models.CharField(max_length=150)
    role = models.CharField(max_length=20)
    tenant = models.ForeignKey(Client, on_delete=models.CASCADE, null=True, blank=True, help_text="Null means Platform Admin in the public schema.")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'tenants_userdirectory'

    def __str__(self):
        return f"{self.email} -> {self.tenant.schema_name if self.tenant else 'public'}"