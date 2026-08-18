from django.db import transaction
from rest_framework import serializers

from .models import Event, Table, Guest, CheckInLog


class TableSerializer(serializers.ModelSerializer):
    seated_count = serializers.ReadOnlyField()
    is_full = serializers.ReadOnlyField()

    class Meta:
        model = Table
        fields = ['id', 'event', 'table_number', 'capacity', 'seated_count', 'is_full']
        read_only_fields = ['id']


class GuestSerializer(serializers.ModelSerializer):
    class Meta:
        model = Guest
        fields = [
            'id', 'event', 'table', 'name', 'phone', 'allowed_companions',
            'qr_token', 'is_confirmed', 'is_checked_in', 'confirmed_at', 'created_at',
        ]
        read_only_fields = ['id', 'qr_token', 'is_checked_in', 'confirmed_at', 'created_at']

    def validate(self, attrs):
        table = attrs.get('table') or getattr(self.instance, 'table', None)
        event = attrs.get('event') or getattr(self.instance, 'event', None)
        if table and event and table.event_id != event.id:
            raise serializers.ValidationError("That table does not belong to this event.")
        if table and table.is_full and (not self.instance or self.instance.table_id != table.id):
            raise serializers.ValidationError("That table is already at full capacity.")
        return attrs


class GuestRSVPSerializer(serializers.ModelSerializer):
    """
    Minimal, public-facing shape used on the guest's RSVP confirmation page.
    Looked up by qr_token — never by primary key — so guests can't enumerate
    each other's invitations. See events/views.py GuestRSVPView.
    """
    event_title = serializers.CharField(source='event.title', read_only=True)
    event_date = serializers.DateTimeField(source='event.date', read_only=True)
    venue_name = serializers.CharField(source='event.venue_name', read_only=True)
    table_number = serializers.CharField(source='table.table_number', read_only=True, default=None)

    class Meta:
        model = Guest
        fields = [
            'name', 'allowed_companions', 'is_confirmed', 'qr_token',
            'event_title', 'event_date', 'venue_name', 'table_number',
        ]
        read_only_fields = fields


class EventSerializer(serializers.ModelSerializer):
    guest_count = serializers.SerializerMethodField()
    confirmed_count = serializers.SerializerMethodField()
    checked_in_count = serializers.SerializerMethodField()

    class Meta:
        model = Event
        fields = [
            'id', 'organizer', 'title', 'description', 'date', 'venue_name',
            'venue_address', 'is_active', 'created_at',
            'guest_count', 'confirmed_count', 'checked_in_count',
        ]
        read_only_fields = ['id', 'organizer', 'created_at']

    def get_guest_count(self, obj):
        return obj.guests.count()

    def get_confirmed_count(self, obj):
        return obj.guests.filter(is_confirmed=True).count()

    def get_checked_in_count(self, obj):
        return obj.guests.filter(is_checked_in=True).count()


class CheckInLogSerializer(serializers.ModelSerializer):
    guest_name = serializers.CharField(source='guest.name', read_only=True)
    staff_username = serializers.CharField(source='staff.username', read_only=True)

    class Meta:
        model = CheckInLog
        fields = ['id', 'guest', 'guest_name', 'staff', 'staff_username', 'companions_count', 'timestamp']
        read_only_fields = fields


class QRScanSerializer(serializers.Serializer):
    """POST body for the gate scanner: just the token read off the QR code."""
    qr_token = serializers.CharField(max_length=64)
    companions_count = serializers.IntegerField(min_value=0, required=False, default=0)