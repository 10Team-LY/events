from django.db import migrations

def backfill_tenant_names(apps, schema_editor):
    Client = apps.get_model('tenants', 'Client')
    for client in Client.objects.all():
        if not client.first_name and not client.last_name:
            # We split the existing name (formerly company_name)
            parts = client.name.split(' ', 1)
            if len(parts) == 2:
                client.first_name = parts[0]
                client.last_name = parts[1]
            else:
                client.first_name = client.name or "Admin"
                client.last_name = "User"
            client.save()

class Migration(migrations.Migration):

    dependencies = [
        ('tenants', '0002_add_slug_and_names'),
    ]

    operations = [
        migrations.RunPython(backfill_tenant_names),
    ]
