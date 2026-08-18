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
    CustomTokenObtainPairSerializer,
)


class CustomTokenObtainPairView(TokenObtainPairView):
    """POST /api/accounts/login/  -> {access, refresh, role, user_id, username}"""
    serializer_class = CustomTokenObtainPairSerializer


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
        serializer.save(role=User.Role.STAFF, created_by=self.request.user)

    @action(detail=False, methods=['get'])
    def me(self, request):
        serializer = UserSerializer(request.user)
        return Response(serializer.data, status=status.HTTP_200_OK)