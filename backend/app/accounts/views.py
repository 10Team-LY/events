from rest_framework import viewsets, status, generics
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework_simplejwt.views import TokenObtainPairView
from django.db.models import Q
from .models import User, OTPVerification
from .permissions import CanManageUsers, IsAdmin
from .serializers import (
    UserSerializer,
    UserCreateSerializer,
    UserUpdateSerializer,
    UnifiedLoginSerializer,
    CurrentUserProfileSerializer,
    SendOTPSerializer,
    VerifyOTPSerializer,
    CheckAvailabilitySerializer,
    UserDirectorySerializer,
)
from django.conf import settings
from django.utils import timezone
import random
from rest_framework.views import APIView
from integrations.services.notification_service import NotificationService
from django_tenants.utils import schema_context
from tenants.models import UserDirectory, Client
from django.db import connection


class UnifiedLoginView(TokenObtainPairView):
    """POST /api/public/accounts/login/  -> {access, refresh, role, permissions, tenant_slug, user_id, username}"""
    serializer_class = UnifiedLoginSerializer


class CurrentUserProfileView(APIView):
    """
    GET /api/accounts/me/
    GET /api/public/accounts/me/

    Provides refreshed permission and role data when tokens are refreshed
    or when permissions change during a session.
    Authentication: Bearer <access_token> (tenant-scoped)
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        serializer = CurrentUserProfileSerializer(request.user, context={'request': request})
        return Response(serializer.data, status=status.HTTP_200_OK)

    def patch(self, request):
        full_name = request.data.get('full_name')
        if full_name is not None and isinstance(full_name, str):
            request.user.full_name = full_name.strip()
            request.user.save()
        serializer = CurrentUserProfileSerializer(request.user, context={'request': request})
        return Response(serializer.data, status=status.HTTP_200_OK)


class OnboardingStatusView(APIView):
    """
    GET /api/accounts/onboarding-status/

    Computes onboarding checklist status for the active tenant.
    Never forces onboarding for gate staff accounts.
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user

        # Gate staff never see onboarding
        if user.is_staff_role:
            return Response({
                "needs_onboarding": False,
                "venues_count": 0,
                "events_count": 0,
                "guests_count": 0,
                "staff_count": 0,
                "next_step": "done",
            }, status=status.HTTP_200_OK)

        from events.models import Venue, Event, Guest

        venues_count = Venue.objects.count()
        if user.is_organizer_role:
            events_count = Event.objects.filter(organizer=user).count()
            guests_count = Guest.objects.filter(event__organizer=user).count()
        else:
            events_count = Event.objects.count()
            guests_count = Guest.objects.count()

        staff_count = User.objects.filter(role=User.Role.STAFF).count()

        # Step 1 (Venue) is mandatory. Once a venue exists, onboarding is no longer forced.
        needs_onboarding = (venues_count == 0)

        if venues_count == 0:
            next_step = "venue"
        elif events_count == 0:
            next_step = "event"
        elif guests_count == 0:
            next_step = "guests"
        elif staff_count == 0:
            next_step = "staff"
        else:
            next_step = "done"

        return Response({
            "needs_onboarding": needs_onboarding,
            "venues_count": venues_count,
            "events_count": events_count,
            "guests_count": guests_count,
            "staff_count": staff_count,
            "next_step": next_step,
        }, status=status.HTTP_200_OK)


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
        user = self.request.user

        # Admin: see all users and their own account
        if user.is_admin_role:
            return User.objects.all().order_by('-date_joined')

        # Organizer: see themselves and Staff accounts they created
        if user.is_organizer_role:
            return User.objects.filter(
                Q(created_by=user) | Q(pk=user.pk)
            ).order_by('-date_joined')

        # Staff: see only themselves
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
        serializer = CurrentUserProfileSerializer(request.user, context={'request': request})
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
            from tenants.models import Client, UserDirectory
            if id_type == 'email':
                clean_email = identifier.strip().lower()
                exists = (
                    UserDirectory.objects.filter(role__in=['organizer', 'owner', 'admin'], email__iexact=clean_email).exists() or
                    Client.objects.filter(contact_email__iexact=clean_email).exists()
                )
            else:
                from events.text_utils import normalize_phone_number
                norm_phone = normalize_phone_number(identifier) or identifier.strip()
                exists = (
                    UserDirectory.objects.filter(role__in=['organizer', 'owner', 'admin'], phone_number=norm_phone).exists() or
                    Client.objects.filter(contact_phone=norm_phone).exists()
                )
                
        if exists:
            message = "Email is already registered" if id_type == 'email' else "Phone number is already registered"
            return Response({"available": False, "message": message}, status=status.HTTP_200_OK)
            
        return Response({"available": True}, status=status.HTTP_200_OK)


class GlobalUserListView(generics.ListAPIView):
    """
    GET /api/public/accounts/all-users/
    Admin only: Lists all users across all tenants using the UserDirectory.
    """
    permission_classes = [IsAuthenticated, IsAdmin]
    serializer_class = UserDirectorySerializer
    queryset = UserDirectory.objects.all().order_by('-created_at')
