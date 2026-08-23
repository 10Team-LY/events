from django.conf import settings
from django.db import connection
from django.http import JsonResponse
from tenants.models import Client
from django_tenants.utils import get_public_schema_name
import uuid

class TenantIDHeaderMiddleware:
    """
    Resolves the tenant via an X-Tenant-ID request header.
    Runs BEFORE TenantMainMiddleware.
    If the header is present, it looks up the Client by slug, then schema_name, then pk.
    If found, it sets the tenant on the connection and sets request.urlconf.
    If the header is present but matches no tenant, returns 400.
    If the header is absent, it passes through.
    """
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        tenant_id = request.META.get('HTTP_X_TENANT_ID')
        
        if tenant_id:
            tenant = None
            
            # Try to lookup by UUID slug first
            try:
                uuid_obj = uuid.UUID(tenant_id)
                tenant = Client.objects.filter(slug=uuid_obj).first()
            except ValueError:
                pass
            
            # Fallback to schema_name
            if not tenant:
                tenant = Client.objects.filter(schema_name=tenant_id).first()
                
            # Fallback to PK
            if not tenant and tenant_id.isdigit():
                tenant = Client.objects.filter(pk=tenant_id).first()
                
            if tenant:
                request.tenant = tenant
                connection.set_tenant(request.tenant)
                
                # Set URL conf based on tenant type (public vs regular)
                if tenant.schema_name == get_public_schema_name():
                    request.urlconf = settings.PUBLIC_SCHEMA_URLCONF
                else:
                    request.urlconf = settings.ROOT_URLCONF
                    
                # Setup tenant properties expected by django-tenants downstream
                tenant.domain_url = request.get_host()
                
                return self.get_response(request)
            else:
                return JsonResponse(
                    {'detail': f'Invalid X-Tenant-ID: {tenant_id}'}, 
                    status=400
                )
                
        # Header not present, let downstream (TenantMainMiddleware) handle it
        return self.get_response(request)
