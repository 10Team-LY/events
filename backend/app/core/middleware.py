import json
import logging
import time
import uuid

from django.conf import settings
from django.db import connection
from django.http import JsonResponse
from django.utils.deprecation import MiddlewareMixin
from tenants.models import Client
from django_tenants.utils import get_public_schema_name

request_logger = logging.getLogger('core.requests')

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
        # 1. First check: Is this an explicitly public API route?
        # Note: /api/public/accounts/me/ can route by X-Tenant-ID header if provided
        if request.path_info.startswith('/api/public/') and not (
            request.path_info.startswith('/api/public/accounts/me') and request.META.get('HTTP_X_TENANT_ID')
        ):
            # Force the public schema
            from django_tenants.utils import get_public_schema_urlconf
            connection.set_schema_to_public()
            request.urlconf = get_public_schema_urlconf()
            # Set request.tenant to the public tenant row
            public_schema_name = get_public_schema_name()
            tenant = Client.objects.filter(schema_name=public_schema_name).first()
            if tenant:
                request.tenant = tenant
            return self.get_response(request)

        # 2. For all other routes, check X-Tenant-ID header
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
                
        # Header not present, let downstream (or previously set tenant) handle it
        return self.get_response(request)


class RequestLoggingMiddleware(MiddlewareMixin):
    """
    Logs every HTTP request/response to Docker stdout with:
      method, full URL, status_code, duration_ms, client_ip,
      tenant_schema, user (if authenticated), and error detail (if any).

    Runs FIRST in the MIDDLEWARE stack so it wraps all downstream
    middleware (including TenantIDHeaderMiddleware short-circuits).
    """

    MAX_BODY_BYTES = 4096
    EXCLUDE_PATHS = ('/healthz', '/health', '/favicon.ico')
    SENSITIVE_PATHS = ('/login', '/token', '/password', '/auth')

    def process_request(self, request):
        request._start_time = time.perf_counter()
        request._remote_addr = self._get_client_ip(request)
        return None

    def process_response(self, request, response):
        if request.path_info.startswith(self.EXCLUDE_PATHS):
            return response

        try:
            duration_ms = int((time.perf_counter() - getattr(request, '_start_time', time.perf_counter())) * 1000)
        except Exception:
            duration_ms = -1

        tenant_schema = 'unknown'
        try:
            if hasattr(request, 'tenant') and request.tenant is not None:
                tenant_schema = getattr(request.tenant, 'schema_name', 'unknown')
            elif connection and hasattr(connection, 'schema_name'):
                tenant_schema = connection.schema_name
        except Exception:
            pass

        user_id = '-'
        user_role = '-'
        try:
            if hasattr(request, 'user') and request.user is not None and request.user.is_authenticated:
                user_id = str(getattr(request.user, 'pk', '-'))
                user_role = str(getattr(request.user, 'role', '-'))
        except Exception:
            pass

        method = request.method
        path = request.get_full_path()
        status = response.status_code
        remote_addr = getattr(request, '_remote_addr', '-')

        extra = {
            'method': method,
            'path': path,
            'status': status,
            'duration_ms': duration_ms,
            'client_ip': remote_addr,
            'tenant_schema': tenant_schema,
            'user_id': user_id,
            'user_role': user_role,
        }

        is_sensitive = any(s in path.lower() for s in self.SENSITIVE_PATHS)

        if 400 <= status < 500:
            if not is_sensitive and status in (400, 401, 403, 404, 405, 422):
                try:
                    content_type = response.get('Content-Type', '')
                    if 'json' in content_type.lower() and hasattr(response, 'content') and response.content:
                        snippet = response.content[: self.MAX_BODY_BYTES].decode('utf-8', errors='replace')
                        extra['response'] = snippet
                except Exception:
                    pass
            request_logger.warning(
                '%s %s -> %s (%dms) tenant=%s user=%s:%s ip=%s',
                method, path, status, duration_ms, tenant_schema, user_id, user_role, remote_addr,
                extra=extra,
            )
        elif status >= 500:
            request_logger.error(
                '%s %s -> %s (%dms) tenant=%s user=%s:%s ip=%s',
                method, path, status, duration_ms, tenant_schema, user_id, user_role, remote_addr,
                extra=extra,
            )
        else:
            request_logger.info(
                '%s %s -> %s (%dms) tenant=%s user=%s:%s ip=%s',
                method, path, status, duration_ms, tenant_schema, user_id, user_role, remote_addr,
                extra=extra,
            )

        return response

    def process_exception(self, request, exception):
        try:
            duration_ms = int((time.perf_counter() - getattr(request, '_start_time', time.perf_counter())) * 1000)
        except Exception:
            duration_ms = -1

        tenant_schema = 'unknown'
        try:
            if hasattr(request, 'tenant') and request.tenant is not None:
                tenant_schema = getattr(request.tenant, 'schema_name', 'unknown')
            elif connection and hasattr(connection, 'schema_name'):
                tenant_schema = connection.schema_name
        except Exception:
            pass

        user_id = '-'
        user_role = '-'
        try:
            if hasattr(request, 'user') and request.user is not None and request.user.is_authenticated:
                user_id = str(getattr(request.user, 'pk', '-'))
                user_role = str(getattr(request.user, 'role', '-'))
        except Exception:
            pass

        request_logger.exception(
            'EXCEPTION %s %s (%dms) tenant=%s user=%s:%s ip=%s : %s',
            request.method, request.get_full_path(), duration_ms, tenant_schema,
            user_id, user_role, getattr(request, '_remote_addr', '-'),
            str(exception),
        )
        return None

    @staticmethod
    def _get_client_ip(request):
        forwarded = request.META.get('HTTP_X_FORWARDED_FOR')
        if forwarded:
            return forwarded.split(',')[0].strip()
        return request.META.get('HTTP_X_REAL_IP') or request.META.get('REMOTE_ADDR') or '-'
