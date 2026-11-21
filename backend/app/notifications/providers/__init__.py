from django.conf import settings
from .base import NotificationProvider, MulticastResult
from .noop import NoopNotificationProvider
from .fcm import FCMNotificationProvider


def get_notification_provider() -> NotificationProvider:
    """
    Factory resolving active notification provider.
    Returns FCMNotificationProvider if FCM_ENABLED=True, otherwise NoopNotificationProvider.
    """
    if getattr(settings, 'FCM_ENABLED', False):
        return FCMNotificationProvider()
    return NoopNotificationProvider()


__all__ = [
    'NotificationProvider',
    'MulticastResult',
    'NoopNotificationProvider',
    'FCMNotificationProvider',
    'get_notification_provider',
]
