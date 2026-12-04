import logging

from celery import shared_task
from django_tenants.utils import get_public_schema_name, schema_context

logger = logging.getLogger(__name__)


@shared_task(
    bind=True,
    max_retries=3,
    default_retry_delay=10,
    name='tenants.provision_tenant_schema',
)
def provision_tenant_schema(self, client_id, base_domain, organizer_username,
                             organizer_email, organizer_phone, hashed_password):
    """
    Runs in a Celery worker — off the HTTP request path — so that many
    simultaneous signups each get their schema created and migrated one
    task at a time (per worker), instead of racing against each other
    inside concurrent web requests.

    hashed_password is already hashed (via django.contrib.auth.hashers
    .make_password) by the serializer BEFORE this task is queued, so a
    plaintext password never sits in the RabbitMQ broker or task logs.
    """
    from .models import Client, Domain, UserDirectory
    from accounts.models import User

    public = get_public_schema_name()

    with schema_context(public):
        try:
            client = Client.objects.get(id=client_id)
        except Client.DoesNotExist:
            logger.error("provision_tenant_schema: Client id=%s not found", client_id)
            return

        client.provisioning_status = Client.ProvisioningStatus.PROVISIONING
        client.save(update_fields=['provisioning_status'])

        try:
            client.create_schema(check_if_exists=True, verbosity=1)

            Domain.objects.get_or_create(
                domain=f"{client.schema_name}.{base_domain}",
                defaults={'tenant': client, 'is_primary': True},
            )
        except Exception as exc:
            logger.exception("Failed provisioning tenant '%s'", client.schema_name)
            client.provisioning_status = Client.ProvisioningStatus.FAILED
            client.provisioning_error = str(exc)[:500]
            client.save(update_fields=['provisioning_status', 'provisioning_error'])
            raise self.retry(exc=exc)

        schema_name = client.schema_name

    try:
        with schema_context(schema_name):
            user = User(
                username=organizer_username,
                email=organizer_email if organizer_email else "",
                phone_number=organizer_phone if organizer_phone else "",
                first_name=client.first_name,
                last_name=client.last_name,
                full_name=client.name or f"{client.first_name} {client.last_name}".strip(),
                role=User.Role.ORGANIZER,
            )
            user.password = hashed_password
            user.save()
    except Exception as exc:
        with schema_context(public):
            client = Client.objects.get(id=client_id)
            logger.exception("Failed creating organizer for tenant '%s'", schema_name)
            client.provisioning_status = Client.ProvisioningStatus.FAILED
            client.provisioning_error = str(exc)[:500]
            client.save(update_fields=['provisioning_status', 'provisioning_error'])
        raise self.retry(exc=exc)

    with schema_context(public):
        client = Client.objects.get(id=client_id)
        
        # Dual-write Organizer to UserDirectory
        UserDirectory.objects.create(
            email=organizer_email if organizer_email else None,
            phone_number=organizer_phone if organizer_phone else None,
            username=organizer_username,
            role=User.Role.ORGANIZER,
            tenant=client
        )

        client.provisioning_status = Client.ProvisioningStatus.READY
        client.is_active = True
        client.provisioning_error = ''
        client.save(update_fields=['provisioning_status', 'is_active', 'provisioning_error'])
        logger.info("Tenant '%s' provisioned successfully.", client.schema_name)


def active_non_deleting_tenants():
    """Returns active tenant Clients that are NOT pending deletion."""
    from .models import Client
    public_schema = get_public_schema_name()
    return Client.objects.exclude(schema_name=public_schema).filter(
        is_active=True,
        deletion_requested_at__isnull=True,
    )


def is_tenant_active_for_background(schema_name: str) -> bool:
    """Checks whether a tenant schema is active and has no pending deletion."""
    from .models import Client
    if not schema_name or schema_name == get_public_schema_name():
        return True
    with schema_context(get_public_schema_name()):
        return Client.objects.filter(
            schema_name=schema_name,
            is_active=True,
            deletion_requested_at__isnull=True,
        ).exists()


@shared_task(
    bind=True,
    name='tenants.tasks.finalize_account_deletion_request',
)
def finalize_account_deletion_request(self, request_id: str) -> bool:
    """
    Executes one due AccountDeletionRequest with row-level lock (`skip_locked`)
    and exponential backoff retries on failure.
    """
    from django.conf import settings
    from django.db import transaction
    from django.utils import timezone
    from .deletion_service import delete_tenant_completely
    from .models import AccountDeletionRequest

    max_attempts = int(getattr(settings, 'ACCOUNT_DELETION_MAX_ATTEMPTS', 5) or 5)
    public = get_public_schema_name()
    now = timezone.now()

    with schema_context(public):
        with transaction.atomic():
            req = (
                AccountDeletionRequest.objects.select_for_update(
                    of=('self',),
                    skip_locked=True,
                )
                .select_related('tenant')
                .filter(
                    id=request_id,
                    status__in=[
                        AccountDeletionRequest.Status.PENDING,
                        AccountDeletionRequest.Status.FAILED,
                    ],
                    scheduled_for__lte=now,
                    attempts__lt=max_attempts,
                )
                .first()
            )
            if req is None:
                return False

            req.attempts += 1
            req.save(update_fields=['attempts'])
            tenant = req.tenant
            req_status_target = req

        try:
            if tenant is None:
                req_status_target.status = AccountDeletionRequest.Status.COMPLETED
                req_status_target.completed_at = timezone.now()
                req_status_target.error = ''
                req_status_target.last_step = 'completed'
                req_status_target.save(
                    update_fields=['status', 'completed_at', 'error', 'last_step']
                )
                return True

            delete_tenant_completely(
                tenant,
                deletion_request=req_status_target,
                admin_username='system_deletion_scheduler',
            )
            return True
        except Exception as exc:
            logger.exception(
                '[ACCOUNT_DELETION_FINALIZE_FAIL] req=%s attempt=%d err=%s',
                req_status_target.id,
                req_status_target.attempts,
                exc,
            )
            req_status_target.status = AccountDeletionRequest.Status.FAILED
            req_status_target.error = str(exc)[:2000]
            req_status_target.save(update_fields=['status', 'error'])

            if req_status_target.attempts < max_attempts:
                countdown = min(3600, 60 * (2 ** max(0, req_status_target.attempts - 1)))
                try:
                    self.retry(exc=exc, countdown=countdown, max_retries=max_attempts)
                except Exception:
                    pass
            return False


@shared_task(name='tenants.tasks.process_account_deletions')
def process_account_deletions() -> int:
    """
    Hourly Celery Beat task finding due AccountDeletionRequest rows and running
    each deletion safely one-by-one under DB row locking.
    """
    from django.conf import settings
    from django.utils import timezone
    from .models import AccountDeletionRequest

    max_attempts = int(getattr(settings, 'ACCOUNT_DELETION_MAX_ATTEMPTS', 5) or 5)
    now = timezone.now()
    processed = 0

    with schema_context(get_public_schema_name()):
        due_ids = list(
            AccountDeletionRequest.objects.filter(
                status__in=[
                    AccountDeletionRequest.Status.PENDING,
                    AccountDeletionRequest.Status.FAILED,
                ],
                scheduled_for__lte=now,
                attempts__lt=max_attempts,
            )
            .order_by('scheduled_for')
            .values_list('id', flat=True)[:50]
        )

    for req_id in due_ids:
        if finalize_account_deletion_request(str(req_id)):
            processed += 1
    return processed
