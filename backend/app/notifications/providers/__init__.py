import logging
from django.conf import settings
from .base import NotificationProvider, MulticastResult
from .noop import NoopNotificationProvider, NoopPushProvider
from .fcm import FCMNotificationProvider
from .push_base import PushProvider, PushMessage, SendResult
from .fcm_http_v1 import FcmHttpV1Provider

logger = logging.getLogger('notifications.providers')


def get_notification_provider() -> NotificationProvider:
    """
    Factory resolving active multicast notification provider (legacy).
    """
    if getattr(settings, 'FCM_ENABLED', False):
        return FCMNotificationProvider()
    logger.warning("[PROVIDER_FACTORY] FCM_ENABLED is False or unset. Defaulting to NoopNotificationProvider.")
    return NoopNotificationProvider()


def get_push_provider() -> PushProvider:
    """
    Factory resolving active individual PushProvider port conforming to Hexagonal Architecture.
    Returns FcmHttpV1Provider when FCM_ENABLED=True, otherwise NoopPushProvider.
    """
    if getattr(settings, 'FCM_ENABLED', False):
        return FcmHttpV1Provider()
    logger.warning("[PUSH_PROVIDER_FACTORY] FCM_ENABLED is False or unset. Defaulting to NoopPushProvider.")
    return NoopPushProvider()


__all__ = [
    'NotificationProvider',
    'MulticastResult',
    'NoopNotificationProvider',
    'FCMNotificationProvider',
    'get_notification_provider',
    'PushProvider',
    'PushMessage',
    'SendResult',
    'FcmHttpV1Provider',
    'NoopPushProvider',
    'get_push_provider',
]
