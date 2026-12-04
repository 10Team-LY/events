import logging
import re
from django.conf import settings
from django.db import connection
from django_tenants.utils import schema_context
from rest_framework import status, exceptions
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken

from tenants.models import Client, Domain, UserDirectory
from .models import User
from .google_auth_service import GoogleAuthService
from .permissions_service import RolePermissionsService
from .serializers import UnifiedLoginSerializer

logger = logging.getLogger('accounts')


class GoogleLoginView(APIView):
    """
    POST /api/public/accounts/google-login/

    Public endpoint for Google OAuth 2.0 Sign-In.
    Strictly restricted to Organizers / Owners (Staff must use password/phone).
    If the organizer does not exist, an Organizer workspace/tenant is automatically provisioned.
    """
    authentication_classes = []
    permission_classes = []

    def post(self, request):
        id_token_str = request.data.get('id_token')
        if not id_token_str:
            return Response(
                {'detail': 'معرف Google مطلوب (id_token is required).'},
                status=status.HTTP_400_BAD_REQUEST
            )

        try:
            google_info = GoogleAuthService.verify_id_token(id_token_str)
        except exceptions.AuthenticationFailed as e:
            return Response({'detail': str(e)}, status=status.HTTP_401_UNAUTHORIZED)
        except Exception as e:
            logger.exception("Unexpected error verifying Google ID token: %s", e)
            return Response({'detail': 'حدث خطأ أثناء التحقق من حساب Google.'}, status=status.HTTP_400_BAD_REQUEST)

        email = google_info['email']


        # 1. Search for existing account across schemas via UserDirectory in public schema
        with schema_context('public'):
            candidates = list(UserDirectory.objects.filter(email__iexact=email))

        # 2. Check Role Restriction: Google Sign-In is for Organizers/Owners ONLY
        if candidates:
            organizer_candidate = None
            for cand in candidates:
                norm_role = RolePermissionsService.normalize_role(cand.role)
                if norm_role in ('owner', 'organizer', 'admin') or cand.role in ('owner', 'organizer', 'admin'):
                    organizer_candidate = cand
                    break

            if not organizer_candidate:
                # User exists but strictly as staff
                return Response(
                    {
                        'detail': 'تسجيل الدخول عبر Google متاح للمنظمين فقط. يرجى تسجيل الدخول برقم الهاتف وكلمة المرور.',
                        'code': 'organizer_only'
                    },
                    status=status.HTTP_403_FORBIDDEN
                )

            # Authenticate existing Organizer
            user_dir = organizer_candidate
            if user_dir.tenant and user_dir.tenant.deletion_requested_at is not None:
                return Response(
                    {
                        'code': 'account_deletion_pending',
                        'scheduled_for': (
                            user_dir.tenant.deletion_scheduled_for.isoformat()
                            if user_dir.tenant.deletion_scheduled_for
                            else None
                        ),
                        'detail': 'Your account is scheduled for deletion.',
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )
            schema_name = user_dir.tenant.schema_name if user_dir.tenant else 'public'

            with schema_context(schema_name):
                user = User.objects.filter(email__iexact=email).first()
                if not user and user_dir.username:
                    user = User.objects.filter(username__iexact=user_dir.username).first()

                if not user or not user.is_active:
                    return Response(
                        {'detail': 'الحساب غير مفعّل أو تم إيقافه.'},
                        status=status.HTTP_401_UNAUTHORIZED
                    )

                # Single active session: bump token_version to revoke previous sessions
                user.token_version = (getattr(user, 'token_version', 1) or 1) + 1
                update_fields = ['token_version']

                # Update name if empty
                if not getattr(user, 'full_name', '').strip() and google_info.get('full_name'):
                    user.full_name = google_info['full_name']
                    update_fields.append('full_name')

                user.save(update_fields=update_fields)

                return self._generate_auth_response(user, user_dir, connection.schema_name, is_new_user=False)

        # 3. New User: Provision a new Organizer tenant schema and user atomically
        return self._provision_new_organizer(google_info)

    def _provision_new_organizer(self, google_info: dict) -> Response:
        base_domain = getattr(settings, 'TENANT_BASE_DOMAIN', 'localhost')
        first_name = google_info['first_name']
        last_name = google_info['last_name']
        email = google_info['email']

        with schema_context('public'):
            client = Client(
                first_name=first_name,
                last_name=last_name,
                contact_email=email,
                contact_phone='',
                on_trial=True,
                is_active=True,
                provisioning_status=Client.ProvisioningStatus.READY,
            )
            client.save()

            # Create the tenant schema directly
            client.create_schema(check_if_exists=True, verbosity=0)

            Domain.objects.get_or_create(
                domain=f"{client.schema_name}.{base_domain}",
                defaults={'tenant': client, 'is_primary': True},
            )

            user_dir = UserDirectory.objects.create(
                email=email,
                username=email,
                role=User.Role.ORGANIZER,
                tenant=client,
            )

        schema_name = client.schema_name

        with schema_context(schema_name):
            user = User.objects.create(
                username=email,
                email=email,
                first_name=first_name,
                last_name=last_name,
                full_name=google_info['full_name'],
                role=User.Role.ORGANIZER,
                is_active=True,
            )
            user.set_unusable_password()
            user.save()

            return self._generate_auth_response(user, user_dir, schema_name, is_new_user=True)

    def _generate_auth_response(self, user: User, user_dir: UserDirectory, schema_name: str, is_new_user: bool = False) -> Response:
        refresh = UnifiedLoginSerializer.get_token(user)

        clean_full_name = getattr(user, 'full_name', '').strip() or f"{user.first_name} {user.last_name}".strip()
        if not clean_full_name or bool(re.match(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}', clean_full_name)):
            clean_full_name = 'المنظم'

        tenant_display_name = ''
        tenant_slug = None
        if user_dir and user_dir.tenant:
            tenant_slug = str(user_dir.tenant.slug)
            tenant_display_name = getattr(user_dir.tenant, 'name', '') or ''
            if not tenant_display_name or bool(re.match(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}', str(tenant_display_name))):
                tenant_display_name = f"مساحة عمل {clean_full_name}"

        payload = {
            'refresh': str(refresh),
            'access': str(refresh.access_token),
            'role': RolePermissionsService.normalize_role(user.role),
            'permissions': RolePermissionsService.get_user_permissions(user),
            'user_id': user.id,
            'username': user.username,
            'full_name': clean_full_name,
            'schema_name': schema_name,
            'tenant_slug': tenant_slug,
            'tenant_name': tenant_display_name,
            'must_change_password': False,
            'is_new_user': is_new_user,
            'has_usable_password': user.has_usable_password(),
            'deletion_grace_days': max(0, int(getattr(settings, 'ACCOUNT_DELETION_GRACE_DAYS', 7))),
        }

        return Response(payload, status=status.HTTP_200_OK)
