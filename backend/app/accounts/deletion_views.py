import logging
from datetime import timedelta

from django.conf import settings
from django.db import connection, models as django_models, transaction
from django.db.models import F, Q
from django.utils import timezone
from django_tenants.utils import schema_context
from rest_framework import exceptions, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import UserRateThrottle
from rest_framework.views import APIView

from tenants.deletion_service import hash_tenant_identifier
from tenants.models import (
    AccountDeletionRequest,
    Client,
    PlatformAuditLog,
    UserDirectory,
)
from tenants.tasks import finalize_account_deletion_request
from .google_auth_service import GoogleAuthService
from .models import User
from .permissions_service import RolePermissionsService

logger = logging.getLogger('accounts')


class DeleteAccountThrottle(UserRateThrottle):
    scope = 'account_deletion'


class AccountDeletionPendingError(exceptions.APIException):
    status_code = status.HTTP_403_FORBIDDEN
    default_code = 'account_deletion_pending'
    default_detail = 'Account deletion is pending.'


class WorkspaceUnavailableError(exceptions.APIException):
    status_code = status.HTTP_403_FORBIDDEN
    default_code = 'workspace_unavailable'
    default_detail = 'This workspace is currently unavailable.'


def is_owner_or_organizer(user) -> bool:
    if user is None or getattr(user, 'is_staff_role', False):
        return False
    raw_role = getattr(user, 'role', '')
    normalized = RolePermissionsService.normalize_role(raw_role)
    return normalized == 'owner' or raw_role in ('owner', 'organizer')


def _is_valid_confirm_text(value: str) -> bool:
    normalized = (value or '').strip()
    return normalized.upper() == 'DELETE' or normalized == 'حذف'


def _cancel_tenant_campaigns_and_outbox():
    try:
        from invitations.models import (
            CampaignStatus,
            InvitationCampaign,
            InvitationDeliveryStatus,
            InvitationOutbox,
        )
        now = timezone.now()
        InvitationCampaign.objects.filter(
            status__in=[
                CampaignStatus.DRAFT,
                CampaignStatus.SCHEDULED,
                CampaignStatus.SENDING,
                CampaignStatus.PAUSED,
            ]
        ).update(status=CampaignStatus.CANCELLED, completed_at=now)
        InvitationOutbox.objects.filter(
            status__in=[
                InvitationDeliveryStatus.QUEUED,
                InvitationDeliveryStatus.RETRYING,
                InvitationDeliveryStatus.SENDING,
            ]
        ).update(
            status=InvitationDeliveryStatus.CANCELLED,
            error_code='account_deletion_requested',
        )
    except ImportError:
        logger.debug('invitations app not available during account deletion cleanup')
    except Exception:
        logger.exception('Failed to cancel invitation campaigns/outbox on account deletion')


def _unregister_tenant_fcm_tokens():
    try:
        from notifications.models import DeliveryStatus, Device, NotificationDelivery

        Device.objects.all().delete()
        NotificationDelivery.objects.filter(
            status__in=[
                DeliveryStatus.QUEUED,
                DeliveryStatus.SENDING,
                DeliveryStatus.RETRYING,
            ]
        ).update(
            status=DeliveryStatus.FAILED,
            last_error_code='account_deletion_requested',
            last_error_message='Workspace scheduled for deletion.',
        )
    except ImportError:
        logger.debug('notifications app not available during account deletion cleanup')
    except Exception:
        logger.exception('Failed to unregister FCM tokens on account deletion')


def _revoke_all_tenant_sessions(schema_name: str):
    User.objects.all().update(token_version=F('token_version') + 1)

    try:
        from rest_framework_simplejwt.token_blacklist.models import (
            BlacklistedToken,
            OutstandingToken,
        )

        for tok in OutstandingToken.objects.all().iterator():
            BlacklistedToken.objects.get_or_create(token=tok)

        if schema_name and schema_name != 'public':
            with schema_context('public'):
                for tok in OutstandingToken.objects.all().iterator():
                    # Match schema claim stored in JWT payload when present in public table
                    try:
                        from rest_framework_simplejwt.tokens import RefreshToken
                        parsed = RefreshToken(tok.token, verify=False)
                        if parsed.get('schema_name') == schema_name:
                            BlacklistedToken.objects.get_or_create(token=tok)
                    except Exception:
                        continue
    except ImportError:
        logger.debug('token_blacklist not available during account deletion session revocation')
    except Exception:
        logger.exception('Failed blacklisting refresh tokens for schema %s', schema_name)


def _lookup_directory_candidates(identifier: str) -> list:
    from events.text_utils import get_phone_lookup_variants

    phone_variants = get_phone_lookup_variants(identifier)
    lookup_terms = [identifier] + [v for v in phone_variants if v != identifier]

    with schema_context('public'):
        filter_q = django_models.Q(email__iexact=identifier)
        for term in lookup_terms:
            filter_q |= django_models.Q(username__iexact=term)
            filter_q |= django_models.Q(phone_number__iexact=term)
        return list(
            UserDirectory.objects.select_related('tenant').filter(filter_q).distinct()
        )


