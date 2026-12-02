import logging
import re
import uuid
from typing import Dict, List

from integrations.adapters.whatsapp_cloud.webhook_parser import (
    mask_phone,
    parse_meta_webhook_payload,
    verify_hmac_sha256_signature,
)
from integrations.contracts import (
    IncomingWebhookEvent,
    MediaUploadResult,
    MessageSendResult,
    MessagingProvider,
    SessionMediaRequest,
    SessionTextRequest,
    TemplateMessageRequest,
    TenantMessagingConfig,
)

logger = logging.getLogger('events')

_E164_RE = re.compile(r'^\+\d{7,15}$')


class PlaceholderWhatsAppAdapter(MessagingProvider):
    """
    Deterministic, zero-network placeholder adapter for WhatsApp invitations.
    Used safely until real Meta WhatsApp Cloud API or WAAPI credentials are assigned.
    Validates E.164 recipient numbers, records realistic provider IDs, and mirrors
    Meta Cloud webhook verification/parsing contracts.
    """

    provider_name = 'placeholder_whatsapp'
    is_placeholder = True

    @staticmethod
    def _validate_phone(phone: str) -> bool:
        cleaned = (phone or '').strip().replace(' ', '').replace('-', '')
        return bool(_E164_RE.match(cleaned))

    def upload_media(
        self,
        media_bytes: bytes,
        mime_type: str,
        filename: str,
        *,
        config: TenantMessagingConfig,
    ) -> MediaUploadResult:
        media_id = f'placeholder_media_{uuid.uuid4().hex[:16]}'
        logger.info(
            '[WA_PLACEHOLDER_UPLOAD] filename=%s mime=%s bytes=%d media_id=%s',
            filename,
            mime_type,
            len(media_bytes or b''),
            media_id,
        )
        return MediaUploadResult(
            success=True,
            provider_name=self.provider_name,
            media_id=media_id,
            raw_metadata={'placeholder': True, 'filename': filename, 'bytes': len(media_bytes or b'')},
        )

    def send_template_message(
        self,
        request: TemplateMessageRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        if not self._validate_phone(request.recipient_phone):
            return MessageSendResult(
                success=False,
                provider_name=self.provider_name,
                status='failed',
                transient_failure=False,
                error_code='invalid_phone',
                error_message='Recipient phone must be in valid E.164 format.',
            )

        wamid = f'wamid.placeholder.{uuid.uuid4().hex[:16]}'
        logger.info(
            '[WA_PLACEHOLDER_TEMPLATE] to=%s template=%s lang=%s wamid=%s',
            mask_phone(request.recipient_phone),
            request.template_name,
            request.language_code,
            wamid,
        )
        return MessageSendResult(
            success=True,
            provider_name=self.provider_name,
            provider_message_id=wamid,
            status='accepted',
            raw_metadata={
                'placeholder': True,
                'template_name': request.template_name,
                'language_code': request.language_code,
                'accept_payload': request.accept_button_payload,
                'decline_payload': request.decline_button_payload,
            },
        )

    def send_session_media_message(
        self,
        request: SessionMediaRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        if not self._validate_phone(request.recipient_phone):
            return MessageSendResult(
                success=False,
                provider_name=self.provider_name,
                status='failed',
                transient_failure=False,
                error_code='invalid_phone',
                error_message='Recipient phone must be in valid E.164 format.',
            )

        wamid = f'wamid.placeholder.qr.{uuid.uuid4().hex[:14]}'
        logger.info(
            '[WA_PLACEHOLDER_SESSION_MEDIA] to=%s media_id=%s wamid=%s',
            mask_phone(request.recipient_phone),
            request.media_id,
            wamid,
        )
        return MessageSendResult(
            success=True,
            provider_name=self.provider_name,
            provider_message_id=wamid,
            status='accepted',
            raw_metadata={'placeholder': True, 'media_id': request.media_id, 'filename': request.filename},
        )

    def send_session_text_message(
        self,
        request: SessionTextRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        if not self._validate_phone(request.recipient_phone):
            return MessageSendResult(
                success=False,
                provider_name=self.provider_name,
                status='failed',
                transient_failure=False,
                error_code='invalid_phone',
                error_message='Recipient phone must be in valid E.164 format.',
            )

        wamid = f'wamid.placeholder.txt.{uuid.uuid4().hex[:14]}'
        logger.info('[WA_PLACEHOLDER_SESSION_TEXT] to=%s wamid=%s', mask_phone(request.recipient_phone), wamid)
        return MessageSendResult(
            success=True,
            provider_name=self.provider_name,
            provider_message_id=wamid,
            status='accepted',
            raw_metadata={'placeholder': True},
        )

    def verify_webhook(
        self,
        headers: Dict[str, str],
        raw_body: bytes,
        *,
        config: TenantMessagingConfig,
    ) -> bool:
        if (config.webhook_secret or '').strip():
            return verify_hmac_sha256_signature(headers, raw_body, config.webhook_secret.strip())
        # Placeholder mode with no webhook secret configured permits local sandbox payloads
        return True

    def parse_webhook(self, payload: Dict) -> List[IncomingWebhookEvent]:
        return parse_meta_webhook_payload(payload)
