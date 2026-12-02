from abc import ABC, abstractmethod
from typing import Dict, List

from .messaging_dtos import (
    IncomingWebhookEvent,
    MediaUploadResult,
    MessageSendResult,
    SessionMediaRequest,
    SessionTextRequest,
    TemplateMessageRequest,
    TenantMessagingConfig,
)


class MessagingProvider(ABC):
    """
    Application-owned Hexagonal Port for WhatsApp / Messaging providers.
    Implemented by PlaceholderWhatsAppAdapter, WhatsAppCloudAPIAdapter,
    and future adapters (e.g. WAAPI) without altering business logic.
    """

    provider_name: str = 'unknown'
    is_placeholder: bool = False

    @abstractmethod
    def upload_media(
        self,
        media_bytes: bytes,
        mime_type: str,
        filename: str,
        *,
        config: TenantMessagingConfig,
    ) -> MediaUploadResult:
        """Uploads binary media (e.g. PNG invitation card) and returns provider media ID."""

    @abstractmethod
    def send_template_message(
        self,
        request: TemplateMessageRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        """Sends an approved template message with optional quick-reply RSVP buttons."""

    @abstractmethod
    def send_session_media_message(
        self,
        request: SessionMediaRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        """Sends a 24h session media message (e.g. personalized QR card PNG + caption)."""

    @abstractmethod
    def send_session_text_message(
        self,
        request: SessionTextRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        """Sends a 24h session plain text message (e.g. fallback directions/confirmation)."""

    @abstractmethod
    def verify_webhook(
        self,
        headers: Dict[str, str],
        raw_body: bytes,
        *,
        config: TenantMessagingConfig,
    ) -> bool:
        """Verifies incoming webhook authenticity before payload ingestion."""

    @abstractmethod
    def parse_webhook(self, payload: Dict) -> List[IncomingWebhookEvent]:
        """Translates provider-specific webhook JSON into standardized DTO events."""