def _match_user_with_password(cand: UserDirectory, password: str):
    if not cand.tenant:
        return None
    schema_name = cand.tenant.schema_name
    if not schema_name or schema_name == 'public':
        return None
    with schema_context(schema_name):
        user = (
            User.objects.filter(
                Q(username__iexact=cand.username)
                | (Q(email__iexact=cand.email) if cand.email else Q(pk__in=[]))
                | (Q(phone_number__iexact=cand.phone_number) if cand.phone_number else Q(pk__in=[]))
            )
            .first()
        )
        if user and user.is_active and user.has_usable_password() and user.check_password(password):
            return user
    return None


class DeleteAccountView(APIView):
    """
    POST /api/accounts/delete-account/
    Organizer/owner self-service workspace deletion request (Stage A).
    """
    permission_classes = [IsAuthenticated]
    throttle_classes = [DeleteAccountThrottle]

    def post(self, request):
        user = request.user
        if not is_owner_or_organizer(user):
            return Response(
                {
                    'code': 'forbidden',
                    'detail': 'Only workspace owners can delete the account.',
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        schema_name = getattr(connection, 'schema_name', None)
        tenant = getattr(request, 'tenant', None)
        if not tenant or getattr(tenant, 'schema_name', 'public') == 'public':
            if schema_name and schema_name != 'public':
                with schema_context('public'):
                    tenant = Client.objects.filter(schema_name=schema_name).first()

        if not tenant or tenant.schema_name == 'public':
            return Response(
                {'code': 'invalid_tenant', 'detail': 'Valid organizer workspace required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        from sync.idempotency import check_idempotency, record_idempotency

        cached = check_idempotency(request)
        if cached is not None:
            return cached

        confirm_text = request.data.get('confirm_text')
        if not _is_valid_confirm_text(confirm_text if isinstance(confirm_text, str) else ''):
            return Response(
                {
                    'code': 'invalid_confirmation',
                    'detail': 'Confirmation text must match DELETE or حذف.',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        from events.models import Event, EventStatus

        with schema_context(tenant.schema_name):
            if Event.objects.filter(status=EventStatus.LIVE).exists():
                return Response(
                    {
                        'code': 'live_event_in_progress',
                        'detail': 'Cannot delete your account while a live event is in progress.',
                    },
                    status=status.HTTP_409_CONFLICT,
                )

            _cancel_tenant_campaigns_and_outbox()
            _unregister_tenant_fcm_tokens()
            _revoke_all_tenant_sessions(tenant.schema_name)

        now = timezone.now()
        grace_days = max(0, int(getattr(settings, 'ACCOUNT_DELETION_GRACE_DAYS', 7)))
        scheduled_for = now + timedelta(days=grace_days)

        with schema_context('public'):
            with transaction.atomic():
                client = Client.objects.select_for_update().get(pk=tenant.pk)
                existing_pending = (
                    AccountDeletionRequest.objects.filter(
                        tenant=client,
                        status=AccountDeletionRequest.Status.PENDING,
                    )
                    .order_by('-requested_at')
                    .first()
                )
                if client.deletion_requested_at is not None and existing_pending is not None:
                    scheduled_for = existing_pending.scheduled_for
                    deletion_req = existing_pending
                else:
                    previous_is_active = client.is_active
                    client.is_active = False
                    client.deletion_requested_at = now
                    client.deletion_scheduled_for = scheduled_for
                    client.save(
                        update_fields=[
                            'is_active',
                            'deletion_requested_at',
                            'deletion_scheduled_for',
                        ]
                    )
                    deletion_req = AccountDeletionRequest.objects.create(
                        tenant=client,
                        tenant_slug_hash=hash_tenant_identifier(client.schema_name or client.slug),
                        requested_at=now,
                        scheduled_for=scheduled_for,
                        status=AccountDeletionRequest.Status.PENDING,
                        previous_is_active=previous_is_active,
                    )
                    PlatformAuditLog.objects.create(
                        admin_username=f'owner:{hash_tenant_identifier(str(user.email or user.username))}',
                        action='tenant.deletion_requested',
                        target_type='tenant',
                        target_id=str(client.slug),
                        details={
                            'schema_name': client.schema_name,
                            'scheduled_for': scheduled_for.isoformat(),
                            'grace_days': grace_days,
                            'request_id': str(deletion_req.id),
                        },
                    )

        response_payload = {
            'detail': 'Workspace scheduled for deletion.',
            'scheduled_for': scheduled_for.isoformat(),
            'grace_days': grace_days,
            'completed': False,
        }

        with schema_context(tenant.schema_name):
            record_idempotency(request, status.HTTP_200_OK, response_payload)

        if grace_days == 0:
            finalize_account_deletion_request(str(deletion_req.id))
            response_payload['completed'] = True

        return Response(response_payload, status=status.HTTP_200_OK)


class CancelAccountDeletionView(APIView):
    """
    POST /api/public/accounts/cancel-deletion/
    Public endpoint allowing an organizer to cancel a pending workspace deletion
    by re-authenticating with identifier+password or google_id_token.
    """
    authentication_classes = []
    permission_classes = []

    def post(self, request):
        google_id_token = request.data.get('google_id_token')
        identifier = (request.data.get('identifier') or '').strip()
        password = request.data.get('password')

        matched_tenant = None
        actor_label = ''

        if google_id_token:
            try:
                google_info = GoogleAuthService.verify_id_token(google_id_token)
            except exceptions.AuthenticationFailed as exc:
                return Response(
                    {'code': 'invalid_credentials', 'detail': str(exc)},
                    status=status.HTTP_401_UNAUTHORIZED,
                )
            except Exception:
                return Response(
                    {'code': 'invalid_credentials', 'detail': 'Google verification failed.'},
                    status=status.HTTP_401_UNAUTHORIZED,
                )

            email = (google_info.get('email') or '').strip()
            if not email:
                return Response(
                    {'code': 'invalid_credentials', 'detail': 'Google email missing.'},
                    status=status.HTTP_401_UNAUTHORIZED,
                )
            with schema_context('public'):
                candidates = list(
                    UserDirectory.objects.select_related('tenant')
                    .filter(email__iexact=email)
                    .distinct()
                )

            pending_cands = [c for c in candidates if c.tenant and c.tenant.deletion_requested_at is not None]
            if not pending_cands:
                if candidates:
                    return Response(
                        {'code': 'no_pending_deletion', 'detail': 'No pending account deletion request found.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                return Response(
                    {'code': 'invalid_credentials', 'detail': 'No matching organizer account found.'},
                    status=status.HTTP_401_UNAUTHORIZED,
                )

            for cand in pending_cands:
                with schema_context(cand.tenant.schema_name):
                    u = User.objects.filter(email__iexact=email).first()
                    if u and u.is_active:
                        if not is_owner_or_organizer(u):
                            return Response(
                                {'code': 'workspace_unavailable', 'detail': 'Workspace is unavailable.'},
                                status=status.HTTP_403_FORBIDDEN,
                            )
                        matched_tenant = cand.tenant
                        actor_label = str(u.email or u.username)
                        break

            if not matched_tenant:
                return Response(
                    {'code': 'invalid_credentials', 'detail': 'Google account verification failed.'},
                    status=status.HTTP_401_UNAUTHORIZED,
                )
        else:
            if not identifier or not password:
                return Response(
                    {
                        'code': 'credentials_required',
                        'detail': 'Identifier and password or Google token are required.',
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            candidates = _lookup_directory_candidates(identifier)
            if not candidates:
                return Response(
                    {'code': 'invalid_credentials', 'detail': 'Invalid credentials.'},
                    status=status.HTTP_401_UNAUTHORIZED,
                )

            pending_cands = [c for c in candidates if c.tenant and c.tenant.deletion_requested_at is not None]
            non_pending_authenticated = False

            for cand in pending_cands:
                user = _match_user_with_password(cand, password)
                if user:
                    if not is_owner_or_organizer(user):
                        return Response(
                            {'code': 'workspace_unavailable', 'detail': 'Workspace is unavailable.'},
                            status=status.HTTP_403_FORBIDDEN,
                        )
                    matched_tenant = cand.tenant
                    actor_label = str(user.email or user.username)
                    break

            if not matched_tenant:
                for cand in candidates:
                    if cand.tenant and cand.tenant.deletion_requested_at is None:
                        if _match_user_with_password(cand, password):
                            non_pending_authenticated = True
                            break
                if non_pending_authenticated:
                    return Response(
                        {'code': 'no_pending_deletion', 'detail': 'No pending account deletion request found.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                return Response(
                    {'code': 'invalid_credentials', 'detail': 'Invalid credentials.'},
                    status=status.HTTP_401_UNAUTHORIZED,
                )

        with schema_context('public'):
            with transaction.atomic():
                client = Client.objects.select_for_update().get(pk=matched_tenant.pk)
                pending_reqs = list(
                    AccountDeletionRequest.objects.select_for_update()
                    .filter(tenant=client, status=AccountDeletionRequest.Status.PENDING)
                    .order_by('requested_at')
                )
                restore_active = pending_reqs[-1].previous_is_active if pending_reqs else True
                client.is_active = restore_active
                client.deletion_requested_at = None
                client.deletion_scheduled_for = None
                client.save(
                    update_fields=[
                        'is_active',
                        'deletion_requested_at',
                        'deletion_scheduled_for',
                    ]
                )
                for req in pending_reqs:
                    req.status = AccountDeletionRequest.Status.CANCELLED
                    req.save(update_fields=['status'])
                PlatformAuditLog.objects.create(
                    admin_username=f'owner:{hash_tenant_identifier(actor_label)}',
                    action='tenant.deletion_cancelled',
                    target_type='tenant',
                    target_id=str(client.slug),
                    details={
                        'schema_name': client.schema_name,
                        'cancelled_count': len(pending_reqs),
                    },
                )

        return Response(
            {
                'detail': 'Workspace deletion has been cancelled.',
                'cancelled': True,
            },
            status=status.HTTP_200_OK,
        )
