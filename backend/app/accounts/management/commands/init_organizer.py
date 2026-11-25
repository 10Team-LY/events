import os
from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django_tenants.utils import get_public_schema_name, schema_context
from tenants.models import Client, Domain, UserDirectory
from django.contrib.auth.hashers import make_password

User = get_user_model()

class Command(BaseCommand):
    help = "Idempotently creates a test Organizer, their tenant, and schema."

    def handle(self, *args, **options):
        username = os.environ.get('TEST_ORGANIZER_USERNAME', 'organizer')
        email = os.environ.get('TEST_ORGANIZER_EMAIL', 'organizer@guestflow.io')
        password = os.environ.get('TEST_ORGANIZER_PASSWORD', 'organizer1234')
        base_domain = getattr(settings, 'TENANT_BASE_DOMAIN', 'localhost')

        if not username or not password:
            self.stdout.write(self.style.WARNING("Username or password not set. Skipping organizer creation."))
            return

        public_schema = get_public_schema_name()

        with schema_context(public_schema):
            # Check if tenant exists
            client = Client.objects.filter(contact_email=email).first()
            if not client:
                self.stdout.write("Creating test Organizer tenant...")
                client = Client(
                    first_name='Test',
                    last_name='Organizer',
                    contact_email=email,
                    is_active=True,
                    provisioning_status=Client.ProvisioningStatus.READY
                )
                # auto_create_schema is False in models, we'll call create_schema explicitly
                client.save()
                
                # Create schema
                client.create_schema(check_if_exists=True, verbosity=1)

                Domain.objects.get_or_create(
                    domain=f"{client.schema_name}.{base_domain}",
                    defaults={'tenant': client, 'is_primary': True},
                )
                self.stdout.write(self.style.SUCCESS(f"Tenant '{client.schema_name}' created."))
            else:
                self.stdout.write(f"Tenant for {email} already exists: {client.schema_name}")

        schema_name = client.schema_name

        with schema_context(schema_name):
            if not User.objects.filter(username=username).exists():
                self.stdout.write(f"Creating Organizer user '{username}' inside schema '{schema_name}'...")
                user = User(
                    username=username,
                    email=email,
                    role=User.Role.ORGANIZER,
                )
                user.set_password(password)
                user.save()
                self.stdout.write(self.style.SUCCESS(f"User '{username}' created successfully."))
            else:
                user = User.objects.get(username=username)
                user.email = email
                user.role = User.Role.ORGANIZER
                user.set_password(password)
                user.save()
                self.stdout.write(self.style.SUCCESS(f"User '{username}' already exists. Refreshed password."))

        with schema_context(public_schema):
            # Upsert into UserDirectory
            UserDirectory.objects.update_or_create(
                username=username,
                defaults={
                    'email': email,
                    'role': User.Role.ORGANIZER,
                    'tenant': client
                }
            )
            self.stdout.write(self.style.SUCCESS("Synced to UserDirectory."))

        self.stdout.write(self.style.SUCCESS("Test Organizer initialization complete!"))
