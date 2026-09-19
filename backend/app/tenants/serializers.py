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
    """
    first_name = serializers.CharField(max_length=30)
    last_name = serializers.CharField(max_length=30)
    contact_email = serializers.EmailField(required=False, allow_blank=True)
    contact_phone = serializers.CharField(max_length=20, required=False, allow_blank=True)
    organizer_password = serializers.CharField(write_only=True, min_length=8)

    def validate(self, attrs):
        email = attrs.get('contact_email')
        phone = attrs.get('contact_phone')
        if not email and not phone:
            raise serializers.ValidationError("Either email or phone must be provided.")
        return attrs

    def create(self, validated_data):
        base_domain = getattr(settings, 'TENANT_BASE_DOMAIN', 'localhost')

        email = validated_data.get('contact_email', '')
        phone = validated_data.get('contact_phone', '')
        organizer_username = email if email else phone

        hashed_password = make_password(validated_data['organizer_password'])

        tenant = Client(
            first_name=validated_data['first_name'],
            last_name=validated_data['last_name'],
            contact_email=email,
            contact_phone=phone,
            provisioning_status=Client.ProvisioningStatus.PENDING,
        )
        tenant.save()

        provision_tenant_schema.delay(
            client_id=tenant.id,
            base_domain=base_domain,
            organizer_username=organizer_username,
            organizer_email=email,
            organizer_phone=phone,
            hashed_password=hashed_password,
        )

        return tenant