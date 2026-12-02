import re
from django.utils import timezone
from rest_framework import serializers
from .models import Guest, GuestGroup, GuestGroupMembership
from events.text_utils import normalize_arabic_text, normalize_phone_number


class GuestGroupSerializer(serializers.ModelSerializer):
    member_count = serializers.IntegerField(read_only=True, default=0)

    class Meta:
        model = GuestGroup
        fields = ['id', 'name', 'color', 'description', 'created_at', 'member_count']
        read_only_fields = ['id', 'created_at', 'member_count']


class DirectoryGuestSerializer(serializers.ModelSerializer):
    groups = GuestGroupSerializer(many=True, read_only=True)
    group_ids = serializers.PrimaryKeyRelatedField(
        queryset=GuestGroup.objects.all(),
        many=True,
        write_only=True,
        required=False,
    )
    events_count = serializers.IntegerField(read_only=True, default=0)

    class Meta:
        model = Guest
        fields = [
            'id', 'name', 'phone', 'email', 'default_companions', 'notes',
            'do_not_message', 'opted_out_at',
            'is_active', 'groups', 'group_ids', 'events_count',
            'created_at', 'updated_at',
        ]
        read_only_fields = ['id', 'opted_out_at', 'created_at', 'updated_at', 'events_count']

    def validate_phone(self, value):
        normalized = normalize_phone_number(value)
        if not normalized:
            raise serializers.ValidationError("A valid phone number is required.")
        # Ensure unique per tenant
        qs = Guest.objects.filter(phone=normalized)
        if self.instance:
            qs = qs.exclude(pk=self.instance.pk)
        if qs.exists():
            raise serializers.ValidationError("A contact with this phone number already exists in your directory.")
        return normalized

    def validate_email(self, value):
        if value:
            clean_email = value.strip().lower()
            qs = Guest.objects.filter(email__iexact=clean_email)
            if self.instance:
                qs = qs.exclude(pk=self.instance.pk)
            if qs.exists():
                raise serializers.ValidationError("A contact with this email already exists in your directory.")
            return clean_email
        return ''

    def create(self, validated_data):
        group_ids = validated_data.pop('group_ids', [])
        if validated_data.get('do_not_message') and not validated_data.get('opted_out_at'):
            validated_data['opted_out_at'] = timezone.now()
        user = self.context.get('request').user if self.context.get('request') else None
        if user and not user.is_anonymous:
            validated_data['created_by'] = user
        guest = super().create(validated_data)
        if group_ids:
            for g in group_ids:
                GuestGroupMembership.objects.get_or_create(guest=guest, group=g)
        return guest

    def update(self, instance, validated_data):
        group_ids = validated_data.pop('group_ids', None)
        if 'do_not_message' in validated_data:
            if validated_data['do_not_message'] and not instance.do_not_message:
                validated_data['opted_out_at'] = timezone.now()
            elif not validated_data['do_not_message']:
                validated_data['opted_out_at'] = None
        guest = super().update(instance, validated_data)
        if group_ids is not None:
            guest.group_memberships.all().delete()
            for g in group_ids:
                GuestGroupMembership.objects.create(guest=guest, group=g)
        return guest
