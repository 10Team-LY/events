from django.test import TestCase, RequestFactory
from django.conf import settings
from tenants.models import Client
from core.middleware import TenantIDHeaderMiddleware
from django.http import HttpResponse

class TenantIDHeaderMiddlewareTest(TestCase):
    def setUp(self):
        self.factory = RequestFactory()
        self.public_tenant = Client.objects.create(
            schema_name='public',
            first_name='Public',
            last_name='Tenant',
            contact_email='admin@public.com',
            name='Public Tenant',
            auto_create_schema=False
        )
        self.tenant = Client.objects.create(
            schema_name='test_schema',
            first_name='Test',
            last_name='User',
            contact_email='test@example.com',
            name='Test User',
            auto_create_schema=False
        )
        
        def dummy_get_response(request):
            return HttpResponse("OK")
            
        self.middleware = TenantIDHeaderMiddleware(dummy_get_response)

    def test_routing_by_slug(self):
        request = self.factory.get('/', HTTP_X_TENANT_ID=str(self.tenant.slug))
        response = self.middleware(request)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(request.tenant, self.tenant)
        self.assertEqual(request.urlconf, settings.ROOT_URLCONF)

    def test_routing_by_schema_name(self):
        request = self.factory.get('/', HTTP_X_TENANT_ID='test_schema')
        response = self.middleware(request)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(request.tenant, self.tenant)

    def test_routing_by_pk(self):
        request = self.factory.get('/', HTTP_X_TENANT_ID=str(self.tenant.pk))
        response = self.middleware(request)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(request.tenant, self.tenant)

    def test_invalid_header_returns_400(self):
        request = self.factory.get('/', HTTP_X_TENANT_ID='invalid_tenant_id')
        response = self.middleware(request)
        self.assertEqual(response.status_code, 400)

    def test_fallback_when_header_absent(self):
        request = self.factory.get('/')
        response = self.middleware(request)
        self.assertEqual(response.status_code, 200)
        self.assertFalse(hasattr(request, 'tenant'))
