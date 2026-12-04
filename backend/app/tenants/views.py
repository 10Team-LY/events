import time
from django.db import connection
from django.utils import timezone
from rest_framework import generics, permissions, status, serializers
from rest_framework.views import APIView
from rest_framework.response import Response

from accounts.permissions import IsAdmin
from .models import Client
from .serializers import ClientSerializer, TenantRegisterSerializer


class TenantRegisterView(generics.CreateAPIView):
    """
    POST /api/tenants/register/   (PUBLIC)

    Public endpoint to register a new tenant.
    Body: first_name, last_name, contact_email, contact_phone,
          organizer_username, organizer_password

    Returns immediately (202) — schema creation happens in the background.
    Poll /api/tenants/status/<schema_name>/ until provisioning_status is
    "ready", then the Organizer can log in at <schema_name>.<base_domain>.
    """
    serializer_class = TenantRegisterSerializer
    permission_classes = [permissions.AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        tenant = serializer.save()
        return Response(
            {
                'message': "Your account is being created — this usually takes a few seconds.",
                'schema_name': tenant.schema_name,
                'provisioning_status': tenant.provisioning_status,
                'status_check_url': f'/api/tenants/status/{tenant.schema_name}/',
            },
            status=status.HTTP_202_ACCEPTED,
        )


class TenantStatusView(generics.RetrieveAPIView):
    """
    GET /api/tenants/status/<schema_name>/   (PUBLIC)
    Lets the signup frontend poll while the Celery worker finishes
    provisioning the schema in the background.
    """
    serializer_class = ClientSerializer
    permission_classes = [permissions.AllowAny]
    lookup_field = 'schema_name'
    lookup_url_kwarg = 'schema_name'
    queryset = Client.objects.all()


class TenantListView(generics.ListAPIView):
    """
    GET /api/tenants/   (Admin only — platform owner sees all subscribers)
    Must be hit on the PUBLIC domain, since Admin accounts live there.
    """
    serializer_class = ClientSerializer
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get_queryset(self):
        return (
            Client.objects.exclude(schema_name='public')
            .prefetch_related('deletion_requests')
            .order_by('-created_on')
        )


class TenantDetailManageView(generics.RetrieveUpdateDestroyAPIView):
    """
    GET, PATCH, DELETE /api/tenants/<uuid:slug>/   (Admin only)
    Platform Admin manages or deletes an individual tenant/organizer.
    DELETE executes the shared deletion pipeline (storage cleanup, public index
    cleanup, payment/audit anonymization, and Postgres schema CASCADE drop).
    """
    serializer_class = ClientSerializer
    permission_classes = [permissions.IsAuthenticated, IsAdmin]
    lookup_field = 'slug'
    queryset = Client.objects.exclude(schema_name='public').prefetch_related('deletion_requests')

    def perform_destroy(self, instance):
        if instance.schema_name == 'public':
            raise serializers.ValidationError({"detail": "Cannot delete platform public tenant."})
        from .deletion_service import delete_tenant_completely
        admin_username = getattr(getattr(self.request, 'user', None), 'username', 'admin') or 'admin'
        delete_tenant_completely(instance, admin_username=admin_username)


class SystemMonitoringView(APIView):
    """
    GET /api/tenants/monitoring/   (Admin only)
    Provides real-time system metrics, database health, worker status,
    and subscriber counts for the Super Admin dashboard.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        start_time = time.time()

        # Database health check & total schemas
        with connection.cursor() as cursor:
            cursor.execute("SELECT count(*) FROM information_schema.schemata")
            total_schemas = cursor.fetchone()[0]
        db_latency_ms = round((time.time() - start_time) * 1000, 2)

        # Tenants breakdown
        tenants_qs = Client.objects.exclude(schema_name='public')
        total_tenants = tenants_qs.count()
        active_tenants = tenants_qs.filter(is_active=True).count()
        trial_tenants = tenants_qs.filter(on_trial=True).count()

        provisioning_stats = {
            'ready': tenants_qs.filter(provisioning_status=Client.ProvisioningStatus.READY).count(),
            'pending': tenants_qs.filter(provisioning_status=Client.ProvisioningStatus.PENDING).count(),
            'provisioning': tenants_qs.filter(provisioning_status=Client.ProvisioningStatus.PROVISIONING).count(),
            'failed': tenants_qs.filter(provisioning_status=Client.ProvisioningStatus.FAILED).count(),
        }

        # Celery & RabbitMQ status check
        celery_online = False
        try:
            from core.celery import app as celery_app
            insp = celery_app.control.inspect(timeout=0.8)
            ping_result = insp.ping() if insp else None
            celery_online = bool(ping_result)
        except Exception:
            celery_online = False

        return Response({
            "status": "healthy",
            "server_time": timezone.now().isoformat(),
            "tenants": {
                "total": total_tenants,
                "active": active_tenants,
                "on_trial": trial_tenants,
                "provisioning": provisioning_stats,
            },
            "database": {
                "status": "connected",
                "latency_ms": db_latency_ms,
                "total_schemas": total_schemas,
                "engine": "PostgreSQL 16",
            },
            "celery": {
                "status": "online" if celery_online else "offline",
                "broker": "RabbitMQ 3.13",
            }
        }, status=status.HTTP_200_OK)
