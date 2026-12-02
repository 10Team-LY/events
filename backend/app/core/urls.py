"""
Tenant (organizer) URLConf — used for Host: <schema>.<TENANT_BASE_DOMAIN>

Events, organizer/staff login, and gate check-in live here.
Platform tenant-registration APIs are NOT available on tenant hosts.
"""
from django.contrib import admin
from django.urls import path, include

from events.views import GeoSearchView

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/accounts/', include('accounts.urls')),
    path('api/events/', include('events.urls')),
    path('api/guests/', include('guests.urls')),
    path('api/sync/', include('sync.urls')),
    path('api/notifications/', include('notifications.urls')),
    path('api/invitations/', include('invitations.urls')),
    path('api/geo/search/', GeoSearchView.as_view(), name='geo-search'),
]
