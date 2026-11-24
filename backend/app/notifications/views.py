from django.utils import timezone
from django.db import models, transaction
from rest_framework import status, permissions
from rest_framework.views import APIView
from rest_framework.response import Response

from sync.envelope import build_mutation_envelope, create_mutation_envelope_for_instances
from sync.idempotency import check_idempotency, record_idempotency
from sync.service import get_current_cursor, record_changes_bulk
from sync.bulk import validate_bulk_ids

from notifications.models import Device, Notification, NotificationPreference, NotificationWatermark
from notifications.types import NotificationCategory
from notifications.cursor import encode_cursor, decode_cursor
from notifications.serializers import (
    DeviceSerializer,
    DeviceUnregisterSerializer,
    NotificationPreferenceSerializer,
    SyncNotificationSerializer,
)


class NotificationListView(APIView):
    """
    GET /api/notifications/?limit=20&before=<cursor>
    Keyset pagination ordered by (created_at DESC, id DESC).
    Cursor is opaque URL-safe base64 string encoding (created_at|id).
    No OFFSET, no COUNT(*) query.
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        try:
            limit = int(request.query_params.get('limit', 20))
            limit = max(1, min(limit, 100))
        except (ValueError, TypeError):
            limit = 20

        before_cursor = request.query_params.get('before')
        qs = Notification.objects.filter(recipient=request.user)

        if before_cursor:
            cursor_data = decode_cursor(before_cursor)
            if cursor_data:
                c_at, c_id = cursor_data
                qs = qs.filter(
                    models.Q(created_at__lt=c_at) |
                    models.Q(created_at=c_at, id__lt=c_id)
                )

        # Keyset order using index (recipient, -created_at, -id)
        # Fetch limit + 1 to detect if has_more without COUNT(*)
        qs = qs.order_by('-created_at', '-id')[:limit + 1]
        items = list(qs)

        has_more = len(items) > limit
        if has_more:
            items = items[:limit]
            next_cursor = encode_cursor(items[-1].created_at, items[-1].id)
        else:
            next_cursor = None

        serialized = SyncNotificationSerializer(items, many=True).data
        return Response({
            'results': serialized,
            'next_cursor': next_cursor,
            'has_more': has_more,
        }, status=status.HTTP_200_OK)


class NotificationSummaryView(APIView):
    """
    GET /api/notifications/summary/
    Returns unseen_count and latest_id in a tiny payload.
    unseen_count = notifications with created_at > watermark.last_seen_at.
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        watermark = NotificationWatermark.objects.filter(user=request.user).first()
        if watermark and watermark.last_seen_at:
            unseen_count = Notification.objects.filter(
                recipient=request.user,
                created_at__gt=watermark.last_seen_at,
            ).count()
        else:
            unseen_count = Notification.objects.filter(recipient=request.user).count()

        latest_notif = Notification.objects.filter(recipient=request.user).order_by('-id').first()

        return Response({
            'unseen_count': unseen_count,
            'latest_id': latest_notif.id if latest_notif else None,
        }, status=status.HTTP_200_OK)


