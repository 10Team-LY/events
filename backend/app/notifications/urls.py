from django.urls import path
from .views import (
    NotificationListView,
    NotificationSummaryView,
    MarkSeenView,
    MarkReadView,
    MarkAllReadView,
    DeviceRegistrationView,
    DeviceUnregisterView,
    NotificationPreferenceView,
    TestSendNotificationView,
)

urlpatterns = [
    path('', NotificationListView.as_view(), name='notification-list'),
    path('summary/', NotificationSummaryView.as_view(), name='notification-summary'),
    path('mark-seen/', MarkSeenView.as_view(), name='notification-mark-seen'),
    path('mark-read/', MarkReadView.as_view(), name='notification-mark-read'),
    path('mark-all-read/', MarkAllReadView.as_view(), name='notification-mark-all-read'),
    path('devices/', DeviceRegistrationView.as_view(), name='device-register'),
    path('devices/unregister/', DeviceUnregisterView.as_view(), name='device-unregister'),
    path('preferences/', NotificationPreferenceView.as_view(), name='preferences'),
    path('test-send/', TestSendNotificationView.as_view(), name='test-send'),
]
