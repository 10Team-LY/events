import logging
from django.conf import settings
from .base import NotificationProvider, MulticastResult
from .noop import NoopNotificationProvider
from .fcm import FCMNotificationProvider

logger = logging.getLogger('notifications.providers')


def get_notification_provider() -> NotificationProvider:
    """
    Factory resolving active notification provider.
    Returns FCMNotificationProvider if FCM_ENABLED=True, otherwise NoopNotificationProvider.
    """
    if getattr(settings, 'FCM_ENABLED', False):
        return FCMNotificationProvider()
    logger.warning("[PROVIDER_FACTORY] FCM_ENABLED is False or unset. Defaulting to NoopNotificationProvider.")
    return NoopNotificationProvider()


__all__ = [
    'NotificationProvider',
    'MulticastResult',
    'NoopNotificationProvider',
    'FCMNotificationProvider',
    'get_notification_provider',
]
