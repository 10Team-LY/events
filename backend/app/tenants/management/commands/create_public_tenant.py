from django.conf import settings
from django.core.management.base import BaseCommand

from tenants.models import Client, Domain


class Command(BaseCommand):
    help = "Idempotently ensures the public tenant (schema_name='public') and its domain exist."

    def handle(self, *args, **options):
        try:
            public_tenant = Client.objects.get(schema_name='public')
            self.stdout.write("Public tenant already exists.")
        except Client.DoesNotExist:
            public_tenant = Client(
                schema_name='public',
                name='Platform Admin',
                contact_email='admin@platform.local',
                on_trial=False,
                is_active=True,
                provisioning_status=Client.ProvisioningStatus.READY,
            )
            public_tenant.auto_create_schema = False
            public_tenant.save()
            self.stdout.write(self.style.SUCCESS("Created public tenant."))

        base_domain = getattr(settings, 'TENANT_BASE_DOMAIN', 'localhost')
        extra_hosts = getattr(settings, 'ALLOWED_HOSTS', [])
        domain_names = [base_domain, 'localhost', '127.0.0.1','192.168.0.111', 'web']
        for host in extra_hosts:
            if host and not host.startswith('.') and host not in domain_names:
                domain_names.append(host)

        for domain_name in domain_names:
            domain, created = Domain.objects.get_or_create(
                domain=domain_name,
                defaults={'tenant': public_tenant, 'is_primary': domain_name == base_domain},
            )
            if created:
                self.stdout.write(self.style.SUCCESS(
                    f"Created domain '{domain_name}' for public tenant."
                ))
            else:
                self.stdout.write(f"Domain '{domain_name}' already exists.")
