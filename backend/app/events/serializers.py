import re
from django.db import transaction
from django.db.models import Count, Q, Sum
from django.utils import timezone
from rest_framework import serializers

from .models import (
    Venue, Event, Table, Guest, Task, StaffShift, CheckInLog,
    EventStatus, EventStaff, AccessMode, EventHost, EventPass,
)


class VenueSerializer(serializers.ModelSerializer):
    latitude = serializers.DecimalField(
        max_digits=9, decimal_places=6, required=False, allow_null=True, coerce_to_string=False
    )
    longitude = serializers.DecimalField(
        max_digits=9, decimal_places=6, required=False, allow_null=True, coerce_to_string=False
    )
    directions_url_google = serializers.ReadOnlyField()
    directions_url_apple = serializers.ReadOnlyField()
    directions_url_waze = serializers.ReadOnlyField()
    view_url_google = serializers.ReadOnlyField()
    events_count = serializers.IntegerField(read_only=True, default=0)
    has_location = serializers.SerializerMethodField()
    events_summary = serializers.SerializerMethodField()
    event_state = serializers.SerializerMethodField()

    class Meta:
        model = Venue
        fields = [
            'id', 'name', 'description', 'address', 'city',
            'latitude', 'longitude', 'place_id', 'location_source',
            'maps_source_url', 'location_confirmed_at', 'maps_url',
            'capacity', 'contact_phone', 'is_active', 'created_at', 'updated_at',
            'directions_url_google', 'directions_url_apple',
            'directions_url_waze', 'view_url_google',
            'events_count', 'has_location', 'events_summary', 'event_state',
        ]
        read_only_fields = [
            'id', 'created_at', 'updated_at',
            'directions_url_google', 'directions_url_apple',
            'directions_url_waze', 'view_url_google',
            'events_count', 'has_location', 'events_summary', 'event_state',
        ]

    def get_has_location(self, obj):
        return obj.latitude is not None and obj.longitude is not None

    def get_events_summary(self, obj):
        if hasattr(obj, 'events_upcoming_count'):
            upcoming_count = getattr(obj, 'events_upcoming_count', 0) or 0
            live_count = getattr(obj, 'events_live_count', 0) or 0
            total_count = getattr(obj, 'events_total_count', 0) or 0
            next_date = getattr(obj, 'events_next_date', None)
        else:
            evs = obj.events.filter(is_active=True)
            upcoming_count = evs.filter(status=EventStatus.UPCOMING).count()
            live_count = evs.filter(status=EventStatus.LIVE).count()
            total_count = evs.count()
            next_date = evs.filter(status=EventStatus.UPCOMING).order_by('date').values_list('date', flat=True).first()

        return {
            'upcoming_count': upcoming_count,
            'live_count': live_count,
            'total_count': total_count,
            'next_event_at': next_date.isoformat() if next_date else None,
        }

    def get_event_state(self, obj):
        if hasattr(obj, 'events_live_count'):
            live_count = getattr(obj, 'events_live_count', 0) or 0
            upcoming_count = getattr(obj, 'events_upcoming_count', 0) or 0
        else:
            evs = obj.events.filter(is_active=True)
            live_count = evs.filter(status=EventStatus.LIVE).count()
            upcoming_count = evs.filter(status=EventStatus.UPCOMING).count()

        if live_count > 0:
            return 'live'
        if upcoming_count > 0:
            return 'upcoming'
        return 'none'

    def to_internal_value(self, data):
        """Pre-processes raw data before DecimalField validation to safely round GPS floats to 6 decimal places."""
        if isinstance(data, dict):
            data = data.copy()
            if 'latitude' in data and data['latitude'] is not None and data['latitude'] != '':
                try:
                    data['latitude'] = f"{round(float(data['latitude']), 6):.6f}"
                except (ValueError, TypeError):
                    pass
            if 'longitude' in data and data['longitude'] is not None and data['longitude'] != '':
                try:
                    data['longitude'] = f"{round(float(data['longitude']), 6):.6f}"
                except (ValueError, TypeError):
                    pass
        return super().to_internal_value(data)

    def validate_contact_phone(self, value):
        if value:
            cleaned = re.sub(r'[\s\-\(\)]', '', value)
            # Accepts international +E.164 (+966...), standard numbers (966...), or domestic starting with 0 (05..., 09...)
            if not re.match(r'^(\+?[1-9]\d{6,14}|0\d{8,14})$', cleaned):
                raise serializers.ValidationError(
                    "Invalid phone format. Must be a valid phone number (e.g. +966512345678 or 0512345678)."
                )
        return value

    def validate(self, attrs):
        lat = attrs.get('latitude')
        lng = attrs.get('longitude')

        # For new venues, coordinates are mandatory
        if self.instance is None:
            if lat is None or lng is None:
                raise serializers.ValidationError("Pick the venue location on the map.")

        # Both or neither
        if (lat is None and lng is not None) or (lat is not None and lng is None):
            raise serializers.ValidationError("Both latitude and longitude must be provided together.")

        if lat is not None and lng is not None:
            if float(lat) == 0.0 and float(lng) == 0.0:
                raise serializers.ValidationError("Invalid coordinates (0, 0). Pick the venue location on the map.")
            if not (-90 <= float(lat) <= 90):
                raise serializers.ValidationError({"latitude": "Latitude must be between -90 and 90 degrees."})
            if not (-180 <= float(lng) <= 180):
                raise serializers.ValidationError({"longitude": "Longitude must be between -180 and 180 degrees."})

        return attrs


