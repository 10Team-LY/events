from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import Dict, Optional, Any


@dataclass
class PushMessage:
    """
    Standardized outgoing push notification message DTO.
    Provider-agnostic; all provider-specific formatting happens in the adapter.
    """
    device_token: str
    title: Optional[str] = None
    body: Optional[str] = None
    data: Dict[str, str] = field(default_factory=dict)
    priority: str = 'high'  # 'high' or 'normal'
    ttl_seconds: int = 86400  # Default 24 hours
    collapse_key: Optional[str] = None
    locale: str = 'ar'
    channel_id: str = 'guestflow_high_importance'

    def __post_init__(self):
        # Strict enforcement: all data values must be strings
        if self.data:
            self.data = {str(k): str(v) for k, v in self.data.items() if v is not None}


@dataclass
class SendResult:
    """
    Outcome of an individual push delivery attempt.
    """
    success: bool
    provider_message_id: Optional[str] = None
    error_code: Optional[str] = None
    error_message: Optional[str] = None
    is_transient: bool = False
    should_deactivate_token: bool = False
    retry_after_seconds: Optional[int] = None


class PushProvider(ABC):
    """
    Abstract Port for push delivery conforming to Hexagonal Architecture.
    Domain and Celery tasks depend exclusively on this port.
    """

    @abstractmethod
    def send(self, message: PushMessage) -> SendResult:
        """
        Deliver a single push notification to a device token.
        Returns SendResult classifying success or transient/permanent error.
        """
        pass
