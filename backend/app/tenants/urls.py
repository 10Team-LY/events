from django.urls import path, re_path

from .views import (
    TenantRegisterView,
    TenantStatusView,
    TenantListView,
    TenantDetailManageView,
    SystemMonitoringView,
)

urlpatterns = [
    re_path(r'^register/?$', TenantRegisterView.as_view(), name='tenant-register'),
    re_path(r'^status/(?P<schema_name>[^/]+)/?$', TenantStatusView.as_view(), name='tenant-status'),
    re_path(r'^monitoring/?$', SystemMonitoringView.as_view(), name='tenant-monitoring'),
    re_path(r'^(?P<slug>[0-9a-fA-F-]{36})/?$', TenantDetailManageView.as_view(), name='tenant-detail-manage'),
    re_path(r'^/?$', TenantListView.as_view(), name='tenant-list'),
]

