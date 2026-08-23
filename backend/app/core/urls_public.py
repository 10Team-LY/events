"""
Public (platform) URLConf — used for Host: TENANT_BASE_DOMAIN (e.g. localhost)

Platform Admin login, tenant signup, and tenant listing live here.
The events app is tenant-only and is not mounted on the public schema.
"""
from django.contrib import admin
from django.urls import path, include

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/accounts/', include('accounts.urls')),
    path('api/tenants/', include('tenants.urls')),
]