class VenueNestedSerializer(serializers.ModelSerializer):
    """Minimal read-only representation embedded inside Event responses."""
    latitude = serializers.DecimalField(
        max_digits=9, decimal_places=6, read_only=True, coerce_to_string=False
    )
    longitude = serializers.DecimalField(
        max_digits=9, decimal_places=6, read_only=True, coerce_to_string=False
    )
    gates = serializers.SerializerMethodField()
    directions_url_google = serializers.ReadOnlyField()
    directions_url_apple = serializers.ReadOnlyField()
    directions_url_waze = serializers.ReadOnlyField()
    view_url_google = serializers.ReadOnlyField()

    class Meta:
        model = Venue
        fields = [
            'id', 'name', 'address', 'city', 'latitude', 'longitude',
            'place_id', 'directions_url_google', 'directions_url_apple',
            'directions_url_waze', 'view_url_google', 'gates',
        ]
        read_only_fields = fields

    def get_gates(self, obj):
        event = self.context.get('event')
        if event:
            return list(
                event.staff_shifts.values_list('gate_name', flat=True).distinct().order_by('gate_name')
            )
        return list(
            obj.events.values_list('staff_shifts__gate_name', flat=True).distinct().order_by('staff_shifts__gate_name')
        )


class TableSerializer(serializers.ModelSerializer):
    seated_count = serializers.SerializerMethodField()
    available_seats = serializers.SerializerMethodField()
    is_full = serializers.SerializerMethodField()

    class Meta:
        model = Table
        fields = [
            'id', 'event', 'table_number', 'name', 'capacity',
            'shape', 'zone', 'pos_x', 'pos_y',
            'seated_count', 'available_seats', 'is_full',
        ]
        read_only_fields = ['id', 'seated_count', 'available_seats', 'is_full']

    def get_seated_count(self, obj):
        return obj.seated_count

    def get_available_seats(self, obj):
        return obj.available_seats

    def get_is_full(self, obj):
        return obj.is_full


