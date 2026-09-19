"""
Public (platform) URLConf — used for Host: TENANT_BASE_DOMAIN (e.g. localhost)

Platform Admin login, tenant signup, and tenant listing live here.
The events app is tenant-only and is not mounted on the public schema.
"""
from django.contrib import admin
from django.urls import path, include
from accounts.views import UnifiedLoginView

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/public/accounts/login/', UnifiedLoginView.as_view(), name='unified_login'),
    path('api/public/accounts/', include('accounts.urls')),
    path('api/public/tenants/', include('tenants.urls')),
]
