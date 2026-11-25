import logging
from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from django_tenants.utils import schema_context, get_public_schema_name
from tenants.models import Client, UserDirectory

User = get_user_model()
logger = logging.getLogger(__name__)

class Command(BaseCommand):
    help = "Iterate through all tenants (and public) and sync Users to UserDirectory."

    def handle(self, *args, **options):
        self.stdout.write("Starting UserDirectory sync...")
        
        public_schema = get_public_schema_name()

        # 1. Sync public schema users (Admins)
        with schema_context(public_schema):
            admins = User.objects.all()
            for admin_user in admins:
                UserDirectory.objects.update_or_create(
                    username=admin_user.username,
                    defaults={
                        'email': admin_user.email,
                        'role': admin_user.role,
                        'tenant': None
                    }
                )
            self.stdout.write(self.style.SUCCESS(f"Synced {admins.count()} users from public schema."))

        # 2. Sync tenant schema users (Organizers and Staff)
        with schema_context(public_schema):
            clients = list(Client.objects.exclude(schema_name=public_schema))

        for client in clients:
            with schema_context(client.schema_name):
                users = list(User.objects.all())
            
            with schema_context(public_schema):
                for user in users:
                    UserDirectory.objects.update_or_create(
                        username=user.username,
                        defaults={
                            'email': user.email,
                            'role': user.role,
                            'tenant': client
                        }
                    )
                self.stdout.write(self.style.SUCCESS(f"Synced {len(users)} users from schema '{client.schema_name}'."))
        
        self.stdout.write(self.style.SUCCESS("Finished UserDirectory sync successfully!"))
