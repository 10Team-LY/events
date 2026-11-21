from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import List, Dict, Any
from notifications.types import NotificationTypeSpec


@dataclass
class MulticastResult:
    success_count: int = 0
    failure_count: int = 0
    unregistered_tokens: List[str] = field(default_factory=list)
    transient_error_tokens: List[str] = field(default_factory=list)


class NotificationProvider(ABC):
    """
    Abstract Port for Notification Delivery (Hexagonal Architecture).
    Allows interchangeable notification backends (FCM, NoOp, Mock).
    """

    @abstractmethod
    def send_multicast(
        self,
        tokens: List[str],
        spec: NotificationTypeSpec,
        params: Dict[str, Any],
        locale: str = 'ar',
    ) -> MulticastResult:
        """
        Deliver notification to a batch of device tokens.
        Tokens reported as unregistered / invalid must be returned in
        MulticastResult.unregistered_tokens for database cleanup.
        """
        pass
