from rest_framework import serializers
from .models import Device, Notification, NotificationPreference
from notifications.types import NotificationCategory


class DeviceSerializer(serializers.ModelSerializer):
    token = serializers.CharField(max_length=512, required=True)

    class Meta:
        model = Device
        fields = [
            'id',
            'token',
            'platform',
            'locale',
            'app_version',
            'last_seen_at',
            'version',
            'updated_at',
        ]
        read_only_fields = ['id', 'last_seen_at', 'version', 'updated_at']

    def validate_token(self, value):
        token = (value or '').strip()
        if not token:
            raise serializers.ValidationError("Device token cannot be empty.")
        return token


class DeviceUnregisterSerializer(serializers.Serializer):
    token = serializers.CharField(required=True, allow_blank=False)


class NotificationPreferenceSerializer(serializers.ModelSerializer):
    class Meta:
        model = NotificationPreference
        fields = [
            'id',
            'category',
            'enabled',
            'quiet_hours_enabled',
            'quiet_hours_start',
            'quiet_hours_end',
        ]
        read_only_fields = ['id']

    def validate_category(self, value):
        if value not in NotificationCategory.values:
            raise serializers.ValidationError(f"Invalid category '{value}'.")
        return value


class SyncNotificationSerializer(serializers.ModelSerializer):
    """
    Serializer used by SyncRegistry for bootstrap and delta synchronization.
    Sends raw type and params to client; human text is rendered client-side from ARB.
    """
    class Meta:
        model = Notification
        fields = [
            'id',
            'recipient',
            'type',
            'params',
            'event',
            'is_read',
            'read_at',
            'created_at',
            'version',
            'updated_at',
        ]


class MarkReadSerializer(serializers.Serializer):
    ids = serializers.ListField(
        child=serializers.IntegerField(min_value=1),
        allow_empty=False,
        required=True,
    )
