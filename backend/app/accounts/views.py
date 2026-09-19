from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework_simplejwt.views import TokenObtainPairView

from .models import User
from .permissions import CanManageUsers
from .serializers import (
    UserSerializer,
    UserCreateSerializer,
    UserUpdateSerializer,
    UnifiedLoginSerializer,
    SendOTPSerializer,
    VerifyOTPSerializer,
    CheckAvailabilitySerializer,
    UserDirectorySerializer,
)
from .permissions import CanManageUsers, IsAdmin
from .models import User, OTPVerification
from django.conf import settings
from django.utils import timezone
import random
from rest_framework.views import APIView
from integrations.services.notification_service import NotificationService
from django_tenants.utils import schema_context
from tenants.models import UserDirectory
from tenants.models import Client
from django.db import connection


class UnifiedLoginView(TokenObtainPairView):
    """POST /api/public/accounts/login/  -> {access, refresh, role, user_id, username, tenant_slug}"""
    serializer_class = UnifiedLoginSerializer


class UserViewSet(viewsets.ModelViewSet):
    """
    /api/accounts/users/            GET (list, scoped by role), POST (create)
    /api/accounts/users/{id}/       GET, PUT, PATCH, DELETE
    /api/accounts/users/me/         GET  -> current logged-in user's profile

    Visibility rules:
      - Admin sees: all Organizers + themselves.
      - Organizer sees: themselves + Staff accounts they created.
      - Staff sees: only themselves.
    """
    queryset = User.objects.all().order_by('-date_joined')
    permission_classes = [IsAuthenticated, CanManageUsers]

    def get_serializer_class(self):
        if self.action == 'create':
            return UserCreateSerializer
        if self.action in ('update', 'partial_update'):
            return UserUpdateSerializer
        return UserSerializer

    def get_queryset(self):
        # No cross-tenant filtering needed here: django-tenants has already
        # switched the DB connection to this request's schema, so
        # User.objects.all() only ever sees rows from that one schema.
        user = self.request.user
        if user.is_organizer_role:
            return User.objects.filter(created_by=user) | User.objects.filter(pk=user.pk)
        return User.objects.filter(pk=user.pk)

    def perform_create(self, serializer):
        # Only an Organizer can reach create() (enforced in CanManageUsers),
        # and it's always a Staff account within their own schema.
        user = serializer.save(role=User.Role.STAFF, created_by=self.request.user)

        # Dual-write to UserDirectory in the public schema
        with schema_context('public'):
            tenant = Client.objects.get(schema_name=connection.schema_name)
            UserDirectory.objects.create(
                email=user.email,
                username=user.username,
                role=user.role,
                tenant=tenant
            )

    @action(detail=False, methods=['get'])
    def me(self, request):
        serializer = UserSerializer(request.user)
        return Response(serializer.data, status=status.HTTP_200_OK)


class SendOTPView(APIView):
    authentication_classes = []
    permission_classes = []

    def post(self, request):
        serializer = SendOTPSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        identifier = serializer.validated_data['identifier']
        purpose = serializer.validated_data['purpose']
        
        # Invalidate old OTPs for this identifier + purpose
        OTPVerification.objects.filter(identifier=identifier, purpose=purpose, is_used=False).update(is_used=True)
        
        validity_minutes = getattr(settings, 'OTP_VALIDITY_MINUTES', 10)
        otp_code = ''.join([str(random.randint(0, 9)) for _ in range(6)])
        expires_at = timezone.now() + timezone.timedelta(minutes=validity_minutes)
        
        otp = OTPVerification.objects.create(
            identifier=identifier,
            otp_code=otp_code,
            purpose=purpose,
            expires_at=expires_at,
            max_attempts=getattr(settings, 'OTP_MAX_ATTEMPTS', 5)
        )
        
        # Route to email or SMS
        if '@' in identifier:
            success = NotificationService.send_email_otp(identifier, otp_code, validity_minutes)
        else:
            success = NotificationService.send_sms_otp(identifier, otp_code, validity_minutes)
            
        if success:
            return Response({'success': True, 'message': 'OTP sent successfully', 'expires_at': expires_at})
        else:
            return Response({'success': False, 'message': 'Failed to send OTP'}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


class VerifyOTPView(APIView):
    authentication_classes = []
    permission_classes = []

    def post(self, request):
        serializer = VerifyOTPSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        identifier = serializer.validated_data['identifier']
        otp_code = serializer.validated_data['otp_code']
        purpose = serializer.validated_data['purpose']
        
        otp_record = OTPVerification.objects.filter(identifier=identifier, purpose=purpose).order_by('-created_at').first()
        
        if not otp_record or not otp_record.is_valid():
            return Response({'success': False, 'message': 'Invalid or expired OTP'}, status=status.HTTP_400_BAD_REQUEST)
            
        if otp_record.otp_code != otp_code:
            otp_record.increment_attempts()
            remaining = otp_record.max_attempts - otp_record.attempts
            return Response({'success': False, 'message': 'Incorrect OTP', 'remaining_attempts': remaining}, status=status.HTTP_400_BAD_REQUEST)
            
        otp_record.is_used = True
        otp_record.save(update_fields=['is_used'])
        
        return Response({'success': True, 'valid': True, 'message': 'OTP verified successfully'})


class CheckAvailabilityView(APIView):
    """POST /api/public/accounts/check-availability/"""
    authentication_classes = []
    permission_classes = []

    def post(self, request):
        serializer = CheckAvailabilitySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        identifier = serializer.validated_data['identifier']
        id_type = serializer.validated_data['type']
        
        with schema_context('public'):
            if id_type == 'email':
                exists = UserDirectory.objects.filter(email__iexact=identifier).exists()
            else:
                exists = User.objects.filter(phone_number=identifier).exists()
                if not exists:
                    from tenants.models import Client
                    exists = Client.objects.filter(contact_phone=identifier).exists()
                
        if exists:
            message = "Email is already registered" if id_type == 'email' else "Phone number is already registered"
            return Response({"available": False, "message": message}, status=status.HTTP_200_OK)
            
        return Response({"available": True}, status=status.HTTP_200_OK)


from rest_framework import generics

class GlobalUserListView(generics.ListAPIView):
    """
    GET /api/public/accounts/all-users/
    Admin only: Lists all users across all tenants using the UserDirectory.
    """
    permission_classes = [IsAuthenticated, IsAdmin]
    serializer_class = UserDirectorySerializer
    queryset = UserDirectory.objects.all().order_by('-created_at')
