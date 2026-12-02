import uuid
from rest_framework import serializers
from django.utils import timezone
from .models import Event, Venue, EventStatus
from .text_utils import normalize_phone_number


class WizardSubmitEventSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=255, min_length=2)
    description = serializers.CharField(required=False, allow_blank=True, default='')
    venue_id = serializers.IntegerField(required=True)
    date = serializers.DateTimeField(required=True)
    ends_at = serializers.DateTimeField(required=True)
    expected_guests = serializers.IntegerField(required=False, default=0, min_value=0)
    access_mode = serializers.ChoiceField(
        choices=['event_pass', 'personal_invites'],
        required=False,
        default='personal_invites',
    )
    invitation_config = serializers.JSONField(required=False, default=dict)

    def validate_invitation_config(self, value):
        from invitations.validators import validate_invitation_config
        try:
            return validate_invitation_config(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc

    def validate(self, attrs):
        start = attrs.get('date')
        end = attrs.get('ends_at')
        if start and end and end <= start:
            raise serializers.ValidationError(
                {'ends_at': 'Event end time must be strictly after start time.'}
            )
        return attrs


class WizardSubmitStaffSerializer(serializers.Serializer):
    staff_id = serializers.IntegerField(required=True)
    role = serializers.CharField(required=False, default='gate_scanner')
    capabilities = serializers.ListField(
        child=serializers.CharField(), required=False, default=list
    )
    gate_name = serializers.CharField(required=False, allow_blank=True, default='')
    shift_start = serializers.DateTimeField(required=False, allow_null=True)
    shift_end = serializers.DateTimeField(required=False, allow_null=True)
    instructions = serializers.CharField(required=False, allow_blank=True, default='')


class WizardSubmitGuestSerializer(serializers.Serializer):
    guest_id = serializers.IntegerField(required=False, allow_null=True)
    snapshot_name = serializers.CharField(max_length=255, min_length=1)
    snapshot_phone = serializers.CharField(max_length=32)
    allowed_companions = serializers.IntegerField(required=False, default=0, min_value=0)
    table_number = serializers.CharField(required=False, allow_null=True, allow_blank=True)
    seat_locked = serializers.BooleanField(required=False, default=False)

    def validate_snapshot_phone(self, value):
        normalized = normalize_phone_number(value)
        if not normalized:
            raise serializers.ValidationError('Invalid phone number format.')
        return normalized


class WizardSubmitTableSerializer(serializers.Serializer):
    table_number = serializers.CharField(max_length=32)
    name = serializers.CharField(max_length=255, required=False, allow_blank=True, default='')
    capacity = serializers.IntegerField(min_value=1, default=10)
    shape = serializers.CharField(max_length=32, required=False, default='round')
    zone = serializers.CharField(max_length=64, required=False, allow_blank=True, default='')
    pos_x = serializers.FloatField(required=False, allow_null=True)
    pos_y = serializers.FloatField(required=False, allow_null=True)


class WizardSubmitHostSerializer(serializers.Serializer):
    name = serializers.CharField(max_length=120)
    phone = serializers.CharField(max_length=32)
    notes = serializers.CharField(max_length=300, required=False, allow_blank=True, default='')

    def validate_phone(self, value):
        normalized = normalize_phone_number(value, default_country_code='218')
        if not normalized or len(normalized) < 7:
            raise serializers.ValidationError('Invalid host phone number.')
        return normalized


class WizardSubmitPassConfigSerializer(serializers.Serializer):
    quota = serializers.IntegerField(required=False, allow_null=True, min_value=1)
    valid_from = serializers.DateTimeField(required=False, allow_null=True)
    valid_until = serializers.DateTimeField(required=False, allow_null=True)
    separate_per_host = serializers.BooleanField(required=False, default=False)
    label = serializers.CharField(max_length=120, required=False, allow_blank=True, default='')


class WizardSubmitPayloadSerializer(serializers.Serializer):
    draft_id = serializers.CharField(max_length=64, required=True)
    publish = serializers.BooleanField(required=False, default=False)
    event = WizardSubmitEventSerializer(required=True)
    staff = serializers.ListSerializer(
        child=WizardSubmitStaffSerializer(), required=False, default=list
    )
    guests = serializers.ListSerializer(
        child=WizardSubmitGuestSerializer(), required=False, default=list
    )
    tables = serializers.ListSerializer(
        child=WizardSubmitTableSerializer(), required=False, default=list
    )
    hosts = serializers.ListSerializer(
        child=WizardSubmitHostSerializer(), required=False, default=list
    )
    pass_config = WizardSubmitPassConfigSerializer(required=False, allow_null=True)

    def validate_hosts(self, value):
        if len(value) > 25:
            raise serializers.ValidationError('Maximum 25 hosts allowed per event.')
        return value

    def validate_staff(self, value):
        if len(value) > 50:
            raise serializers.ValidationError('Maximum 50 staff assignments allowed per event.')
        return value

    def validate_guests(self, value):
        if len(value) > 500:
            raise serializers.ValidationError('Maximum 500 guests allowed per event creation.')
        seen_phones = set()
        for g in value:
            phone = g.get('snapshot_phone')
            if phone in seen_phones:
                raise serializers.ValidationError(
                    f"Duplicate phone number '{phone}' in guest list."
                )
            seen_phones.add(phone)
        return value

    def validate_tables(self, value):
        if len(value) > 100:
            raise serializers.ValidationError('Maximum 100 tables allowed per event creation.')
        seen_numbers = set()
        for t in value:
            num = str(t.get('table_number'))
            if num in seen_numbers:
                raise serializers.ValidationError(
                    f"Duplicate table number '{num}' in tables list."
                )
            seen_numbers.add(num)
        return value
