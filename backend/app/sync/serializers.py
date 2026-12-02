from rest_framework import serializers
from django.utils import timezone
from django.db.models import Count, Q, Sum
from events.models import (
    Venue, Event, Table, EventGuest, Task, StaffShift,
    RSVPStatus, WhatsAppStatus, EventStaff, CheckInLog, EventHost, EventPass,
)
from guests.models import Guest, GuestGroup, GuestGroupMembership
from accounts.models import User
from notifications.models import Notification
from notifications.serializers import SyncNotificationSerializer


class SyncVenueSerializer(serializers.ModelSerializer):
    latitude = serializers.DecimalField(
        max_digits=9, decimal_places=6, required=False, allow_null=True, coerce_to_string=False
    )
    longitude = serializers.DecimalField(
        max_digits=9, decimal_places=6, required=False, allow_null=True, coerce_to_string=False
    )

    class Meta:
        model = Venue
        fields = [
            'id', 'name', 'description', 'address', 'city',
            'latitude', 'longitude', 'maps_url', 'capacity',
            'contact_phone', 'is_active', 'version', 'updated_at',
        ]


class SyncEventSerializer(serializers.ModelSerializer):
    guest_summary = serializers.SerializerMethodField()
    pass_summary = serializers.SerializerMethodField()
    task_summary = serializers.SerializerMethodField()

    class Meta:
        model = Event
        fields = [
            'id', 'organizer', 'title', 'description', 'date',
            'ends_at', 'expected_guests', 'details_changed_after_invite',
            'cancelled_at', 'cancel_reason', 'venue', 'venue_name',
            'venue_address', 'is_active', 'status', 'access_mode', 'invitation_config',
            'send_window_start', 'send_window_end', 'send_timezone',
            'wizard_step', 'published_at', 'guest_summary', 'pass_summary',
            'task_summary', 'version', 'updated_at',
        ]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        user = self.context.get('user')
        if user and getattr(user, 'is_staff_role', False):
            data['invitation_config'] = {}
        return data

    def get_pass_summary(self, obj):
        passes = getattr(obj, 'prefetched_passes', None)
        if passes is None:
            passes = list(obj.passes.order_by('id'))
        quotas = [p.quota for p in passes if p.quota is not None]
        return {
            'passes': [
                {
                    'id': p.id,
                    'label': p.label,
                    'quota': p.quota,
                    'entered': p.entered_count,
                }
                for p in passes
            ],
            'entered_total': sum((p.entered_count or 0) for p in passes),
            'quota_total': sum(quotas) if quotas else None,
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

    def get_guest_summary(self, obj):
        # Efficient aggregation
        aggregates = obj.guests.aggregate(
            total_guests=Count('id'),
            total_sent=Count('id', filter=Q(whatsapp_status__in=[WhatsAppStatus.SENT, WhatsAppStatus.DELIVERED, WhatsAppStatus.READ])),
            total_accepted=Count('id', filter=Q(rsvp_status=RSVPStatus.CONFIRMED)),
            total_declined=Count('id', filter=Q(rsvp_status=RSVPStatus.DECLINED)),
            total_pending=Count('id', filter=Q(rsvp_status=RSVPStatus.PENDING)),
            total_checked_in=Count('id', filter=Q(is_checked_in=True)),
            allowed_comp=Sum('allowed_companions'),
            confirmed_comp=Sum('confirmed_companions', filter=Q(rsvp_status=RSVPStatus.CONFIRMED)),
        )
        total_guests = aggregates['total_guests'] or 0
        confirmed = aggregates['total_accepted'] or 0
        confirmed_people = confirmed + (aggregates['confirmed_comp'] or 0)
        total_people = total_guests + (aggregates['allowed_comp'] or 0)
        return {
            'total_guests': total_guests,
            'total_people': total_people,
            'invited_count': total_guests,
            'sent': aggregates['total_sent'] or 0,
            'confirmed': confirmed,
            'confirmed_total': confirmed_people,
            'declined': aggregates['total_declined'] or 0,
            'pending': aggregates['total_pending'] or 0,
            'checked_in': aggregates['total_checked_in'] or 0,
            'expected_guests': obj.expected_guests,
            'confirmed_people': confirmed_people,
        }


class SyncTableSerializer(serializers.ModelSerializer):
    seated_count = serializers.SerializerMethodField()

    class Meta:
        model = Table
        fields = [
            'id', 'event', 'table_number', 'name', 'capacity',
            'shape', 'zone', 'pos_x', 'pos_y',
            'seated_count', 'version', 'updated_at',
        ]

    def get_seated_count(self, obj):
        return obj.seated_count


class SyncGuestSerializer(serializers.ModelSerializer):
    group_ids = serializers.SerializerMethodField()

    class Meta:
        model = Guest
        fields = [
            'id', 'name', 'phone', 'default_companions', 'notes',
            'do_not_message', 'opted_out_at',
            'is_active', 'group_ids', 'version', 'updated_at',
        ]

    def get_group_ids(self, obj):
        if hasattr(obj, 'prefetched_group_ids'):
            return obj.prefetched_group_ids
        return list(obj.groups.values_list('id', flat=True))


class SyncGuestGroupSerializer(serializers.ModelSerializer):
    member_count = serializers.SerializerMethodField()

    class Meta:
        model = GuestGroup
        fields = [
            'id', 'name', 'color', 'description',
            'member_count', 'version', 'updated_at',
        ]

    def get_member_count(self, obj):
        if hasattr(obj, 'member_count'):
            return obj.member_count
        return obj.guests.filter(is_active=True).count()


class SyncGuestGroupMembershipSerializer(serializers.ModelSerializer):
    class Meta:
        model = GuestGroupMembership
        fields = [
            'id', 'guest', 'group', 'added_at', 'version',
        ]


class SyncEventGuestSerializer(serializers.ModelSerializer):
    name = serializers.CharField(source='snapshot_name', read_only=True)
    phone = serializers.CharField(source='snapshot_phone', read_only=True)
    table_number = serializers.CharField(source='table.table_number', read_only=True, default=None)

    class Meta:
        model = EventGuest
        fields = [
            'id', 'event', 'guest', 'name', 'phone',
            'snapshot_name', 'snapshot_phone',
            'allowed_companions', 'confirmed_companions',
            'qr_token', 'rsvp_token', 'rsvp_status', 'rsvp_source',
            'rsvp_sent_at', 'rsvp_responded_at', 'whatsapp_status', 'whatsapp_error',
            'whatsapp_sent_at', 'whatsapp_delivered_at', 'whatsapp_read_at', 'whatsapp_failed_at',
            'do_not_message', 'opted_out_at',
            'table', 'table_number', 'seat_locked', 'is_checked_in', 'source',
            'version', 'updated_at',
        ]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        # Fallback to guest record if snapshot fields were not populated
        if not data.get('name') and getattr(instance, 'guest', None):
            data['name'] = getattr(instance.guest, 'name', '')
            data['snapshot_name'] = data['name']
        if not data.get('phone') and getattr(instance, 'guest', None):
            data['phone'] = getattr(instance.guest, 'phone', '')
            data['snapshot_phone'] = data['phone']

        request = self.context.get('request')
        user = self.context.get('user') or (request.user if request else None)
        # Gate staff phone masking
        if user and getattr(user, 'is_staff_role', False):
            has_view_phone = False
            event_id = getattr(instance, 'event_id', None)
            if event_id:
                from events.models import EventStaff
                assignment = EventStaff.objects.filter(event_id=event_id, staff_id=user.id).first()
                if assignment and assignment.has_capability('view_phone_numbers'):
                    has_view_phone = True
            if not has_view_phone:
                raw_phone = data.get('phone') or data.get('snapshot_phone') or ''
                if len(raw_phone) > 3:
                    masked = '•' * (len(raw_phone) - 3) + raw_phone[-3:]
                    data['phone'] = masked
                    data['snapshot_phone'] = masked
        return data


class SyncTaskSerializer(serializers.ModelSerializer):
    due_at = serializers.DateTimeField(required=False, allow_null=True)
    due_date = serializers.DateTimeField(source='due_at', required=False, allow_null=True)
    status = serializers.CharField(read_only=True)

    class Meta:
        model = Task
        fields = [
            'id', 'event', 'title', 'description', 'assigned_to',
            'due_at', 'due_date', 'is_completed', 'completed_at', 'completed_by',
            'priority', 'source', 'suggested_key', 'status',
            'version', 'updated_at',
        ]


class SyncStaffShiftSerializer(serializers.ModelSerializer):
    class Meta:
        model = StaffShift
        fields = [
            'id', 'event', 'staff', 'gate_name', 'start_time',
            'end_time', 'instructions', 'version', 'updated_at',
        ]


class SyncStaffSerializer(serializers.ModelSerializer):
    status = serializers.CharField(source='derived_status', read_only=True)
    assigned_events_count = serializers.SerializerMethodField()
    assigned_event_ids = serializers.SerializerMethodField()

    class Meta:
        from accounts.models import User
        model = User
        fields = [
            'id', 'username', 'email', 'full_name', 'phone_number',
            'role', 'default_role', 'is_active', 'status', 'assigned_events_count',
            'assigned_event_ids', 'invited_at', 'last_login',
            'disabled_at', 'date_joined',
        ]

    def get_assigned_events_count(self, obj):
        return obj.assigned_events.count()

    def get_assigned_event_ids(self, obj):
        return list(obj.assigned_events.values_list('id', flat=True))


class SyncEventStaffSerializer(serializers.ModelSerializer):
    staff_name = serializers.SerializerMethodField()
    staff_phone = serializers.SerializerMethodField()

    class Meta:
        model = EventStaff
        fields = [
            'id', 'event', 'staff', 'staff_name', 'staff_phone', 'role', 'capabilities',
            'gate_name', 'shift_start', 'shift_end', 'instructions',
            'response_status', 'decline_reason_code', 'decline_note',
            'declined_at', 'responded_at', 'notified_at', 'seen_at', 'accepted_at',
            'replaced_by', 'version', 'updated_at',
        ]

    def get_staff_name(self, obj):
        if not obj.staff:
            return ''
        return getattr(obj.staff, 'full_name', '').strip() or obj.staff.username

    def get_staff_phone(self, obj):
        if not obj.staff:
            return ''
        return getattr(obj.staff, 'phone_number', '') or ''

    def to_representation(self, instance):
        data = super().to_representation(instance)
        user = self.context.get('user')
        if user and user.is_authenticated:
            is_privileged = (
                getattr(user, 'is_organizer_role', False) or
                getattr(user, 'is_owner_role', False) or
                getattr(user, 'is_admin_role', False) or
                (hasattr(instance, 'event') and instance.event.is_supervised_by(user)) or
                instance.staff_id == user.id
            )
            if not is_privileged:
                # Regular staff teammates: strip decline note, reason code, and phone
                data['decline_note'] = ''
                data['decline_reason_code'] = ''
                data['staff_phone'] = ''
        return data


class SyncEventHostSerializer(serializers.ModelSerializer):
    class Meta:
        model = EventHost
        fields = ['id', 'event', 'name', 'phone', 'notes', 'version', 'updated_at']


class SyncEventPassSerializer(serializers.ModelSerializer):
    qr_payload = serializers.CharField(read_only=True)

    class Meta:
        model = EventPass
        fields = [
            'id', 'event', 'host', 'token', 'previous_token', 'qr_payload',
            'label', 'quota', 'valid_from', 'valid_until', 'revoked_at',
            'entered_count', 'card_sent_at', 'version', 'updated_at',
        ]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        user = self.context.get('user')
        if user and user.is_authenticated and getattr(user, 'is_staff_role', False):
            data['host'] = None
            data['card_sent_at'] = None
        return data


class SyncCheckInLogSerializer(serializers.ModelSerializer):
    staff_name = serializers.SerializerMethodField()
    guest_name = serializers.SerializerMethodField()

    class Meta:
        model = CheckInLog
        fields = [
            'id', 'guest', 'guest_name', 'event_pass', 'staff', 'staff_name',
            'companions_count', 'party_size', 'source',
            'idempotency_key', 'scanned_at', 'gate_name', 'device_info', 'timestamp',
        ]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data['pass'] = data.pop('event_pass', None)
        return data

    def get_staff_name(self, obj):
        if not obj.staff:
            return 'Staff'
        return getattr(obj.staff, 'full_name', '').strip() or obj.staff.username

    def get_guest_name(self, obj):
        if not obj.guest:
            return ''
        return getattr(obj.guest, 'name', '') or getattr(obj.guest, 'snapshot_name', '')


class SyncRegistry:
    """Central registry mapping entity names to models and serializers."""
    ENTITIES = {
        'venues': {
            'model': Venue,
            'serializer': SyncVenueSerializer,
        },
        'events': {
            'model': Event,
            'serializer': SyncEventSerializer,
        },
        'staff': {
            'model': User,
            'serializer': SyncStaffSerializer,
        },
        'tables': {
            'model': Table,
            'serializer': SyncTableSerializer,
        },
        'guests': {
            'model': Guest,
            'serializer': SyncGuestSerializer,
        },
        'guest_groups': {
            'model': GuestGroup,
            'serializer': SyncGuestGroupSerializer,
        },
        'guest_group_memberships': {
            'model': GuestGroupMembership,
            'serializer': SyncGuestGroupMembershipSerializer,
        },
        'event_guests': {
            'model': EventGuest,
            'serializer': SyncEventGuestSerializer,
        },
        'tasks': {
            'model': Task,
            'serializer': SyncTaskSerializer,
        },
        'staff_shifts': {
            'model': StaffShift,
            'serializer': SyncStaffShiftSerializer,
        },
        'event_staff': {
            'model': EventStaff,
            'serializer': SyncEventStaffSerializer,
        },
        'event_hosts': {
            'model': EventHost,
            'serializer': SyncEventHostSerializer,
        },
        'event_passes': {
            'model': EventPass,
            'serializer': SyncEventPassSerializer,
        },
        'checkin_logs': {
            'model': CheckInLog,
            'serializer': SyncCheckInLogSerializer,
        },
        'notifications': {
            'model': Notification,
            'serializer': SyncNotificationSerializer,
        },
    }

    MODEL_TO_ENTITY = {
        User: 'staff',
        Venue: 'venues',
        Event: 'events',
        Table: 'tables',
        Guest: 'guests',
        GuestGroup: 'guest_groups',
        GuestGroupMembership: 'guest_group_memberships',
        EventGuest: 'event_guests',
        Task: 'tasks',
        StaffShift: 'staff_shifts',
        EventStaff: 'event_staff',
        EventHost: 'event_hosts',
        EventPass: 'event_passes',
        CheckInLog: 'checkin_logs',
        Notification: 'notifications',
    }

    @classmethod
    def get_entity_name(cls, model_or_instance):
        from accounts.models import User
        if isinstance(model_or_instance, User) and getattr(model_or_instance, 'role', None) == User.Role.STAFF:
            return 'staff'
        model_cls = model_or_instance if isinstance(model_or_instance, type) else type(model_or_instance)
        return cls.MODEL_TO_ENTITY.get(model_cls)

    @classmethod
    def get_serializer(cls, entity_name):
        entity_info = cls.ENTITIES.get(entity_name)
        return entity_info['serializer'] if entity_info else None

    @classmethod
    def serialize_instances(cls, entity_name, instances, user=None, context=None):
        serializer_cls = cls.get_serializer(entity_name)
        if not serializer_cls:
            return []
        if entity_name == 'events' and hasattr(instances, 'prefetch_related'):
            from django.db.models import Prefetch
            instances = instances.prefetch_related(
                Prefetch('passes', queryset=EventPass.objects.order_by('id'), to_attr='prefetched_passes')
            )
        ctx = dict(context or {})
        if user:
            ctx['user'] = user
        return serializer_cls(instances, many=True, context=ctx).data
