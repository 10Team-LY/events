from django.urls import path
from .views import BootstrapSyncView, ChangesSyncView

app_name = 'sync'

urlpatterns = [
    path('bootstrap/', BootstrapSyncView.as_view(), name='sync-bootstrap'),
    path('changes/', ChangesSyncView.as_view(), name='sync-changes'),
]

