from django.urls import path
from .views import (
    DeviceRegistrationView,
    DeviceUnregisterView,
    MarkReadView,
    MarkAllReadView,
    NotificationPreferenceView,
    TestSendNotificationView,
)

urlpatterns = [
    path('devices/', DeviceRegistrationView.as_view(), name='device-register'),
    path('devices/unregister/', DeviceUnregisterView.as_view(), name='device-unregister'),
    path('mark-read/', MarkReadView.as_view(), name='mark-read'),
    path('mark-all-read/', MarkAllReadView.as_view(), name='mark-all-read'),
    path('preferences/', NotificationPreferenceView.as_view(), name='preferences'),
    path('test-send/', TestSendNotificationView.as_view(), name='test-send'),
]
