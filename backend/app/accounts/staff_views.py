import os
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta
from django.conf import settings
from django.contrib.auth.hashers import make_password
from django.db import transaction
from django.db.models import Count, Q
from django.utils import timezone
from django_tenants.utils import schema_context
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import PermissionDenied, ValidationError
from rest_framework.permissions import IsAuthenticated, BasePermission
from rest_framework.response import Response
from rest_framework.views import APIView

from events.text_utils import normalize_arabic_text
from tenants.models import UserDirectory
from .models import User
from .permissions_service import RolePermissionsService, PermissionCode
from .serializers import (
    StaffListSerializer,
    StaffDetailSerializer,
    StaffCreateSerializer,
    StaffUpdateSerializer,
    ChangePasswordSerializer,
    UnifiedLoginSerializer,
)
from .staff_service import (
    generate_temporary_password,
    assign_staff_to_events,
    bulk_assign_staff_to_events,
)
from sync.bulk import validate_bulk_ids
from sync.idempotency import check_idempotency, record_idempotency


MAX_STAFF_PER_TENANT = getattr(settings, 'MAX_STAFF_PER_TENANT', 50)


class IsOrganizerOrOwnerPermission(BasePermission):
    """Enforces that only Organizer, Owner, or Admin can manage staff."""
    def has_permission(self, request, view):
        if not (request.user and request.user.is_authenticated):
            return False
        return (
            request.user.is_organizer_role or
            request.user.is_owner_role or
            request.user.is_admin_role or
            RolePermissionsService.has_permission(request.user, PermissionCode.STAFF_MANAGE)
        )

    def has_object_permission(self, request, view, obj):
        return self.has_permission(request, view)


