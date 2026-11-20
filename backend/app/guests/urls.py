from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    GuestViewSet,
    GuestGroupViewSet,
    BulkCreateGuestsView,
    ExportGuestsView,
)

from events.views import BulkActionGuestsView

router = DefaultRouter()
router.register('guests', GuestViewSet, basename='directory-guest')
router.register('groups', GuestGroupViewSet, basename='guest-group')

urlpatterns = [
    path('', include(router.urls)),
    path('bulk-create/', BulkCreateGuestsView.as_view(), name='guest-bulk-create'),
    path('bulk-action/', BulkActionGuestsView.as_view(), name='guest-bulk-action'),
    path('export/', ExportGuestsView.as_view(), name='guest-export'),
]

