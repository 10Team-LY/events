from django.contrib.auth.password_validation import validate_password
from django.db import connection, models as django_models
from rest_framework import serializers, exceptions
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer
from django.contrib.auth import authenticate
from django_tenants.utils import schema_context

from tenants.models import UserDirectory
from .models import User
from .permissions_service import RolePermissionsService


class UserDirectorySerializer(serializers.ModelSerializer):
    tenant_name = serializers.CharField(source='tenant.name', read_only=True, default='Platform')
    tenant_schema = serializers.CharField(source='tenant.schema_name', read_only=True, default='public')

    class Meta:
        model = UserDirectory
        fields = ['id', 'email', 'username', 'role', 'tenant_name', 'tenant_schema', 'created_at']


class UserSerializer(serializers.ModelSerializer):
    """Read-only representation used for list/retrieve."""
    role = serializers.SerializerMethodField()
    permissions = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'first_name', 'last_name',
            'phone_number', 'role', 'permissions', 'created_by', 'date_joined', 'is_active',
        ]
        read_only_fields = ['id', 'date_joined', 'created_by']

    def get_role(self, obj):
        return RolePermissionsService.normalize_role(obj.role)

    def get_permissions(self, obj):
        return RolePermissionsService.get_user_permissions(obj)

    def get_has_usable_password(self, obj):
        return obj.has_usable_password()

    def get_deletion_grace_days(self, obj):
        from django.conf import settings
        return max(0, int(getattr(settings, 'ACCOUNT_DELETION_GRACE_DAYS', 7)))


