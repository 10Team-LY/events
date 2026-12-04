"""
Public (platform) URLConf — used for Host: TENANT_BASE_DOMAIN (e.g. localhost)

Platform Admin login, tenant signup, and tenant listing live here.
The events app is tenant-only and is not mounted on the public schema.
"""
from django.contrib import admin
from django.urls import path, re_path, include
from accounts.views import UnifiedLoginView, CurrentUserProfileView
from accounts.google_views import GoogleLoginView
from accounts.deletion_views import CancelAccountDeletionView
from invitations.views import WhatsAppPublicWebhookView

urlpatterns = [
    path('admin/', admin.site.urls),
    re_path(r'^api/public/accounts/google-login/?$', GoogleLoginView.as_view(), name='google_login'),
    re_path(r'^api/public/accounts/cancel-deletion/?$', CancelAccountDeletionView.as_view(), name='cancel_account_deletion'),
    re_path(r'^api/public/accounts/login/?$', UnifiedLoginView.as_view(), name='unified_login'),
    re_path(r'^api/public/accounts/?', include('accounts.urls')),
    re_path(r'^api/accounts/me/?$', CurrentUserProfileView.as_view(), name='public_accounts_me'),
    re_path(r'^api/public/tenants/?', include('tenants.urls')),
    re_path(r'^api/public/admin/?', include('tenants.admin_urls')),
    re_path(r'^api/public/webhooks/whatsapp/?$', WhatsAppPublicWebhookView.as_view(), name='whatsapp-public-webhook'),
]


