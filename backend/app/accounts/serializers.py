from django.contrib.auth.password_validation import validate_password
from django.db import connection, models as django_models
from rest_framework import serializers, exceptions
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer
from django.contrib.auth import authenticate
from django_tenants.utils import schema_context

from tenants.models import UserDirectory
from .models import User


class UserDirectorySerializer(serializers.ModelSerializer):
    tenant_name = serializers.CharField(source='tenant.name', read_only=True, default='Platform')
    tenant_schema = serializers.CharField(source='tenant.schema_name', read_only=True, default='public')

    class Meta:
        model = UserDirectory
        fields = ['id', 'email', 'username', 'role', 'tenant_name', 'tenant_schema', 'created_at']



class UserSerializer(serializers.ModelSerializer):
    """Read-only representation used for list/retrieve."""

    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'first_name', 'last_name',
            'phone_number', 'role', 'created_by', 'date_joined', 'is_active',
        ]
        read_only_fields = ['id', 'date_joined', 'created_by']


class UserCreateSerializer(serializers.ModelSerializer):
    """
    Used for creating Organizer accounts (by Admin) or Staff accounts
    (by Organizer). Permission on WHO can create WHICH role is enforced
    in the view (see accounts/permissions.py + perform_create).
    """
    password = serializers.CharField(write_only=True, validators=[validate_password])

    class Meta:
        model = User
        fields = [
            'id', 'email', 'first_name', 'last_name',
            'phone_number', 'role', 'password',
        ]
        read_only_fields = ['id']

    def validate(self, attrs):
        email = attrs.get('email')
        phone = attrs.get('phone_number')
        if not email and not phone:
            raise serializers.ValidationError("Either email or phone_number must be provided.")
        return attrs

    def create(self, validated_data):
        password = validated_data.pop('password')
        
        email = validated_data.get('email', '')
        phone = validated_data.get('phone_number', '')
        validated_data['username'] = email if email else phone
        
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user


class UserUpdateSerializer(serializers.ModelSerializer):
    """Partial updates — password is optional and re-hashed if provided."""
    password = serializers.CharField(
        write_only=True, required=False, allow_blank=True, validators=[validate_password]
    )

    class Meta:
        model = User
        fields = [
            'email', 'first_name', 'last_name', 'phone_number',
            'password', 'is_active',
        ]

    def update(self, instance, validated_data):
        password = validated_data.pop('password', None)
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        if password:
            instance.set_password(password)
        instance.save()
        return instance


class UnifiedLoginSerializer(TokenObtainPairSerializer):
    """
    Unified login that resolves the tenant schema using UserDirectory before authenticating.
    """

    @classmethod
    def get_token(cls, user):
        token = super().get_token(user)
        token['role'] = user.role
        token['username'] = user.username
        token['full_name'] = f"{user.first_name} {user.last_name}".strip()
        token['schema_name'] = connection.schema_name
        return token

    def validate(self, attrs):
        username_or_email = attrs.get(self.username_field)
        password = attrs.get('password')

        with schema_context('public'):
            user_dir = UserDirectory.objects.filter(
                django_models.Q(email__iexact=username_or_email) | 
                django_models.Q(phone_number__iexact=username_or_email) | 
                django_models.Q(username__iexact=username_or_email)
            ).first()

        if not user_dir:
            raise exceptions.AuthenticationFailed("No active account found with the given credentials")

        schema_name = user_dir.tenant.schema_name if user_dir.tenant else 'public'

        with schema_context(schema_name):
            authenticate_kwargs = {
                self.username_field: username_or_email,
                "password": password,
            }
            self.user = authenticate(request=self.context.get("request"), **authenticate_kwargs)

            if not self.user or not self.user.is_active:
                raise exceptions.AuthenticationFailed("No active account found with the given credentials")

            data = {}
            refresh = self.get_token(self.user)

            data["refresh"] = str(refresh)
            data["access"] = str(refresh.access_token)
            
            data['role'] = self.user.role
            data['user_id'] = self.user.id
            data['username'] = self.user.username
            data['schema_name'] = connection.schema_name
            data['tenant_slug'] = str(user_dir.tenant.slug) if user_dir.tenant else None

        return data


class SendOTPSerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=255)
    purpose = serializers.ChoiceField(choices=['EMAIL_VERIFY', 'PHONE_VERIFY', 'PASSWORD_RESET', 'LOGIN_OTP'])


class VerifyOTPSerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=255)
    otp_code = serializers.CharField(max_length=6)
    purpose = serializers.ChoiceField(choices=['EMAIL_VERIFY', 'PHONE_VERIFY', 'PASSWORD_RESET', 'LOGIN_OTP'])


class CheckAvailabilitySerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=255)
    type = serializers.ChoiceField(choices=['email', 'phone'])

    def validate(self, attrs):
        identifier = attrs.get('identifier')
        id_type = attrs.get('type')
        
        if id_type == 'email':
            from django.core.validators import validate_email
            from django.core.exceptions import ValidationError as DjangoValidationError
            try:
                validate_email(identifier)
            except DjangoValidationError:
                raise serializers.ValidationError({"identifier": "Invalid email format."})
        elif id_type == 'phone':
            import re
            if not re.match(r'^\+?1?\d{9,15}$', identifier):
                raise serializers.ValidationError({"identifier": "Invalid phone number format."})
        
        return attrs