from django.contrib.auth.password_validation import validate_password
from django.db import connection
from rest_framework import serializers
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer

from .models import User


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
            'id', 'username', 'email', 'first_name', 'last_name',
            'phone_number', 'role', 'password',
        ]
        read_only_fields = ['id']

    def create(self, validated_data):
        password = validated_data.pop('password')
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


class CustomTokenObtainPairSerializer(TokenObtainPairSerializer):
    """
    Adds role + basic profile info into the JWT payload, so both the
    Next.js web dashboard and the Flutter mobile app can route the user
    to the right screen right after login without an extra API call.

    Also stamps the ISSUING schema_name into the token — this is what
    accounts.authentication.TenantJWTAuthentication checks on every
    request to prevent a token from one Organizer's tenant being used
    against a different tenant's subdomain.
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
        data = super().validate(attrs)
        data['role'] = self.user.role
        data['user_id'] = self.user.id
        data['username'] = self.user.username
        data['schema_name'] = connection.schema_name
        return data