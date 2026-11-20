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
