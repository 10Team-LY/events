from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenRefreshView

from .views import (
    UserViewSet,
    CurrentUserProfileView,
    OnboardingStatusView,
    SendOTPView,
    VerifyOTPView,
    CheckAvailabilityView,
    GlobalUserListView,
)
from .staff_views import StaffViewSet, ChangePasswordView
from .deletion_views import DeleteAccountView

router = DefaultRouter()
router.register('users', UserViewSet, basename='user')
router.register('staff', StaffViewSet, basename='staff')

urlpatterns = [
    path('me/', CurrentUserProfileView.as_view(), name='current_user_profile'),
    path('change-password/', ChangePasswordView.as_view(), name='change_password'),
    path('delete-account/', DeleteAccountView.as_view(), name='delete_account'),
    path('onboarding-status/', OnboardingStatusView.as_view(), name='onboarding_status'),
    path('login/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('otp/send/', SendOTPView.as_view(), name='send_otp'),
    path('otp/verify/', VerifyOTPView.as_view(), name='verify_otp'),
    path('check-availability/', CheckAvailabilityView.as_view(), name='check_availability'),
    path('all-users/', GlobalUserListView.as_view(), name='all_users'),
    path('', include(router.urls)),
]
