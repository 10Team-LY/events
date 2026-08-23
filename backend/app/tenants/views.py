from rest_framework import generics, permissions, status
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
        return Client.objects.exclude(schema_name='public').order_by('-created_on')