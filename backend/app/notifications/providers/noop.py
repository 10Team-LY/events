import logging
import uuid
from typing import List, Dict, Any
from notifications.types import NotificationTypeSpec
from .base import NotificationProvider, MulticastResult
from .push_base import PushProvider, PushMessage, SendResult

logger = logging.getLogger('notifications.noop')


class NoopNotificationProvider(NotificationProvider):
    """
    Legacy No-op provider used when FCM is disabled or credentials are missing.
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


class NoopPushProvider(PushProvider):
    """
    No-op PushProvider implementation conforming to PushProvider Port.
    """

    def __init__(self):
        logger.warning(
            "[NOOP_PUSH_PROVIDER_ACTIVE] PushProvider running in NOOP mode. "
            "Real pushes will not be dispatched to external push gateways."
        )

    def send(self, message: PushMessage) -> SendResult:
        logger.info(
            "[PUSH_NOOP_SENT] Token=%s... Title=%s (No network call)",
            message.device_token[:16] if message.device_token else 'none',
            message.title,
        )
        return SendResult(
            success=True,
            provider_message_id=f"noop_{uuid.uuid4().hex[:16]}",
        )