class MarkSeenView(APIView):
    """
    POST /api/notifications/mark-seen/
    Updates user's notification watermark to now (resets unseen badge in one cheap query).
    Returns single-trip mutation envelope.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        now = timezone.now()
        NotificationWatermark.objects.update_or_create(
            user=request.user,
            defaults={'last_seen_at': now},
        )

        envelope = build_mutation_envelope(
            data={'seen': True, 'last_seen_at': now.isoformat()},
            changes={},
            deleted={},
            cursor=get_current_cursor(),
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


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
    Body: { "ids": [1, 2, 3] } OR { "all": true }
    Strictly scoped to request.user.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        is_all = request.data.get('all') is True
        now = timezone.now()

        with transaction.atomic():
            if is_all:
                notifications = list(
                    Notification.objects.filter(
                        recipient=request.user,
                        is_read=False,
                    )
                )
            else:
                clean_ids, err_resp = validate_bulk_ids(request)
                if err_resp:
                    return err_resp
                notifications = list(
                    Notification.objects.filter(
                        id__in=clean_ids[:100],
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


class TestSendNotificationView(APIView):
    """
    POST /api/notifications/test-send/
    Testing endpoint for Postman. Sends a test FCM push notification immediately
    to an organizer or staff member within the active tenant schema.

    Payload options (all optional):
    {
        "recipient_id": 12,                  // Optional: defaults to request.user.id
        "type": "staff_assigned",             // Optional: staff_assigned | event_updated | event_cancelled | rsvp_digest
        "event_id": 1,                        // Optional: links to existing event
        "event_title": "My Gala Event",       // Optional
        "confirmed_count": 5,                 // Optional (for rsvp_digest)
        "declined_count": 1                   // Optional (for rsvp_digest)
    }
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        from django.contrib.auth import get_user_model
        from notifications.types import get_notification_spec
        from notifications.providers import get_notification_provider

        User = get_user_model()
        recipient_id = request.data.get('recipient_id')
        if recipient_id:
            try:
                target_user = User.objects.get(id=int(recipient_id))
            except (User.DoesNotExist, ValueError):
                return Response(
                    {"detail": f"User with id {recipient_id} not found in this workspace."},
                    status=status.HTTP_404_NOT_FOUND,
                )
        else:
            target_user = request.user

        notif_type = request.data.get('type', 'staff_assigned')
        spec = get_notification_spec(notif_type)
        if not spec:
            return Response(
                {"detail": f"Unknown notification type '{notif_type}'. Options: staff_assigned, event_updated, event_cancelled, rsvp_digest"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Collect params
        event_id = request.data.get('event_id')
        event_title = request.data.get('event_title', 'Test Event')
        params = {
            'event_id': event_id,
            'event_title': event_title,
            'confirmed_count': request.data.get('confirmed_count', 3),
            'declined_count': request.data.get('declined_count', 1),
            'reason': request.data.get('reason', 'Test cancellation reason'),
            'custom_title': request.data.get('title'),
            'custom_body': request.data.get('body'),
            'title': request.data.get('title'),
            'body': request.data.get('body'),
            'is_test': True,
        }

        # Check registered devices
        devices = list(Device.objects.filter(user=target_user))
        tokens = [d.token for d in devices]

        # 1. Write the Notification inbox record & sync ChangeLog
        from notifications.services import notify
        created_notifs = notify(
            notification_type=notif_type,
            recipients=target_user,
            params=params,
            skip_dedupe=True,
        )

        notif_id = created_notifs[0].id if created_notifs else None

        # 2. Invoke FCM provider directly to provide instant delivery feedback in Postman
        provider = get_notification_provider()
        locale = devices[0].locale if devices else (request.data.get('locale') or 'ar')
        if notif_id:
            params['notification_id'] = notif_id

        fcm_result = None
        if tokens:
            result = provider.send_multicast(
                tokens=tokens,
                spec=spec,
                params=params,
                locale=locale,
            )
            fcm_result = {
                'success_count': result.success_count,
                'failure_count': result.failure_count,
                'unregistered_tokens_pruned': len(result.unregistered_tokens),
                'transient_error_tokens': len(result.transient_error_tokens),
            }
            if result.unregistered_tokens:
                Device.objects.filter(token__in=result.unregistered_tokens).delete()

        return Response({
            'success': True,
            'message': 'Notification processed successfully.',
            'target_user': {
                'id': target_user.id,
                'username': target_user.username,
                'role': getattr(target_user, 'role', ''),
            },
            'registered_devices_count': len(tokens),
            'fcm_provider': provider.__class__.__name__,
            'fcm_delivery': fcm_result or {
                'notice': 'No registered devices found for this user. Register a device token first via POST /api/notifications/devices/'
            },
            'inbox_notification_id': notif_id,
            'type': notif_type,
            'params': params,
        }, status=status.HTTP_200_OK)
