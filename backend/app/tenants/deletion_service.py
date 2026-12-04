import hashlib
import logging
from typing import Any, Dict, List, Optional

from django.apps import apps
from django.conf import settings
from django.core.files.storage import default_storage
from django.db import connection, transaction
from django.db.models import Q
from django.utils import timezone
from django_tenants.utils import get_public_schema_name, schema_context

from .models import (
    AccountDeletionRequest,
    Client,
    Domain,
    MessagingDeliveryIndex,
    PaymentVerification,
    PlatformAuditLog,
    TenantMessagingEndpoint,
    UserDirectory,
)

logger = logging.getLogger('tenants.deletion')

_PII_DETAIL_KEYS = frozenset({
    'email',
    'contact_email',
    'phone',
    'phone_number',
    'contact_phone',
    'organizer_name',
    'full_name',
    'first_name',
    'last_name',
    'submitted_by_name',
    'submitted_by_email',
    'username',
    'name',
})


def hash_tenant_identifier(value: Any) -> str:
    """Returns a non-reversible SHA-256 hex digest for public audit trails."""
    raw = str(value or '').strip().encode('utf-8')
    return hashlib.sha256(raw).hexdigest()


def _schema_exists(schema_name: str) -> bool:
    if not schema_name:
        return False
    with connection.cursor() as cursor:
        cursor.execute(
            "SELECT 1 FROM information_schema.schemata WHERE schema_name = %s",
            [schema_name],
        )
        return cursor.fetchone() is not None


def _normalize_storage_path(raw_path: str) -> str:
    path = (raw_path or '').strip()
    if not path:
        return ''
    media_url = getattr(settings, 'MEDIA_URL', '/media/') or '/media/'
    if path.startswith('http://') or path.startswith('https://'):
        idx = path.find(media_url)
        if idx == -1:
            return ''
        path = path[idx + len(media_url):]
    elif path.startswith(media_url):
        path = path[len(media_url):]
    return path.lstrip('/')


def _collect_storage_files_recursive(prefix: str) -> List[str]:
    """Safely lists stored files under a relative prefix via Django storage API."""
    collected: List[str] = []
    if not prefix:
        return collected
    try:
        dirs, files = default_storage.listdir(prefix)
    except (FileNotFoundError, NotImplementedError, OSError):
        return collected
    for fname in files:
        collected.append(f"{prefix.rstrip('/')}/{fname}")
    for dname in dirs:
        collected.extend(_collect_storage_files_recursive(f"{prefix.rstrip('/')}/{dname}"))
    return collected


def _delete_tenant_storage_files(client: Client, schema_still_exists: bool) -> int:
    """Step 1: Delete invitation cards, receipts, and media under tenant prefixes."""
    paths_to_delete: List[str] = []

    if schema_still_exists and apps.is_installed('invitations'):
        try:
            with schema_context(client.schema_name):
                from invitations.models import InvitationCardAsset
                card_paths = list(
                    InvitationCardAsset.objects.exclude(file_path='').values_list('file_path', flat=True)
                )
                paths_to_delete.extend(card_paths)
        except Exception as exc:
            logger.warning('[DELETION_CARD_ASSETS_WARN] schema=%s err=%s', client.schema_name, exc)

    # Collect any PaymentVerification receipt files linked to this tenant
    receipt_urls = list(
        PaymentVerification.objects.filter(tenant=client)
        .exclude(receipt_url='')
        .values_list('receipt_url', flat=True)
    )
    for url in receipt_urls:
        norm = _normalize_storage_path(url)
        if norm:
            paths_to_delete.append(norm)

    # Walk conventional tenant storage prefixes
    for prefix in (
        f"cards/{client.schema_name}",
        f"receipts/{client.schema_name}",
        f"tenants/{client.schema_name}",
    ):
        paths_to_delete.extend(_collect_storage_files_recursive(prefix))

    deleted_count = 0
    for path in dict.fromkeys(p for p in paths_to_delete if p):
        try:
            if default_storage.exists(path):
                default_storage.delete(path)
                deleted_count += 1
        except Exception as exc:
            logger.warning('[DELETION_STORAGE_WARN] path=%s err=%s', path, exc)
    return deleted_count