class GuestSerializer(serializers.ModelSerializer):
    table_number = serializers.CharField(source='table.table_number', read_only=True, default=None)
    table_name = serializers.CharField(source='table.table_number', read_only=True, default=None)

    class Meta:
        model = Guest
        fields = [
            'id', 'event', 'guest', 'table', 'table_number', 'table_name', 'name', 'phone', 'allowed_companions',
            'confirmed_companions', 'rsvp_status', 'rsvp_source', 'whatsapp_status', 'whatsapp_error',
            'whatsapp_sent_at', 'whatsapp_delivered_at', 'whatsapp_read_at', 'whatsapp_failed_at',
            'do_not_message', 'opted_out_at',
            'rsvp_responded_at', 'seat_locked', 'qr_token', 'rsvp_token', 'source', 'is_confirmed',
            'is_checked_in', 'confirmed_at', 'created_at',
        ]
        read_only_fields = ['id', 'qr_token', 'rsvp_token', 'opted_out_at', 'is_checked_in', 'confirmed_at', 'created_at']

    def to_representation(self, instance):
        data = super().to_representation(instance)
        request = self.context.get('request')
        if request and getattr(request.user, 'is_staff_role', False):
            has_view_phone = False
            event_id = getattr(instance, 'event_id', None)
            if event_id:
                from .models import EventStaff
                assignment = EventStaff.objects.filter(event_id=event_id, staff_id=request.user.id).first()
                if assignment and assignment.has_capability('view_phone_numbers'):
                    has_view_phone = True
            if not has_view_phone:
                raw_phone = data.get('phone') or ''
                if len(raw_phone) > 3:
                    data['phone'] = '•' * (len(raw_phone) - 3) + raw_phone[-3:]
        return data

    def validate_rsvp_status(self, value):
        from .models import RSVPStatus
        if value not in RSVPStatus.values:
            raise serializers.ValidationError(f"Invalid RSVP status '{value}'. Allowed: {RSVPStatus.values}")
        return value

    def validate(self, attrs):
        table = attrs.get('table') or getattr(self.instance, 'table', None)
        event = attrs.get('event') or getattr(self.instance, 'event', None)
        if table and event and table.event_id != event.id:
            raise serializers.ValidationError({"table": "That table does not belong to this event."})

        if table:
            from django.db import transaction
            from django.db.models import Sum
            confirmed_comp = attrs.get('confirmed_companions', getattr(self.instance, 'confirmed_companions', 0))
            allowed_comp = attrs.get('allowed_companions', getattr(self.instance, 'allowed_companions', 0))
            rsvp = attrs.get('rsvp_status', getattr(self.instance, 'rsvp_status', 'pending'))
            party_size = 1 + (confirmed_comp if rsvp == 'confirmed' else allowed_comp)

            with transaction.atomic():
                locked_table = Table.objects.select_for_update().get(id=table.id)
                current_seated = locked_table.guests.exclude(id=getattr(self.instance, 'id', None)).count() + (
                    locked_table.guests.exclude(id=getattr(self.instance, 'id', None)).aggregate(
                        c=Sum('confirmed_companions')
                    )['c'] or 0
                )
                if current_seated + party_size > locked_table.capacity:
                    raise serializers.ValidationError(
                        {"table": f"Table {locked_table.table_number} does not have enough capacity (max {locked_table.capacity}, currently {current_seated}, party size {party_size})."}
                    )
        return attrs


class GuestRSVPSerializer(serializers.ModelSerializer):
    """
    Minimal, public-facing shape used on the guest's RSVP confirmation page.
    Looked up by qr_token — never by primary key — so guests can't enumerate
    each other's invitations. See events/views.py GuestRSVPView.
    """
    event_title = serializers.CharField(source='event.title', read_only=True)
    event_date = serializers.DateTimeField(source='event.date', read_only=True)
    venue_name = serializers.CharField(source='event.effective_venue_name', read_only=True, default='')
    venue_address = serializers.CharField(source='event.effective_venue_address', read_only=True, default='')
    venue_latitude = serializers.DecimalField(source='event.effective_latitude', max_digits=9, decimal_places=6, read_only=True, default=None)
    venue_longitude = serializers.DecimalField(source='event.effective_longitude', max_digits=9, decimal_places=6, read_only=True, default=None)
    directions_url_google = serializers.CharField(source='event.venue.directions_url_google', read_only=True, default=None)
    directions_url_apple = serializers.CharField(source='event.venue.directions_url_apple', read_only=True, default=None)
    directions_url_waze = serializers.CharField(source='event.venue.directions_url_waze', read_only=True, default=None)
    view_url_google = serializers.CharField(source='event.venue.view_url_google', read_only=True, default=None)
    table_number = serializers.CharField(source='table.table_number', read_only=True, default=None)

    class Meta:
        model = Guest
        fields = [
            'name', 'allowed_companions', 'is_confirmed', 'qr_token',
            'event_title', 'event_date', 'venue_name', 'venue_address',
            'venue_latitude', 'venue_longitude',
            'directions_url_google', 'directions_url_apple', 'directions_url_waze', 'view_url_google',
            'table_number',
        ]
        read_only_fields = fields


