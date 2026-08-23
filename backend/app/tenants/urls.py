from django.urls import path

from .views import TenantRegisterView, TenantStatusView, TenantListView

urlpatterns = [
    path('register/', TenantRegisterView.as_view(), name='tenant-register'),
    path('status/<str:schema_name>/', TenantStatusView.as_view(), name='tenant-status'),
    path('', TenantListView.as_view(), name='tenant-list'),
]