def _collect_tenant_counts_hook(client: Client, schema_still_exists: bool) -> Dict[str, int]:
    """Reads aggregate non-PII counts before schema drop for audit summary."""
    counts: Dict[str, int] = {}
    if not schema_still_exists:
        return counts
    try:
        with schema_context(client.schema_name):
            from accounts.models import User
            counts['users'] = User.objects.count()
            if apps.is_installed('events'):
                from events.models import CheckInLog, Event, EventPass, EventStaff, Table, Task, Venue
                counts['events'] = Event.objects.count()
                counts['venues'] = Venue.objects.count()
                counts['tables'] = Table.objects.count()
                counts['tasks'] = Task.objects.count()
                counts['event_passes'] = EventPass.objects.count()
                counts['check_in_logs'] = CheckInLog.objects.count()
                counts['event_staff'] = EventStaff.objects.count()
            if apps.is_installed('guests'):
                from guests.models import Guest
                counts['directory_guests'] = Guest.objects.count()
            if apps.is_installed('notifications'):
                from notifications.models import Device, Notification
                counts['devices'] = Device.objects.count()
                counts['notifications'] = Notification.objects.count()
            if apps.is_installed('invitations'):
                from invitations.models import InvitationCampaign, InvitationOutbox
                counts['invitation_campaigns'] = InvitationCampaign.objects.count()
                counts['invitation_outbox'] = InvitationOutbox.objects.count()
    except Exception as exc:
        logger.warning('[DELETION_COUNTS_WARN] schema=%s err=%s', client.schema_name, exc)
    return counts


def _cleanup_optional_module_tokens_hook(schema_name: str, schema_still_exists: bool) -> Dict[str, int]:
    """Unregisters FCM devices and blacklists tenant JWTs if those modules exist."""
    removed = {'devices': 0, 'tokens': 0}
    if not schema_still_exists:
        return removed
    try:
        with schema_context(schema_name):
            if apps.is_installed('notifications'):
                from notifications.models import Device
                deleted, _ = Device.objects.all().delete()
                removed['devices'] = deleted
            if apps.is_installed('rest_framework_simplejwt.token_blacklist'):
                from rest_framework_simplejwt.token_blacklist.models import (
                    BlacklistedToken,
                    OutstandingToken,
                )
                b_cnt, _ = BlacklistedToken.objects.all().delete()
                o_cnt, _ = OutstandingToken.objects.all().delete()
                removed['tokens'] = b_cnt + o_cnt
    except Exception as exc:
        logger.warning('[DELETION_MODULE_TOKENS_WARN] schema=%s err=%s', schema_name, exc)
    return removed


def _redact_audit_details(details: Any, *, raw_identifiers: set[str], tenant_hash: str) -> Any:
    if isinstance(details, dict):
        cleaned = {}
        for k, v in details.items():
            if k.lower() in _PII_DETAIL_KEYS:
                cleaned[k] = '[redacted]'
            elif isinstance(v, str) and any(ident and ident in v for ident in raw_identifiers):
                cleaned[k] = tenant_hash
            else:
                cleaned[k] = _redact_audit_details(v, raw_identifiers=raw_identifiers, tenant_hash=tenant_hash)
        return cleaned
    if isinstance(details, list):
        return [_redact_audit_details(item, raw_identifiers=raw_identifiers, tenant_hash=tenant_hash) for item in details]
    return details


def _mark_step(deletion_request: Optional[AccountDeletionRequest], step_name: str) -> None:
    if deletion_request is None:
        return
    deletion_request.last_step = step_name
    deletion_request.save(update_fields=['last_step'])