class StaffViewSet(viewsets.ModelViewSet):
    """
    Staff management viewset for Organizers and Owners.
    Tenant-scoped. Gate staff cannot view or call these endpoints.
    """
    permission_classes = [IsAuthenticated, IsOrganizerOrOwnerPermission]

    def get_queryset(self):
        user = self.request.user
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return User.objects.none()

        qs = User.objects.filter(role=User.Role.STAFF).annotate(
            assigned_events_count=Count('assigned_events', distinct=True)
        ).prefetch_related('assigned_events').order_by('-date_joined')

        # Filters
        is_active = self.request.query_params.get('is_active')
        if is_active is not None:
            qs = qs.filter(is_active=is_active.lower() in ('true', '1'))

        staff_status = self.request.query_params.get('status')
        if staff_status == 'active':
            qs = qs.filter(is_active=True, last_login__isnull=False)
        elif staff_status == 'invited':
            qs = qs.filter(is_active=True, last_login__isnull=True)
        elif staff_status == 'disabled':
            qs = qs.filter(is_active=False)

        assigned_event_id = self.request.query_params.get('assigned_event')
        if assigned_event_id:
            qs = qs.filter(assigned_events__id=assigned_event_id)

        search = self.request.query_params.get('search', '').strip()
        if search:
            norm_search = normalize_arabic_text(search)
            qs = qs.filter(
                Q(full_name__icontains=norm_search) |
                Q(first_name__icontains=norm_search) |
                Q(last_name__icontains=norm_search) |
                Q(phone_number__icontains=search) |
                Q(email__icontains=search) |
                Q(username__icontains=search)
            )

        return qs

    def get_serializer_class(self):
        if self.action == 'create':
            return StaffCreateSerializer
        if self.action in ('update', 'partial_update'):
            return StaffUpdateSerializer
        if self.action == 'retrieve':
            return StaffDetailSerializer
        return StaffListSerializer

    def create(self, request, *args, **kwargs):
        # 1. Check max staff limit per tenant
        current_staff_count = User.objects.filter(role=User.Role.STAFF).count()
        if current_staff_count >= MAX_STAFF_PER_TENANT:
            return Response(
                {
                    "code": "staff_limit_reached",
                    "detail": f"Tenant has reached the maximum allowed staff accounts ({MAX_STAFF_PER_TENANT}).",
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        serializer = StaffCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        validated_data = serializer.validated_data

        full_name = validated_data['full_name'].strip()
        phone_number = validated_data['phone_number']
        email = validated_data.get('email', '').strip().lower()
        default_role = validated_data.get('default_role', User.StaffDefaultRole.GATE_SCANNER)
        event_ids = validated_data.get('event_ids', [])

        # Generate readable 10-char temporary password
        temp_password = generate_temporary_password(10)
        now = timezone.now()
        temp_expiry = now + timedelta(days=7)

        # Unique username (phone or email)
        username = phone_number
        if User.objects.filter(username=username).exists():
            username = f"staff_{phone_number}"
            if User.objects.filter(username=username).exists():
                import uuid
                username = f"staff_{phone_number}_{uuid.uuid4().hex[:6]}"

        with transaction.atomic():
            staff_user = User(
                username=username,
                phone_number=phone_number,
                email=email,
                full_name=full_name,
                role=User.Role.STAFF,
                default_role=default_role,
                is_active=True,
                must_change_password=True,
                temp_password_expires_at=temp_expiry,
                invited_at=now,
                created_by=request.user,
                token_version=1,
            )
            staff_user.set_password(temp_password)
            staff_user.save()

            # Create UserDirectory entry in public schema for login routing
            tenant = getattr(request, 'tenant', None)
            with schema_context('public'):
                UserDirectory.objects.create(
                    username=staff_user.username,
                    email=staff_user.email or None,
                    phone_number=staff_user.phone_number or None,
                    role=staff_user.role,
                    tenant=tenant,
                )

            # Assign to events if requested
            affected_events = []
            if event_ids:
                affected_events = assign_staff_to_events(staff_user, event_ids)

        # Build response with temporary_password (SHOWN ONCE)
        staff_data = StaffDetailSerializer(staff_user).data
        response_payload = {
            **staff_data,
            "temporary_password": temp_password,
            "must_change_password": True,
            "temp_password_expires_at": temp_expiry.isoformat(),
        }

        # Build mutation envelope if sync app available
        try:
            from sync.service import record_change
            from sync.envelope import build_mutation_envelope
            from sync.serializers import SyncRegistry

            record_change(
                entity='staff',
                object_id=staff_user.id,
                op='upsert',
                version=getattr(staff_user, 'version', 1),
            )

            serialized_staff = SyncRegistry.serialize_instances('staff', [staff_user], user=request.user)
            changes = {
                'staff': serialized_staff or [staff_data],
            }
            if affected_events:
                changes['events'] = SyncRegistry.serialize_instances('events', affected_events, user=request.user)
            envelope = build_mutation_envelope(response_payload, changes=changes)
            return Response(envelope, status=status.HTTP_201_CREATED)
        except Exception:
            return Response(response_payload, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=['post'], url_path='bulk-create')
    def bulk_create(self, request):
        """
        Bulk creates staff members atomically within the active tenant schema.
        Enforces batch limits, deduplicates before hashing, hashes passwords in
        parallel outside transaction locks, and uses bulk ORM writes.
        """
        staff_data_list = request.data.get('staff', [])
        raw_event_ids = request.data.get('event_ids', [])
        if not isinstance(staff_data_list, list) or not staff_data_list:
            return Response(
                {"detail": "staff list is required and cannot be empty."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if len(staff_data_list) > MAX_STAFF_PER_TENANT:
            return Response(
                {
                    "code": "batch_limit_exceeded",
                    "detail": (
                        f"Cannot create more than {MAX_STAFF_PER_TENANT} staff accounts "
                        "in a single request."
                    ),
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if raw_event_ids is None:
            raw_event_ids = []
        if not isinstance(raw_event_ids, list):
            return Response(
                {"event_ids": "event_ids must be a list of integers."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            event_ids = list(dict.fromkeys(int(eid) for eid in raw_event_ids))
        except (TypeError, ValueError):
            return Response(
                {"event_ids": "All event_ids must be integers."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if event_ids:
            from events.models import Event
            found_event_ids = set(
                Event.objects.filter(id__in=event_ids).values_list('id', flat=True)
            )
            missing_ids = set(event_ids) - found_event_ids
            if missing_ids:
                raise ValidationError({
                    "event_ids": f"Events not found or not in this workspace: {list(missing_ids)}"
                })

        existing_rows = list(
            User.objects.values_list('username', 'phone_number', 'email', 'role')
        )
        existing_usernames = {uname for uname, _, _, _ in existing_rows}
        current_staff_count = sum(
            1 for _, _, _, r in existing_rows if r == User.Role.STAFF
        )
        remaining_quota = MAX_STAFF_PER_TENANT - current_staff_count
        if remaining_quota <= 0:
            return Response(
                {
                    "code": "staff_limit_reached",
                    "detail": f"Tenant has reached the maximum allowed staff accounts ({MAX_STAFF_PER_TENANT}).",
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        existing_phones = {
            phone for _, phone, _, r in existing_rows
            if r == User.Role.STAFF and phone
        }
        existing_emails = {
            email.lower() for _, _, email, r in existing_rows
            if r == User.Role.STAFF and email
        }

        from events.text_utils import normalize_phone_number
        accepted_entries = []
        duplicates = []
        seen_batch_phones = set()
        seen_batch_emails = set()

        for item in staff_data_list:
            if len(accepted_entries) >= remaining_quota:
                break
            if not isinstance(item, dict):
                continue

            full_name = str(item.get('full_name', '')).strip()[:150]
            raw_phone = str(item.get('phone_number', '')).strip()
            phone_number = normalize_phone_number(raw_phone) if raw_phone else ''
            email = str(item.get('email', '')).strip().lower()

            if not full_name:
                continue
            if not phone_number and not email:
                continue

            is_duplicate = False
            if phone_number and (
                phone_number in existing_phones or phone_number in seen_batch_phones
            ):
                is_duplicate = True
            if email and (
                email in existing_emails or email in seen_batch_emails
            ):
                is_duplicate = True

            if is_duplicate:
                duplicates.append({
                    "full_name": full_name,
                    "phone_number": phone_number,
                    "email": email,
                    "reason": "Duplicate phone or email",
                })
                continue

            if phone_number:
                seen_batch_phones.add(phone_number)
            if email:
                seen_batch_emails.add(email)

            username = phone_number or (email.split('@')[0] if email else 'staff')
            if username in existing_usernames:
                username = f"staff_{username}"
                while username in existing_usernames:
                    username = f"staff_{uuid.uuid4().hex[:8]}"
            existing_usernames.add(username)

            name_parts = full_name.split(maxsplit=1)
            first_name = name_parts[0][:150]
            last_name = (name_parts[1] if len(name_parts) > 1 else '')[:150]

            accepted_entries.append({
                "username": username,
                "phone_number": phone_number,
                "email": email,
                "full_name": full_name,
                "first_name": first_name,
                "last_name": last_name,
                "temp_password": generate_temporary_password(10),
            })

        # Hash temporary passwords outside transaction.atomic(); OpenSSL PBKDF2
        # releases the Python GIL so a bounded pool cuts wall time safely.
        hashed_passwords = []
        if accepted_entries:
            raw_passwords = [e["temp_password"] for e in accepted_entries]
            worker_count = min(8, len(raw_passwords), os.cpu_count() or 4)
            if worker_count > 1:
                with ThreadPoolExecutor(max_workers=worker_count) as pool:
                    hashed_passwords = list(pool.map(make_password, raw_passwords))
            else:
                hashed_passwords = [make_password(pw) for pw in raw_passwords]

        tenant = getattr(request, 'tenant', None)
        now = timezone.now()
        temp_expiry = now + timedelta(days=7)

        users_to_create = [
            User(
                username=entry["username"],
                phone_number=entry["phone_number"],
                email=entry["email"],
                full_name=entry["full_name"],
                first_name=entry["first_name"],
                last_name=entry["last_name"],
                password=hashed_pw,
                role=User.Role.STAFF,
                is_active=True,
                must_change_password=True,
                temp_password_expires_at=temp_expiry,
                invited_at=now,
                created_by=request.user,
                token_version=1,
            )
            for entry, hashed_pw in zip(accepted_entries, hashed_passwords)
        ]

        created_users = []
        affected_events = []
        created_event_staff = []
        if users_to_create:
            with transaction.atomic():
                created_users = User.objects.bulk_create(users_to_create)

                directory_entries = [
                    UserDirectory(
                        username=u.username,
                        email=u.email or None,
                        phone_number=u.phone_number or None,
                        role=u.role,
                        tenant=tenant,
                    )
                    for u in created_users
                ]
                with schema_context('public'):
                    UserDirectory.objects.bulk_create(directory_entries)

                if event_ids:
                    affected_events, created_event_staff = bulk_assign_staff_to_events(
                        created_users,
                        event_ids,
                        now=now,
                    )

        if created_users:
            try:
                from sync.service import record_changes_bulk
                changelog_entries = [
                    {
                        'entity': 'staff',
                        'object_id': u.id,
                        'op': 'upsert',
                        'version': getattr(u, 'version', 1),
                    }
                    for u in created_users
                ]
                changelog_entries.extend([
                    {
                        'entity': 'events',
                        'object_id': ev.id,
                        'op': 'upsert',
                        'version': getattr(ev, 'version', 1),
                    }
                    for ev in affected_events
                ])
                changelog_entries.extend([
                    {
                        'entity': 'event_staff',
                        'object_id': es.id,
                        'op': 'upsert',
                        'version': getattr(es, 'version', 1),
                    }
                    for es in created_event_staff
                ])
                record_changes_bulk(changelog_entries)
            except Exception:
                pass

        # Prefetch assigned_events once so StaffDetailSerializer avoids N+1 queries.
        if created_users:
            created_ids = [u.id for u in created_users]
            prefetched_map = {
                u.id: u
                for u in User.objects.filter(id__in=created_ids).prefetch_related('assigned_events')
            }
            ordered_created = [prefetched_map.get(u.id, u) for u in created_users]
        else:
            ordered_created = []

        serialized_details = StaffDetailSerializer(ordered_created, many=True).data
        created_payloads = [
            {
                **detail,
                "temporary_password": entry["temp_password"],
                "must_change_password": True,
                "temp_password_expires_at": temp_expiry.isoformat(),
            }
            for detail, entry in zip(serialized_details, accepted_entries)
        ]

        response_body = {
            "created_count": len(ordered_created),
            "duplicates_count": len(duplicates),
            "duplicates": duplicates,
            "staff": created_payloads,
        }

        try:
            from sync.envelope import build_mutation_envelope
            from sync.serializers import SyncRegistry
            serialized_staff = SyncRegistry.serialize_instances(
                'staff', ordered_created, user=request.user
            )
            changes = {
                'staff': serialized_staff or serialized_details,
            }
            if affected_events:
                changes['events'] = SyncRegistry.serialize_instances(
                    'events', affected_events, user=request.user
                )
            envelope = build_mutation_envelope(response_body, changes=changes)
            return Response(envelope, status=status.HTTP_201_CREATED)
        except Exception:
            return Response(response_body, status=status.HTTP_201_CREATED)

    def partial_update(self, request, *args, **kwargs):
        staff = self.get_object()
        serializer = StaffUpdateSerializer(staff, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)

        old_phone = staff.phone_number
        old_email = staff.email
        with transaction.atomic():
            serializer.save()

            # Keep UserDirectory in sync if phone/email changed
            if staff.phone_number != old_phone or staff.email != old_email:
                tenant = getattr(request, 'tenant', None)
                with schema_context('public'):
                    ud_qs = UserDirectory.objects.filter(username=staff.username)
                    if tenant and getattr(tenant, 'schema_name', 'public') != 'public':
                        ud_qs = ud_qs.filter(tenant=tenant)
                    ud_qs.update(
                        phone_number=staff.phone_number or None,
                        email=staff.email or None,
                    )

            try:
                from sync.service import record_change
                record_change(
                    entity='staff',
                    object_id=staff.id,
                    op='upsert',
                    version=getattr(staff, 'version', 1),
                )
            except Exception:
                pass

        data = StaffDetailSerializer(staff).data
        try:
            from sync.envelope import build_mutation_envelope
            from sync.serializers import SyncRegistry
            serialized_staff = SyncRegistry.serialize_instances('staff', [staff], user=request.user)
            envelope = build_mutation_envelope(data, changes={'staff': serialized_staff or [data]})
            return Response(envelope)
        except Exception:
            return Response(data)

    @action(detail=True, methods=['post'])
    def deactivate(self, request, pk=None):
        """Deactivates staff account and revokes active JWT sessions."""
        staff = self.get_object()
        staff.is_active = False
        staff.disabled_at = timezone.now()
        staff.token_version = (staff.token_version or 1) + 1
        staff.save(update_fields=['is_active', 'disabled_at', 'token_version'])

        try:
            from sync.service import record_change
            record_change(
                entity='staff',
                object_id=staff.id,
                op='upsert',
                version=getattr(staff, 'version', 1),
            )
        except Exception:
            pass

        data = StaffDetailSerializer(staff).data
        try:
            from sync.envelope import build_mutation_envelope
            from sync.serializers import SyncRegistry
            serialized_staff = SyncRegistry.serialize_instances('staff', [staff], user=request.user)
            envelope = build_mutation_envelope(data, changes={'staff': serialized_staff or [data]})
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(data, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'])
    def activate(self, request, pk=None):
        """Reactivates staff account."""
        staff = self.get_object()
        staff.is_active = True
        staff.disabled_at = None
        staff.token_version = (staff.token_version or 1) + 1
        staff.save(update_fields=['is_active', 'disabled_at', 'token_version'])

        try:
            from sync.service import record_change
            record_change(
                entity='staff',
                object_id=staff.id,
                op='upsert',
                version=getattr(staff, 'version', 1),
            )
        except Exception:
            pass

        data = StaffDetailSerializer(staff).data
        try:
            from sync.envelope import build_mutation_envelope
            from sync.serializers import SyncRegistry
            serialized_staff = SyncRegistry.serialize_instances('staff', [staff], user=request.user)
            envelope = build_mutation_envelope(data, changes={'staff': serialized_staff or [data]})
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(data, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='reset-password')
    def reset_password(self, request, pk=None):
        """Generates new temporary password, invalidates previous sessions."""
        staff = self.get_object()
        new_password = generate_temporary_password(10)
        now = timezone.now()
        temp_expiry = now + timedelta(days=7)

        staff.set_password(new_password)
        staff.must_change_password = True
        staff.temp_password_expires_at = temp_expiry
        staff.token_version = (staff.token_version or 1) + 1
        staff.save(update_fields=[
            'password', 'must_change_password',
            'temp_password_expires_at', 'token_version'
        ])

        return Response({
            "id": staff.id,
            "temporary_password": new_password,
            "must_change_password": True,
            "temp_password_expires_at": temp_expiry.isoformat(),
            "message": "Temporary password reset successfully.",
        }, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='assign-events')
    def assign_events(self, request, pk=None):
        """Assigns staff member to a set of event IDs atomically."""
        staff = self.get_object()
        event_ids = request.data.get('event_ids')
        if event_ids is None:
            return Response({"detail": "event_ids list is required."}, status=status.HTTP_400_BAD_REQUEST)

        affected_events = assign_staff_to_events(staff, event_ids)
        data = StaffDetailSerializer(staff).data

        try:
            from sync.envelope import build_mutation_envelope
            from sync.serializers import SyncRegistry
            from events.models import EventStaff
            es_instances = list(EventStaff.objects.filter(staff=staff).select_related('staff'))
            changes = {
                'staff': SyncRegistry.serialize_instances('staff', [staff], user=request.user),
                'events': SyncRegistry.serialize_instances('events', affected_events, user=request.user),
                'event_staff': SyncRegistry.serialize_instances('event_staff', es_instances, user=request.user),
            }
            envelope = build_mutation_envelope(data, changes=changes)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(data, status=status.HTTP_200_OK)

    def destroy(self, request, *args, **kwargs):
        """
        Delete is allowed ONLY if the staff member has never logged in
        and has no event assignments or historical records.
        Otherwise returns 409 Conflict recommending deactivation.
        """
        staff = self.get_object()

        # Check activity: last_login
        if staff.last_login is not None:
            return Response(
                {
                    "code": "staff_has_history",
                    "detail": "Cannot delete staff who has previously logged in. Please deactivate the account instead.",
                },
                status=status.HTTP_409_CONFLICT,
            )

        # Check event assignments
        if staff.assigned_events.exists():
            return Response(
                {
                    "code": "staff_has_history",
                    "detail": "Cannot delete staff who is assigned to events. Remove event assignments or deactivate instead.",
                },
                status=status.HTTP_409_CONFLICT,
            )

        # Check check-in logs if present
        try:
            from events.models import CheckInLog
            if CheckInLog.objects.filter(scanned_by=staff).exists():
                return Response(
                    {
                        "code": "staff_has_history",
                        "detail": "Cannot delete staff with recorded check-in scans. Please deactivate instead.",
                    },
                    status=status.HTTP_409_CONFLICT,
                )
        except Exception:
            pass

        # Perform deletion
        username = staff.username
        staff_id = staff.id
        tenant = getattr(request, 'tenant', None)
        with transaction.atomic():
            with schema_context('public'):
                ud_qs = UserDirectory.objects.filter(username=username)
                if tenant and getattr(tenant, 'schema_name', 'public') != 'public':
                    ud_qs = ud_qs.filter(tenant=tenant)
                ud_qs.delete()
            staff.delete()
            try:
                from sync.service import record_change
                record_change(
                    entity='staff',
                    object_id=staff_id,
                    op='delete',
                    version=1,
                )
            except Exception:
                pass

        return Response(status=status.HTTP_204_NO_CONTENT)

    @action(detail=False, methods=['post'], url_path='bulk-delete')
    def bulk_delete(self, request):
        """
        Bulk deletes multiple staff members atomically within the active tenant schema.
        Preserves deletion protections: staff with last_login, event assignments,
        or check-in history cannot be deleted and are reported in 'failed'.
        Unconstrained staff are deleted in a single transaction.
        Returns a single-trip mutation envelope with deleted staff IDs and cursor.
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        staff_members = list(User.objects.filter(role=User.Role.STAFF, id__in=clean_ids))
        if not staff_members:
            return Response({
                "deleted_count": 0,
                "deleted_ids": [],
                "failed": [],
            }, status=status.HTTP_200_OK)

        # Check existing check-in logs
        staff_ids_with_scans = set()
        try:
            from events.models import CheckInLog
            staff_ids_with_scans = set(
                CheckInLog.objects.filter(
                    scanned_by_id__in=[s.id for s in staff_members]
                ).values_list('scanned_by_id', flat=True)
            )
        except Exception:
            pass

        # Check assigned events
        staff_ids_with_events = set(
            User.objects.filter(
                id__in=[s.id for s in staff_members],
                assigned_events__isnull=False,
            ).values_list('id', flat=True)
        )

        deletable_staff = []
        failed = []

        for staff in staff_members:
            if staff.last_login is not None:
                failed.append({
                    "id": staff.id,
                    "name": staff.full_name or staff.username,
                    "code": "staff_has_history",
                    "reason": "Staff member has previously logged in.",
                })
            elif staff.id in staff_ids_with_events:
                failed.append({
                    "id": staff.id,
                    "name": staff.full_name or staff.username,
                    "code": "staff_has_history",
                    "reason": "Staff member is assigned to events.",
                })
            elif staff.id in staff_ids_with_scans:
                failed.append({
                    "id": staff.id,
                    "name": staff.full_name or staff.username,
                    "code": "staff_has_history",
                    "reason": "Staff member has recorded check-in scans.",
                })
            else:
                deletable_staff.append(staff)

        deleted_ids = []
        tenant = getattr(request, 'tenant', None)
        if deletable_staff:
            deletable_ids = [s.id for s in deletable_staff]
            deletable_usernames = [s.username for s in deletable_staff]

            with transaction.atomic():
                with schema_context('public'):
                    ud_qs = UserDirectory.objects.filter(username__in=deletable_usernames)
                    if tenant and getattr(tenant, 'schema_name', 'public') != 'public':
                        ud_qs = ud_qs.filter(tenant=tenant)
                    ud_qs.delete()

                User.objects.filter(id__in=deletable_ids).delete()

                try:
                    from sync.service import record_changes_bulk
                    record_changes_bulk([
                        {
                            'entity': 'staff',
                            'object_id': sid,
                            'op': 'delete',
                            'version': 1,
                        }
                        for sid in deletable_ids
                    ])
                except Exception:
                    pass

            deleted_ids = deletable_ids

        resp_data = {
            "deleted_count": len(deleted_ids),
            "deleted_ids": deleted_ids,
            "failed_count": len(failed),
            "failed": failed,
        }

        try:
            from sync.envelope import build_mutation_envelope
            from sync.service import get_current_cursor
            envelope = build_mutation_envelope(
                data=resp_data,
                changes={},
                deleted={'staff': deleted_ids},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
        except Exception:
            return Response(resp_data, status=status.HTTP_200_OK)


class ChangePasswordView(APIView):
    """
    Allows authenticated users (especially gate staff on first login)
    to change their password, clearing must_change_password and bumping token_version.
    """
    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = ChangePasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        user = request.user
        old_password = serializer.validated_data['old_password']
        new_password = serializer.validated_data['new_password']

        if not user.check_password(old_password):
            return Response(
                {"old_password": ["Current password is incorrect."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        user.set_password(new_password)
        user.must_change_password = False
        user.temp_password_expires_at = None
        user.token_version = (user.token_version or 1) + 1
        user.save(update_fields=[
            'password', 'must_change_password',
            'temp_password_expires_at', 'token_version',
        ])

        # Mint fresh tokens with new token_version
        refresh = UnifiedLoginSerializer.get_token(user)
        return Response({
            "message": "Password changed successfully.",
            "access": str(refresh.access_token),
            "refresh": str(refresh),
            "must_change_password": False,
        }, status=status.HTTP_200_OK)