class CurrentUserProfileSerializer(serializers.ModelSerializer):
    """
    Dedicated serializer for current user profile & permissions endpoint.
    GET /api/accounts/me/ and GET /api/public/accounts/me/
    """
    role = serializers.SerializerMethodField()
    tenant_slug = serializers.SerializerMethodField()
    tenant_name = serializers.SerializerMethodField()
    permissions = serializers.SerializerMethodField()
    default_role = serializers.CharField(read_only=True)
    assignments = serializers.SerializerMethodField()
    has_usable_password = serializers.SerializerMethodField()
    deletion_grace_days = serializers.SerializerMethodField()

    full_name = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'role', 'default_role', 'tenant_slug', 'tenant_name', 'permissions',
            'first_name', 'last_name', 'full_name', 'phone_number', 'must_change_password', 'assignments',
            'has_usable_password', 'deletion_grace_days',
        ]
        read_only_fields = fields

    def get_full_name(self, obj):
        name = getattr(obj, 'full_name', '').strip() or f"{obj.first_name} {obj.last_name}".strip()
        import re
        if not name or re.match(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}', str(name)):
            role = RolePermissionsService.normalize_role(obj.role)
            if role == 'owner' or obj.role in ('owner', 'organizer'):
                return 'المنظم'
            elif role == 'staff' or obj.role == 'staff':
                if getattr(obj, 'default_role', '') == 'supervisor':
                    return 'مشرف عام'
                return 'موظف بوابة'
            return 'المستخدم'
        return name

    def get_assignments(self, obj):
        if not (getattr(obj, 'is_staff_role', False) or getattr(obj, 'role', '') == 'staff'):
            return []
        from events.models import EventStaff
        assignments = EventStaff.objects.filter(staff=obj).select_related('event')
        return [
            {
                'event_id': a.event_id,
                'event_title': a.event.title if a.event else '',
                'role': a.role,
                'capabilities': a.capabilities or [],
                'gate_name': a.gate_name or '',
                'shift_start': a.shift_start.isoformat() if a.shift_start else None,
                'shift_end': a.shift_end.isoformat() if a.shift_end else None,
                'instructions': a.instructions or '',
            }
            for a in assignments
        ]

    def get_role(self, obj):
        return RolePermissionsService.normalize_role(obj.role)

    def get_tenant_slug(self, obj):
        request = self.context.get('request')
        if request and hasattr(request, 'tenant') and request.tenant and request.tenant.schema_name != 'public':
            return str(request.tenant.slug)
        current_schema = getattr(connection, 'schema_name', None)
        if current_schema and current_schema != 'public':
            with schema_context('public'):
                from tenants.models import Client
                tenant = Client.objects.filter(schema_name=current_schema).first()
                if tenant:
                    return str(tenant.slug)
        with schema_context('public'):
            user_dir = UserDirectory.objects.filter(username=obj.username).first()
            if user_dir and user_dir.tenant:
                return str(user_dir.tenant.slug)
        return None

    def get_tenant_name(self, obj):
        name = ''
        request = self.context.get('request')
        if request and hasattr(request, 'tenant') and request.tenant and request.tenant.schema_name != 'public':
            name = getattr(request.tenant, 'name', '')
        if not name:
            current_schema = getattr(connection, 'schema_name', None)
            if current_schema and current_schema != 'public':
                with schema_context('public'):
                    from tenants.models import Client
                    tenant = Client.objects.filter(schema_name=current_schema).first()
                    if tenant:
                        name = tenant.name
        if not name:
            with schema_context('public'):
                user_dir = UserDirectory.objects.filter(username=obj.username).first()
                if user_dir and user_dir.tenant:
                    name = user_dir.tenant.name
        import re
        if not name or re.match(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}', str(name)):
            name = 'مساحة العمل'
        return name

    def get_permissions(self, obj):
        return RolePermissionsService.get_user_permissions(obj)

    def get_has_usable_password(self, obj):
        return obj.has_usable_password()

    def get_deletion_grace_days(self, obj):
        from django.conf import settings
        return max(0, int(getattr(settings, 'ACCOUNT_DELETION_GRACE_DAYS', 7)))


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
    Returns access, refresh, role, permissions, tenant_slug, user_id, and username.
    """

    @classmethod
    def get_token(cls, user):
        token = super().get_token(user)
        normalized_role = RolePermissionsService.normalize_role(user.role)
        token['role'] = normalized_role
        token['username'] = user.username
        token['full_name'] = f"{user.first_name} {user.last_name}".strip()
        token['schema_name'] = connection.schema_name
        token['token_version'] = getattr(user, 'token_version', 1)
        token['permissions'] = RolePermissionsService.get_user_permissions(user)
        return token

    def validate(self, attrs):
        username_or_email = (attrs.get(self.username_field) or '').strip()
        password = attrs.get('password')

        from events.text_utils import get_phone_lookup_variants
        phone_variants = get_phone_lookup_variants(username_or_email)
        lookup_terms = [username_or_email] + [v for v in phone_variants if v != username_or_email]

        request = self.context.get("request")
        tenant = getattr(request, 'tenant', None)
        with schema_context('public'):
            user_dir_qs = UserDirectory.objects.all()
            if tenant and getattr(tenant, 'schema_name', 'public') != 'public':
                user_dir_qs = user_dir_qs.filter(tenant=tenant)
            
            filter_q = django_models.Q(email__iexact=username_or_email)
            for term in lookup_terms:
                filter_q |= django_models.Q(username__iexact=term)
                filter_q |= django_models.Q(phone_number__iexact=term)

            candidates = list(user_dir_qs.filter(filter_q).distinct())

        if not candidates:
            raise exceptions.AuthenticationFailed("No active account found with the given credentials")

        authenticated_user = None
        matched_user_dir = None
        schema_name = None

        for cand in candidates:
            cand_schema = cand.tenant.schema_name if cand.tenant else 'public'
            with schema_context(cand_schema):
                user = None
                try_usernames = [cand.username, username_or_email] + [v for v in phone_variants if v != cand.username]
                if cand.phone_number:
                    try_usernames.append(cand.phone_number)
                if cand.email:
                    try_usernames.append(cand.email)

                seen = set()
                for uname in try_usernames:
                    if not uname or uname in seen:
                        continue
                    seen.add(uname)
                    user = authenticate(
                        request=self.context.get("request"),
                        username=uname,
                        password=password,
                    )
                    if user:
                        break

                if user and user.is_active:
                    authenticated_user = user
                    matched_user_dir = cand
                    schema_name = cand_schema
                    break

        if not authenticated_user:
            raise exceptions.AuthenticationFailed("No active account found with the given credentials")

        self.user = authenticated_user
        user_dir = matched_user_dir

        if user_dir and user_dir.tenant and user_dir.tenant.deletion_requested_at is not None:
            from .deletion_views import (
                AccountDeletionPendingError,
                WorkspaceUnavailableError,
                is_owner_or_organizer,
            )

            if is_owner_or_organizer(self.user):
                scheduled_for = (
                    user_dir.tenant.deletion_scheduled_for.isoformat()
                    if user_dir.tenant.deletion_scheduled_for
                    else None
                )
                raise AccountDeletionPendingError(
                    detail={
                        'code': 'account_deletion_pending',
                        'scheduled_for': scheduled_for,
                        'detail': 'Your account is scheduled for deletion.',
                    }
                )
            raise WorkspaceUnavailableError(
                detail={
                    'code': 'workspace_unavailable',
                    'detail': 'This workspace is currently unavailable.',
                }
            )

        with schema_context(schema_name):
            if getattr(self.user, 'must_change_password', False) and getattr(self.user, 'temp_password_expires_at', None):
                from django.utils import timezone
                if timezone.now() > self.user.temp_password_expires_at:
                    raise exceptions.AuthenticationFailed("Temporary password has expired. Please ask your organizer to reset your password.")

            # Enforce single active session per user:
            # Incrementing token_version revokes all prior JWT sessions on other devices.
            self.user.token_version = (getattr(self.user, 'token_version', 1) or 1) + 1
            self.user.save(update_fields=['token_version'])

            data = {}
            refresh = self.get_token(self.user)

            data["refresh"] = str(refresh)
            data["access"] = str(refresh.access_token)
            
            data['role'] = RolePermissionsService.normalize_role(self.user.role)
            data['permissions'] = RolePermissionsService.get_user_permissions(self.user)
            data['user_id'] = self.user.id
            data['username'] = self.user.username
            clean_full_name = getattr(self.user, 'full_name', '').strip() or f"{self.user.first_name} {self.user.last_name}".strip()
            if not clean_full_name and user_dir and user_dir.tenant and getattr(user_dir.tenant, 'name', ''):
                clean_full_name = user_dir.tenant.name.strip()

            import re
            is_uuid = bool(re.match(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}', clean_full_name)) if clean_full_name else False
            if not clean_full_name or is_uuid:
                norm_role = RolePermissionsService.normalize_role(self.user.role)
                if norm_role == 'owner' or self.user.role in ('owner', 'organizer'):
                    clean_full_name = 'المنظم'
                elif norm_role == 'staff' or self.user.role == 'staff':
                    clean_full_name = 'موظف بوابة'
                else:
                    clean_full_name = 'المستخدم'

            data['full_name'] = clean_full_name
            data['schema_name'] = connection.schema_name
            data['tenant_slug'] = str(user_dir.tenant.slug) if user_dir.tenant else None

            tenant_display_name = getattr(user_dir.tenant, 'name', '') if user_dir and user_dir.tenant else ''
            if not tenant_display_name or re.match(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}', str(tenant_display_name)):
                tenant_display_name = 'مساحة العمل'
            data['tenant_name'] = tenant_display_name
            data['organization_name'] = tenant_display_name
            data['must_change_password'] = getattr(self.user, 'must_change_password', False)
            data['has_usable_password'] = self.user.has_usable_password()
            from django.conf import settings
            data['deletion_grace_days'] = max(0, int(getattr(settings, 'ACCOUNT_DELETION_GRACE_DAYS', 7)))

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


class StaffAssignedEventSerializer(serializers.Serializer):
    id = serializers.IntegerField(read_only=True)
    title = serializers.CharField(read_only=True)
    date = serializers.DateTimeField(read_only=True)
    status = serializers.CharField(read_only=True)
    venue_name = serializers.CharField(read_only=True)


class StaffListSerializer(serializers.ModelSerializer):
    status = serializers.CharField(source='derived_status', read_only=True)
    assigned_events_count = serializers.IntegerField(read_only=True, default=0)

    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'full_name', 'phone_number',
            'role', 'default_role', 'is_active', 'status', 'assigned_events_count',
            'invited_at', 'last_login', 'disabled_at', 'date_joined',
        ]
        read_only_fields = fields


class StaffDetailSerializer(serializers.ModelSerializer):
    status = serializers.CharField(source='derived_status', read_only=True)
    assigned_events = StaffAssignedEventSerializer(many=True, read_only=True)
    assigned_events_count = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'full_name', 'phone_number',
            'role', 'default_role', 'is_active', 'status', 'assigned_events',
            'assigned_events_count', 'invited_at', 'last_login',
            'disabled_at', 'date_joined', 'must_change_password',
        ]
        read_only_fields = fields

    def get_assigned_events_count(self, obj):
        return len(obj.assigned_events.all())


class StaffCreateSerializer(serializers.Serializer):
    full_name = serializers.CharField(max_length=150, required=True)
    phone_number = serializers.CharField(max_length=30, required=True)
    email = serializers.EmailField(required=False, allow_blank=True, default='')
    default_role = serializers.ChoiceField(
        choices=User.StaffDefaultRole.choices,
        required=False,
        default=User.StaffDefaultRole.GATE_SCANNER,
    )
    event_ids = serializers.ListField(
        child=serializers.IntegerField(),
        required=False,
        default=list,
    )

    def validate_phone_number(self, value):
        from events.text_utils import normalize_phone_number
        normalized = normalize_phone_number(value)
        if not normalized:
            raise serializers.ValidationError("Valid phone number is required.")

        # Check tenant uniqueness for staff
        if User.objects.filter(role=User.Role.STAFF, phone_number=normalized).exists():
            raise serializers.ValidationError("A staff account with this phone number already exists in this workspace.")

        return normalized

    def validate_email(self, value):
        if value:
            clean_email = value.strip().lower()
            if User.objects.filter(role=User.Role.STAFF, email__iexact=clean_email).exists():
                raise serializers.ValidationError("A staff account with this email already exists in this workspace.")
            return clean_email
        return ''


class StaffUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['full_name', 'phone_number', 'email', 'default_role']

    def validate_phone_number(self, value):
        from events.text_utils import normalize_phone_number
        normalized = normalize_phone_number(value)
        if not normalized:
            raise serializers.ValidationError("Valid phone number is required.")

        user_id = self.instance.id if self.instance else None
        if User.objects.filter(role=User.Role.STAFF, phone_number=normalized).exclude(id=user_id).exists():
            raise serializers.ValidationError("A staff account with this phone number already exists in this workspace.")

        return normalized

    def validate_email(self, value):
        if value:
            clean_email = value.strip().lower()
            user_id = self.instance.id if self.instance else None
            if User.objects.filter(role=User.Role.STAFF, email__iexact=clean_email).exclude(id=user_id).exists():
                raise serializers.ValidationError("A staff account with this email already exists in this workspace.")
            return clean_email
        return ''


class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(required=True, write_only=True)
    new_password = serializers.CharField(
        required=True,
        write_only=True,
        validators=[validate_password],
    )
