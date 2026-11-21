from django.utils import timezone
from django.db import transaction
from rest_framework import status, permissions
from rest_framework.views import APIView
from rest_framework.response import Response

from sync.envelope import build_mutation_envelope, create_mutation_envelope_for_instances
from sync.idempotency import check_idempotency, record_idempotency
from sync.service import get_current_cursor, record_changes_bulk
from sync.bulk import validate_bulk_ids

from notifications.models import Device, Notification, NotificationPreference
from notifications.types import NotificationCategory
from notifications.serializers import (
    DeviceSerializer,
    DeviceUnregisterSerializer,
    NotificationPreferenceSerializer,
    SyncNotificationSerializer,
)


class DeviceRegistrationView(APIView):
    """
    POST /api/notifications/devices/
    Register or refresh device FCM token. Reassigns existing token to the current user
    if previously owned by another user (e.g. shared device or new login).
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        serializer = DeviceSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        device = Device.register_or_reassign(
            user=request.user,
            token=serializer.validated_data['token'],
            platform=serializer.validated_data.get('platform', 'android'),
            locale=serializer.validated_data.get('locale', 'ar'),
            app_version=serializer.validated_data.get('app_version', ''),
        )

        resp_data = DeviceSerializer(device).data
        envelope = build_mutation_envelope(
            data=resp_data,
            changes={},
            deleted={},
            cursor=get_current_cursor(),
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class DeviceUnregisterView(APIView):
    """
    POST /api/notifications/devices/unregister/
    Unregister device token upon user logout.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        serializer = DeviceUnregisterSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        token = serializer.validated_data['token']
        deleted_count, _ = Device.objects.filter(token=token, user=request.user).delete()

        envelope = build_mutation_envelope(
            data={'unregistered': True, 'deleted_count': deleted_count},
            changes={},
            deleted={},
            cursor=get_current_cursor(),
        )
        return Response(envelope, status=status.HTTP_200_OK)


class MarkReadView(APIView):
    """
    POST /api/notifications/mark-read/
    Bulk mark notifications as read in a single HTTP request.
    Body: { "ids": [1, 2, 3] }
    Strictly scoped to request.user.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        now = timezone.now()
        with transaction.atomic():
            notifications = list(
                Notification.objects.filter(
                    id__in=clean_ids,
                    recipient=request.user,
                )
            )

            updated_notifications = []
            for notif in notifications:
                if not notif.is_read:
                    notif.is_read = True
                    notif.read_at = now
                    notif.version = (notif.version or 1) + 1
                    notif.save(update_fields=['is_read', 'read_at', 'version', 'updated_at'])
                    updated_notifications.append(notif)

            if updated_notifications:
                try:
                    record_changes_bulk([
                        {
                            'entity': 'notifications',
                            'object_id': n.id,
                            'op': 'upsert',
                            'version': n.version,
                        }
                        for n in updated_notifications
                    ])
                except Exception:
                    pass

        serialized_changes = SyncNotificationSerializer(updated_notifications, many=True).data
        envelope = build_mutation_envelope(
            data={
                'updated_count': len(updated_notifications),
                'updated_ids': [n.id for n in updated_notifications],
            },
            changes={'notifications': serialized_changes} if serialized_changes else {},
            deleted={},
            cursor=get_current_cursor(),
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class MarkAllReadView(APIView):
    """
    POST /api/notifications/mark-all-read/
    Marks all unread notifications for request.user as read in one trip.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        now = timezone.now()
        with transaction.atomic():
            unread_notifications = list(
                Notification.objects.filter(
                    recipient=request.user,
                    is_read=False,
                )
            )

            for notif in unread_notifications:
                notif.is_read = True
                notif.read_at = now
                notif.version = (notif.version or 1) + 1
                notif.save(update_fields=['is_read', 'read_at', 'version', 'updated_at'])

            if unread_notifications:
                try:
                    record_changes_bulk([
                        {
                            'entity': 'notifications',
                            'object_id': n.id,
                            'op': 'upsert',
                            'version': n.version,
                        }
                        for n in unread_notifications
                    ])
                except Exception:
                    pass

        serialized_changes = SyncNotificationSerializer(unread_notifications, many=True).data
        envelope = build_mutation_envelope(
            data={
                'updated_count': len(unread_notifications),
                'updated_ids': [n.id for n in unread_notifications],
            },
            changes={'notifications': serialized_changes} if serialized_changes else {},
            deleted={},
            cursor=get_current_cursor(),
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class NotificationPreferenceView(APIView):
    """
    GET/PATCH /api/notifications/preferences/
    Manage category-based notification preferences for the authenticated user.
    Critical categories cannot be disabled.
    """
    permission_classes = [permissions.IsAuthenticated]

    # Non-mutable categories (critical system invariants)
    CRITICAL_CATEGORIES = {NotificationCategory.EVENTS, NotificationCategory.GATE}

    def get(self, request):
        existing_prefs = {
            p.category: p
            for p in NotificationPreference.objects.filter(user=request.user)
        }

        results = []
        for cat in NotificationCategory.values:
            pref = existing_prefs.get(cat)
            is_critical = cat in self.CRITICAL_CATEGORIES
            results.append({
                'category': cat,
                'enabled': True if is_critical else (pref.enabled if pref else True),
                'is_mutable': not is_critical,
                'quiet_hours_enabled': pref.quiet_hours_enabled if pref else False,
                'quiet_hours_start': pref.quiet_hours_start.isoformat() if pref and pref.quiet_hours_start else None,
                'quiet_hours_end': pref.quiet_hours_end.isoformat() if pref and pref.quiet_hours_end else None,
            })

        envelope = build_mutation_envelope(
            data=results,
            changes={},
            deleted={},
            cursor=get_current_cursor(),
        )
        return Response(envelope, status=status.HTTP_200_OK)

    def patch(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        items = request.data if isinstance(request.data, list) else [request.data]
        updated_prefs = []

        with transaction.atomic():
            for item in items:
                category = item.get('category')
                if not category or category not in NotificationCategory.values:
                    return Response(
                        {"category": [f"Invalid category '{category}'."]},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                # Critical categories cannot be disabled
                if category in self.CRITICAL_CATEGORIES and item.get('enabled') is False:
                    return Response(
                        {
                            "code": "category_immutable",
                            "detail": f"Category '{category}' is critical and cannot be disabled.",
                        },
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                pref, _ = NotificationPreference.objects.get_or_create(
                    user=request.user,
                    category=category,
                )

                if 'enabled' in item:
                    pref.enabled = bool(item['enabled'])
                if 'quiet_hours_enabled' in item:
                    pref.quiet_hours_enabled = bool(item['quiet_hours_enabled'])
                if 'quiet_hours_start' in item:
                    pref.quiet_hours_start = item['quiet_hours_start']
                if 'quiet_hours_end' in item:
                    pref.quiet_hours_end = item['quiet_hours_end']

                pref.save()
                updated_prefs.append(pref)

        envelope = build_mutation_envelope(
            data=NotificationPreferenceSerializer(updated_prefs, many=True).data,
            changes={},
            deleted={},
            cursor=get_current_cursor(),
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)
