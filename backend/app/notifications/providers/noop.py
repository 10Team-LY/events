import logging
from typing import List, Dict, Any
from notifications.types import NotificationTypeSpec
from .base import NotificationProvider, MulticastResult

logger = logging.getLogger('notifications.noop')


class NoopNotificationProvider(NotificationProvider):
    """
    No-op provider used when FCM is disabled or credentials are missing.
    Allows local development, CI pipelines, and unit tests to execute cleanly without Firebase.
    """

    def __init__(self):
        logger.warning(
            "[NOOP_PROVIDER_ACTIVE] Notification provider is running in NOOP mode. "
            "Pushes will NOT reach real devices. Set FCM_ENABLED=true and mount service account credentials to enable FCM."
        )

    def send_multicast(
        self,
        tokens: List[str],
        spec: NotificationTypeSpec,
        params: Dict[str, Any],
        locale: str = 'ar',
    ) -> MulticastResult:
        logger.warning(
            "[NOOP_NOTIFY] Type: %s, Data-only: %s, Tokens: %d, Params: %s (No real push sent)",
            spec.name,
            spec.is_data_only,
            len(tokens),
            params,
        )
        return MulticastResult(
            success_count=len(tokens),
            failure_count=0,
            unregistered_tokens=[],
            transient_error_tokens=[],
        )