def delete_tenant_completely(
    client: Client,
    *,
    deletion_request: Optional[AccountDeletionRequest] = None,
    admin_username: str = 'system',
) -> Dict[str, Any]:
    """
    Idempotent, resumable, shared permanent deletion pipeline used by both
    self-service finalized deletions and Super Admin cascade deletions.
    """
    if client.schema_name == get_public_schema_name():
        raise ValueError('Cannot delete the platform public tenant.')

    schema_name = client.schema_name
    tenant_slug_str = str(client.slug)
    tenant_slug_hash = hash_tenant_identifier(tenant_slug_str)

    with schema_context(get_public_schema_name()):
        if deletion_request is None:
            deletion_request = (
                AccountDeletionRequest.objects.filter(
                    tenant=client,
                    status__in=[
                        AccountDeletionRequest.Status.PENDING,
                        AccountDeletionRequest.Status.FAILED,
                    ],
                )
                .order_by('-requested_at')
                .first()
            )
        schema_still_exists = _schema_exists(schema_name)
        summary: Dict[str, Any] = _collect_tenant_counts_hook(client, schema_still_exists)

        # Step 1: Delete stored media files (cards, receipts, etc.)
        storage_deleted = _delete_tenant_storage_files(client, schema_still_exists)
        summary['storage_files_deleted'] = storage_deleted
        _mark_step(deletion_request, 'storage_deleted')
        logger.info('[DELETION_STEP_1_STORAGE] hash=%s files=%d', tenant_slug_hash[:12], storage_deleted)

        # Step 2: Public-schema & token cleanup
        token_stats = _cleanup_optional_module_tokens_hook(schema_name, schema_still_exists)
        summary.update(token_stats)

        usernames = list(
            UserDirectory.objects.filter(tenant=client).values_list('username', flat=True)
        )
        ud_deleted, _ = UserDirectory.objects.filter(tenant=client).delete()
        mdi_deleted, _ = MessagingDeliveryIndex.objects.filter(schema_name=schema_name).delete()
        endpoint_deleted, _ = TenantMessagingEndpoint.objects.filter(tenant=client).delete()
        domain_deleted, _ = Domain.objects.filter(tenant=client).delete()

        # Also clean public-schema token_blacklist entries matching tenant usernames if present
        if usernames and apps.is_installed('rest_framework_simplejwt.token_blacklist'):
            try:
                from rest_framework_simplejwt.token_blacklist.models import (
                    BlacklistedToken,
                    OutstandingToken,
                )
                pub_toks = OutstandingToken.objects.filter(user__username__in=usernames)
                BlacklistedToken.objects.filter(token__in=pub_toks).delete()
                pub_toks.delete()
            except Exception:
                pass

        summary['user_directory_deleted'] = ud_deleted
        summary['messaging_index_deleted'] = mdi_deleted
        summary['messaging_endpoints_deleted'] = endpoint_deleted
        summary['domains_deleted'] = domain_deleted
        _mark_step(deletion_request, 'public_cleanup_done')
        logger.info(
            '[DELETION_STEP_2_PUBLIC] hash=%s ud=%d msg_idx=%d',
            tenant_slug_hash[:12],
            ud_deleted,
            mdi_deleted,
        )

        # Step 3: Anonymize PaymentVerification & redact PlatformAuditLog PII
        payments_qs = PaymentVerification.objects.filter(tenant=client)
        anonymized_payments = payments_qs.update(
            tenant=None,
            submitted_by_name='',
            submitted_by_email='',
            reference_number='',
            receipt_url='',
            admin_notes='[anonymized on account deletion]',
        )
        summary['payments_anonymized'] = anonymized_payments

        raw_identifiers = {
            tenant_slug_str,
            schema_name,
            client.contact_email or '',
            client.contact_phone or '',
        } - {''}
        audit_qs = PlatformAuditLog.objects.filter(
            Q(target_id__in=[tenant_slug_str, schema_name])
            | Q(admin_username__in=list(raw_identifiers))
        )
        redacted_audits = 0
        for audit in audit_qs:
            audit.target_id = tenant_slug_hash
            if audit.admin_username and any(
                ident and ident in audit.admin_username for ident in raw_identifiers
            ):
                audit.admin_username = tenant_slug_hash
            audit.details = _redact_audit_details(
                audit.details,
                raw_identifiers=raw_identifiers,
                tenant_hash=tenant_slug_hash,
            )
            audit.ip_address = None
            audit.save(update_fields=['admin_username', 'target_id', 'details', 'ip_address'])
            redacted_audits += 1
        summary['audit_logs_redacted'] = redacted_audits
        _mark_step(deletion_request, 'financials_anonymized')
        logger.info(
            '[DELETION_STEP_3_ANONYMIZE] hash=%s payments=%d audits=%d',
            tenant_slug_hash[:12],
            anonymized_payments,
            redacted_audits,
        )

        # Step 4: Drop tenant PostgreSQL schema CASCADE and Client registry row
        # Detach deletion_request FK before deleting Client just in case DB checks FK order
        if deletion_request is not None and deletion_request.tenant_id is not None:
            deletion_request.tenant = None
            deletion_request.save(update_fields=['tenant'])

        schema_dropped = False
        if Client.objects.filter(pk=client.pk).exists():
            if _schema_exists(schema_name):
                client.delete(force_drop=True)
                schema_dropped = True
            else:
                client.delete(force_drop=False)
        elif _schema_exists(schema_name):
            with connection.cursor() as cursor:
                cursor.execute(f'DROP SCHEMA IF EXISTS "{schema_name}" CASCADE')
            schema_dropped = True

        summary['schema_dropped'] = schema_dropped
        _mark_step(deletion_request, 'schema_dropped')
        logger.info('[DELETION_STEP_4_DROP] hash=%s dropped=%s', tenant_slug_hash[:12], schema_dropped)

        # Step 5: Write non-PII completion audit entry & mark AccountDeletionRequest completed
        PlatformAuditLog.objects.create(
            admin_username=admin_username,
            action='tenant.deleted',
            target_type='tenant',
            target_id=tenant_slug_hash,
            details={
                'tenant_slug_hash': tenant_slug_hash,
                'counts': summary,
            },
        )
        if deletion_request is not None:
            deletion_request.status = AccountDeletionRequest.Status.COMPLETED
            deletion_request.completed_at = timezone.now()
            deletion_request.error = ''
            deletion_request.last_step = 'completed'
            deletion_request.summary = summary
            deletion_request.tenant = None
            deletion_request.save(
                update_fields=[
                    'status',
                    'completed_at',
                    'error',
                    'last_step',
                    'summary',
                    'tenant',
                ]
            )
        logger.info('[DELETION_STEP_5_COMPLETE] hash=%s', tenant_slug_hash[:12])
        return summary
