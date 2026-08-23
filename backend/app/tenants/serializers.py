import re

from django.conf import settings
from django.contrib.auth.hashers import make_password
from rest_framework import serializers

from .models import Client
from .tasks import provision_tenant_schema


class ClientSerializer(serializers.ModelSerializer):
    """Read-only view of a tenant — used by the Admin's tenant list and the
    public provisioning-status endpoint."""

    class Meta:
        model = Client
        fields = [
            'id', 'slug', 'schema_name', 'name', 'first_name', 'last_name',
            'contact_email', 'contact_phone',
            'paid_until', 'on_trial', 'is_active', 'created_on',
            'provisioning_status', 'provisioning_error',
        ]
        read_only_fields = ['slug']


class TenantRegisterSerializer(serializers.Serializer):
    """
    Public signup: a new Organizer registers their company here.

    IMPORTANT: this only inserts a Client row (fast, no schema work) and
    hands off to Celery — see tenants/tasks.py provision_tenant_schema.
    The actual CREATE SCHEMA, tenant migrations, Domain row, and first
    Organizer user are all created in the background worker, never in
    this request. This keeps signup responses fast and avoids concurrent
    signups racing each other over schema creation.
    """
    first_name = serializers.CharField(max_length=30)
    last_name = serializers.CharField(max_length=30)
    contact_email = serializers.EmailField()
    contact_phone = serializers.CharField(max_length=20, required=False, allow_blank=True)
    organizer_username = serializers.CharField(max_length=150)
    organizer_password = serializers.CharField(write_only=True, min_length=8)

    def validate_organizer_username(self, value):
        value = value.strip()
        if len(value) < 3:
            raise serializers.ValidationError("Username must be at least 3 characters.")
        return value

    def create(self, validated_data):
        base_domain = getattr(settings, 'TENANT_BASE_DOMAIN', 'localhost')

        # Hash the password NOW, in the request, using Django's normal
        # hasher — only the hash (never the plaintext) travels through
        # RabbitMQ to the Celery worker.
        hashed_password = make_password(validated_data['organizer_password'])

        tenant = Client(
            first_name=validated_data['first_name'],
            last_name=validated_data['last_name'],
            contact_email=validated_data['contact_email'],
            contact_phone=validated_data.get('contact_phone', ''),
            provisioning_status=Client.ProvisioningStatus.PENDING,
        )
        # .save() will auto-generate name and schema_name based on first_name/last_name
        tenant.save()

        provision_tenant_schema.delay(
            client_id=tenant.id,
            base_domain=base_domain,
            organizer_username=validated_data['organizer_username'],
            organizer_email=validated_data['contact_email'],
            hashed_password=hashed_password,
        )

        return tenant