class EventStaffSerializer(serializers.ModelSerializer):
    staff_username = serializers.CharField(source='staff.username', read_only=True)
    staff_full_name = serializers.CharField(source='staff.full_name', read_only=True)
    staff_phone = serializers.CharField(source='staff.phone_number', read_only=True)

    class Meta:
        model = EventStaff
        fields = [
            'id', 'event', 'staff', 'staff_username', 'staff_full_name', 'staff_phone',
            'role', 'capabilities', 'gate_name', 'shift_start', 'shift_end',
            'instructions', 'source', 'accepted_at', 'created_at', 'updated_at',
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class EventHostSerializer(serializers.ModelSerializer):
    class Meta:
        model = EventHost
        fields = [
            'id', 'event', 'name', 'phone', 'notes',
            'created_at', 'updated_at', 'version',
        ]
        read_only_fields = ['id', 'created_at', 'updated_at', 'version']

    def validate_phone(self, value):
        if not value:
            return ''
        from .text_utils import normalize_phone_number
        norm = normalize_phone_number(value, default_country_code='218')
        if not norm or len(norm) < 7:
            raise serializers.ValidationError('Invalid host phone number.')
        return norm


class EventPassSerializer(serializers.ModelSerializer):
    qr_payload = serializers.CharField(read_only=True)
    host_name = serializers.CharField(source='host.name', read_only=True, default=None)
    host_phone = serializers.CharField(source='host.phone', read_only=True, default=None)

    class Meta:
        model = EventPass
        fields = [
            'id', 'event', 'host', 'host_name', 'host_phone',
            'token', 'previous_token', 'qr_payload', 'label', 'quota',
            'valid_from', 'valid_until', 'revoked_at', 'entered_count',
            'card_sent_at', 'created_at', 'updated_at', 'version',
        ]
        read_only_fields = [
            'id', 'token', 'previous_token', 'qr_payload', 'entered_count',
            'revoked_at', 'card_sent_at', 'created_at', 'updated_at', 'version',
        ]

    def validate(self, attrs):
        event = attrs.get('event') or getattr(self.instance, 'event', None)
        host = attrs.get('host') if 'host' in attrs else getattr(self.instance, 'host', None)
        if host and event and host.event_id != event.id:
            raise serializers.ValidationError({'host': 'Host does not belong to this event.'})
        vf = attrs.get('valid_from', getattr(self.instance, 'valid_from', None))
        vu = attrs.get('valid_until', getattr(self.instance, 'valid_until', None))
        if vf and vu and vu <= vf:
            raise serializers.ValidationError({'valid_until': 'valid_until must be after valid_from.'})
        return attrs

    def to_representation(self, instance):
        data = super().to_representation(instance)
        request = self.context.get('request')
        user = getattr(request, 'user', None) if request else self.context.get('user')
        if user and getattr(user, 'is_staff_role', False):
            data['host'] = None
            data['host_name'] = None
            data['host_phone'] = None
        return data


class EventSerializer(serializers.ModelSerializer):
    venue = serializers.PrimaryKeyRelatedField(
        queryset=Venue.objects.all(), required=False, allow_null=True
    )
    venue_name = serializers.CharField(required=False, allow_blank=True)
    starts_at = serializers.DateTimeField(source='date', required=False)
    duration_minutes = serializers.IntegerField(read_only=True)
    assigned_staff_members = EventStaffSerializer(source='event_staff_assignments', many=True, read_only=True)
    guest_count = serializers.SerializerMethodField()
    confirmed_count = serializers.SerializerMethodField()
    checked_in_count = serializers.SerializerMethodField()
    guest_summary = serializers.SerializerMethodField()
    pass_summary = serializers.SerializerMethodField()
    task_summary = serializers.SerializerMethodField()

    class Meta:
        model = Event
        fields = [
            'id', 'organizer', 'title', 'description', 'date', 'starts_at', 'ends_at',
            'duration_minutes', 'wizard_step', 'published_at', 'access_mode', 'invitation_config',
            'send_window_start', 'send_window_end', 'send_timezone',
            'venue', 'venue_name', 'venue_address', 'status', 'is_active',
            'expected_guests', 'details_changed_after_invite', 'cancelled_at', 'cancel_reason',
            'created_at', 'assigned_staff_members', 'guest_count', 'confirmed_count', 'checked_in_count', 'guest_summary',
            'pass_summary', 'task_summary',
        ]
        read_only_fields = [
            'id', 'organizer', 'created_at', 'cancelled_at', 'details_changed_after_invite',
            'duration_minutes', 'assigned_staff_members', 'guest_count', 'confirmed_count', 'checked_in_count', 'guest_summary',
            'pass_summary', 'task_summary',
        ]

    def validate_invitation_config(self, value):
        from invitations.validators import validate_invitation_config
        try:
            return validate_invitation_config(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc

    def validate(self, attrs):
        # Support starts_at payload input as alias for date
        if 'starts_at' in attrs:
            attrs['date'] = attrs.pop('starts_at')

        venue = attrs.get('venue')
        venue_name = attrs.get('venue_name')
        status_val = attrs.get('status') or getattr(self.instance, 'status', EventStatus.UPCOMING)

        # For drafts, venue can be optional until publishing
        if status_val != EventStatus.DRAFT:
            if not venue and not venue_name and not (self.instance and (self.instance.venue or self.instance.venue_name)):
                raise serializers.ValidationError({"venue_name": "Either venue or venue_name must be provided."})

        date = attrs.get('date') or getattr(self.instance, 'date', None)
        ends_at = attrs.get('ends_at') or getattr(self.instance, 'ends_at', None)

        if date and not ends_at:
            from datetime import timedelta
            ends_at = date + timedelta(hours=4)
            attrs['ends_at'] = ends_at

        if date and ends_at and ends_at <= date:
            raise serializers.ValidationError({"ends_at": "End date and time must be strictly after start date and time."})

        # For non-draft new events, start date cannot be in the past (allowing 5 mins buffer for clock drift)
        if self.instance is None and date and status_val != EventStatus.DRAFT:
            from django.utils import timezone
            from datetime import timedelta
            if date < timezone.now() - timedelta(minutes=5):
                raise serializers.ValidationError({"date": "Start date and time cannot be in the past for new events."})

        return attrs

    def to_representation(self, instance):
        ret = super().to_representation(instance)
        request = self.context.get('request')
        user = getattr(request, 'user', None) if request else self.context.get('user')
        if user and getattr(user, 'is_staff_role', False):
            ret['invitation_config'] = {}
        if instance.venue:
            ret['venue'] = VenueNestedSerializer(instance.venue, context={'event': instance}).data
        else:
            ret['venue'] = None
        return ret

    def get_guest_count(self, obj):
        if hasattr(obj, 'annotated_guest_count'):
            return obj.annotated_guest_count
        return obj.guests.count()

    def get_confirmed_count(self, obj):
        if hasattr(obj, 'annotated_confirmed_count'):
            return obj.annotated_confirmed_count
        return obj.guests.filter(rsvp_status='confirmed').count()

    def get_checked_in_count(self, obj):
        if hasattr(obj, 'annotated_checked_in_count'):
            return obj.annotated_checked_in_count
        return obj.guests.filter(is_checked_in=True).count()

    def get_guest_summary(self, obj):
        from django.db.models import Sum
        invited = getattr(obj, 'annotated_guest_count', None)
        if invited is None:
            invited = obj.guests.count()
            confirmed = obj.guests.filter(rsvp_status='confirmed').count()
            declined = obj.guests.filter(rsvp_status='declined').count()
            pending = obj.guests.filter(rsvp_status='pending').count()
            checked_in = obj.guests.filter(is_checked_in=True).count()
            sent_invites = obj.guests.filter(whatsapp_status__in=['sent', 'delivered', 'read']).count()
            allowed_comp = obj.guests.aggregate(Sum('allowed_companions'))['allowed_companions__sum'] or 0
            confirmed_comp = obj.guests.filter(rsvp_status='confirmed').aggregate(Sum('confirmed_companions'))['confirmed_companions__sum'] or 0
        else:
            confirmed = getattr(obj, 'annotated_confirmed_count', 0) or 0
            declined = getattr(obj, 'annotated_declined_count', 0) or 0
            pending = getattr(obj, 'annotated_pending_count', 0) or 0
            checked_in = getattr(obj, 'annotated_checked_in_count', 0) or 0
            sent_invites = obj.guests.filter(whatsapp_status__in=['sent', 'delivered', 'read']).count()
            allowed_comp = getattr(obj, 'annotated_allowed_companions', 0) or 0
            confirmed_comp = getattr(obj, 'annotated_confirmed_companions', 0) or 0

        return {
            'total_people': invited + allowed_comp,
            'invited_count': invited,
            'sent': sent_invites,
            'confirmed': confirmed,
            'confirmed_total': confirmed + confirmed_comp,
            'declined': declined,
            'pending': pending,
            'checked_in': checked_in,
        }

    def get_pass_summary(self, obj):
        passes = getattr(obj, 'prefetched_passes', None)
        if passes is None:
            passes = list(obj.passes.order_by('id'))
        pass_items = [
            {
                'id': p.id,
                'label': p.label,
                'quota': p.quota,
                'entered': p.entered_count,
            }
            for p in passes
        ]
        entered_total = sum((p.entered_count or 0) for p in passes)
        quotas = [p.quota for p in passes if p.quota is not None]
        quota_total = sum(quotas) if quotas else None
        return {
            'passes': pass_items,
            'entered_total': entered_total,
            'quota_total': quota_total,
        }

    def get_task_summary(self, obj):
        now = timezone.now()
        aggs = obj.tasks.aggregate(
            total=Count('id'),
            done=Count('id', filter=Q(is_completed=True)),
            overdue=Count('id', filter=Q(is_completed=False, due_at__isnull=False, due_at__lt=now)),
        )
        next_due_qs = obj.tasks.filter(is_completed=False).select_related('assigned_to').order_by('due_at')[:3]
        next_due = [
            {
                'id': t.id,
                'title': t.title,
                'due_at': t.due_at.isoformat() if t.due_at else None,
                'priority': t.priority,
                'status': t.status,
                'assigned_to_name': (getattr(t.assigned_to, 'full_name', '') or t.assigned_to.username) if t.assigned_to else None,
            }
            for t in next_due_qs
        ]
        return {
            'total': aggs['total'] or 0,
            'done': aggs['done'] or 0,
            'overdue': aggs['overdue'] or 0,
            'next_due': next_due,
        }


class CheckInLogSerializer(serializers.ModelSerializer):
    guest_name = serializers.CharField(source='guest.name', read_only=True, default='')
    staff_username = serializers.CharField(source='staff.username', read_only=True, default='')

    class Meta:
        model = CheckInLog
        fields = [
            'id', 'guest', 'guest_name', 'event_pass',
            'staff', 'staff_username', 'companions_count',
            'party_size', 'source', 'timestamp',
        ]
        read_only_fields = fields

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data['pass'] = data.pop('event_pass', None)
        return data


class QRScanSerializer(serializers.Serializer):
    """POST body for the gate scanner: just the token read off the QR code."""
    qr_token = serializers.CharField(max_length=64)
    companions_count = serializers.IntegerField(min_value=0, required=False, default=0)


class TaskSerializer(serializers.ModelSerializer):
    event_title = serializers.CharField(source='event.title', read_only=True)
    assigned_to_username = serializers.CharField(source='assigned_to.username', read_only=True, default=None)
    assigned_to_name = serializers.SerializerMethodField()
    assigned_to_initials = serializers.SerializerMethodField()
    due_at = serializers.DateTimeField(required=False, allow_null=True)
    due_date = serializers.DateTimeField(source='due_at', required=False, allow_null=True)
    status = serializers.CharField(read_only=True)
    completed_by_name = serializers.SerializerMethodField()
    created_by_name = serializers.SerializerMethodField()

    class Meta:
        model = Task
        fields = [
            'id', 'event', 'event_title', 'title', 'description', 'assigned_to',
            'assigned_to_username', 'assigned_to_name', 'assigned_to_initials',
            'due_at', 'due_date', 'priority', 'is_completed', 'completed_at',
            'completed_by', 'completed_by_name', 'created_by', 'created_by_name',
            'created_at', 'updated_at', 'version', 'source', 'suggested_key', 'status',
        ]
        read_only_fields = [
            'id', 'created_at', 'updated_at', 'version', 'completed_at',
            'completed_by', 'created_by', 'status', 'event_title',
            'assigned_to_name', 'assigned_to_initials',
            'completed_by_name', 'created_by_name',
        ]

    def get_assigned_to_name(self, obj):
        if not obj.assigned_to:
            return None
        return getattr(obj.assigned_to, 'full_name', '') or obj.assigned_to.get_full_name() or obj.assigned_to.username

    def get_assigned_to_initials(self, obj):
        if not obj.assigned_to:
            return None
        name = (getattr(obj.assigned_to, 'full_name', '') or obj.assigned_to.username).strip()
        return name[:1].upper() if name else 'U'

    def get_completed_by_name(self, obj):
        if not obj.completed_by:
            return None
        return getattr(obj.completed_by, 'full_name', '') or obj.completed_by.get_full_name() or obj.completed_by.username

    def get_created_by_name(self, obj):
        if not obj.created_by:
            return None
        return getattr(obj.created_by, 'full_name', '') or obj.created_by.get_full_name() or obj.created_by.username

    def validate(self, attrs):
        event = attrs.get('event') or getattr(self.instance, 'event', None)
        assigned_to = attrs.get('assigned_to') if 'assigned_to' in attrs else getattr(self.instance, 'assigned_to', None)

        # Check event status for task creation
        if self.instance is None and event:
            if event.status in (EventStatus.FINISHED, EventStatus.CANCELLED):
                raise serializers.ValidationError({
                    'event': 'Cannot create tasks for finished or cancelled events.',
                    'code': 'event_not_open',
                })

        # Check assignee validity
        if assigned_to and event:
            is_event_staff = event.assigned_staff.filter(id=assigned_to.id).exists()
            is_organizer_or_owner = (
                getattr(assigned_to, 'is_organizer_role', False)
                or getattr(assigned_to, 'is_owner_role', False)
                or getattr(assigned_to, 'is_admin_role', False)
                or (getattr(assigned_to, 'role', '') in ('organizer', 'owner', 'admin'))
            )
            if not (is_event_staff or is_organizer_or_owner):
                raise serializers.ValidationError({
                    'assigned_to': 'Assignee must be an organizer or assigned staff for this event.',
                    'code': 'invalid_assignee',
                })
        return attrs


class StaffShiftSerializer(serializers.ModelSerializer):
    staff_username = serializers.CharField(source='staff.username', read_only=True, default=None)

    class Meta:
        model = StaffShift
        fields = [
            'id', 'event', 'staff', 'staff_username', 'gate_name',
            'start_time', 'end_time', 'instructions', 'created_at',
        ]
        read_only_fields = ['id', 'created_at']
