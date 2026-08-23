from django.contrib import admin
from .models import Client, Domain


@admin.register(Client)
class ClientAdmin(admin.ModelAdmin):
    list_display = ('slug', 'first_name', 'last_name', 'name', 'schema_name', 'contact_email', 'provisioning_status', 'is_active')
    list_filter = ('provisioning_status', 'is_active', 'on_trial')
    search_fields = ('name', 'schema_name', 'contact_email', 'slug')


@admin.register(Domain)
class DomainAdmin(admin.ModelAdmin):
    list_display = ('domain', 'tenant', 'is_primary')