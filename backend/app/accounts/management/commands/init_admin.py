import os

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django_tenants.utils import get_public_schema_name, schema_context
from tenants.models import UserDirectory

User = get_user_model()


class Command(BaseCommand):
    help = "Idempotently creates or updates the default Admin superuser on the public schema."

    def handle(self, *args, **options):
        username = os.environ.get('DJANGO_SUPERUSER_USERNAME', 'admin')
        email = os.environ.get('DJANGO_SUPERUSER_EMAIL', 'admin@guestflow.io')
        password = os.environ.get('DJANGO_SUPERUSER_PASSWORD', 'admin1234')

        if not username or not password:
            self.stdout.write(self.style.WARNING(
                "DJANGO_SUPERUSER_USERNAME or DJANGO_SUPERUSER_PASSWORD not set. Skipping admin creation."
            ))
            return

        with schema_context(get_public_schema_name()):
            if not User.objects.filter(username=username).exists():
                self.stdout.write(f"Creating default platform Admin user '{username}'...")
                User.objects.create_superuser(
                    username=username,
                    email=email,
                    password=password,
                    role=User.Role.ADMIN,
                )
                self.stdout.write(self.style.SUCCESS(f"Superuser '{username}' created successfully."))
            else:
                user = User.objects.get(username=username)
                user.email = email
                user.role = User.Role.ADMIN
                user.is_staff = True
                user.is_superuser = True
                user.set_password(password)
                user.save()
                self.stdout.write(self.style.SUCCESS(
                    f"Superuser '{username}' already exists. Refreshed permissions and password."
                ))

            # Upsert into UserDirectory
            UserDirectory.objects.update_or_create(
                username=username,
                defaults={
                    'email': email,
                    'role': User.Role.ADMIN,
                    'tenant': None
                }
            )
