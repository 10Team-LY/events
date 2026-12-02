from dataclasses import dataclass, field
from datetime import datetime
from enum import Enum
from typing import Any, Dict, List, Optional


class MessageKind(str, Enum):
    RSVP_TEMPLATE = 'rsvp_template'
    QR_SESSION_CARD = 'qr_session_card'
    SESSION_TEXT = 'session_text'


@dataclass(frozen=True)
class TenantMessagingConfig:
    """Provider-independent messaging configuration resolved per tenant/settings."""

    provider_type: str = 'placeholder'
    phone_number_id: str = ''
    waba_id: str = ''
    access_token: str = ''
    webhook_secret: str = ''
    verify_token: str = ''
    graph_version: str = 'v21.0'
    template_name: str = 'marasam_invitation_rsvp'
    template_lang: str = 'ar'
    session_window_hours: int = 24
    allow_placeholder_fallback: bool = True
    extra_config: Dict[str, Any] = field(default_factory=dict)

    @property
    def has_cloud_credentials(self) -> bool:
        return bool((self.phone_number_id or '').strip() and (self.access_token or '').strip())


@dataclass(frozen=True)
class TemplateMessageRequest:
    recipient_phone: str
    template_name: str
    language_code: str = 'ar'
    header_media_id: str = ''
    header_media_url: str = ''
    body_parameters: List[str] = field(default_factory=list)
    accept_button_payload: str = ''
    decline_button_payload: str = ''
    body_text_preview: str = ''
    idempotency_key: str = ''
    correlation_id: str = ''


@dataclass(frozen=True)
class SessionMediaRequest:
    recipient_phone: str
    media_id: str = ''
    media_url: str = ''
    caption: str = ''
    filename: str = 'invitation_qr.png'
    idempotency_key: str = ''
    correlation_id: str = ''


@dataclass(frozen=True)
class SessionTextRequest:
    recipient_phone: str
    text: str
    idempotency_key: str = ''
    correlation_id: str = ''


@dataclass(frozen=True)
class MediaUploadResult:
    success: bool
    provider_name: str
    media_id: str = ''
    transient_failure: bool = False
    error_code: str = ''
    error_message: str = ''
    raw_metadata: Dict[str, Any] = field(default_factory=dict)


@dataclass(frozen=True)
class MessageSendResult:
    success: bool
    provider_name: str
    provider_message_id: str = ''
    status: str = 'accepted'
    transient_failure: bool = False
    error_code: str = ''
    error_message: str = ''
    raw_metadata: Dict[str, Any] = field(default_factory=dict)


@dataclass(frozen=True)
class IncomingWebhookEvent:
    """Standardized provider-agnostic webhook event DTO."""

    event_type: str  # 'rsvp_reply' | 'delivery_status' | 'opt_out' | 'account_update' | 'text'
    provider_event_id: str
    provider_message_id: str = ''
    context_message_id: str = ''
    phone_number_id: str = ''
    sender_phone: str = ''
    action: str = ''  # 'confirm' | 'decline' | 'opt_out' | ''
    button_payload: str = ''
    rsvp_token: str = ''
    delivery_status: str = ''  # 'sent' | 'delivered' | 'read' | 'failed' | ''
    quality_rating: str = ''  # 'GREEN' | 'YELLOW' | 'RED' | ''
    messaging_tier: str = ''
    error_code: str = ''
    error_message: str = ''
    timestamp: Optional[datetime] = None
    raw_payload: Dict[str, Any] = field(default_factory=dict)
