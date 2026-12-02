import logging
from typing import Dict, List, Optional

import requests

from integrations.contracts import (
    IncomingWebhookEvent,
    MediaUploadResult,
    MessageSendResult,
    MessagingConfigurationError,
    MessagingProvider,
    SessionMediaRequest,
    SessionTextRequest,
    TemplateMessageRequest,
    TenantMessagingConfig,
)
from .webhook_parser import (
    mask_phone,
    parse_meta_webhook_payload,
    verify_hmac_sha256_signature,
)

logger = logging.getLogger('events')

_TRANSIENT_STATUS_CODES = {408, 425, 429, 500, 502, 503, 504}


class WhatsAppCloudAPIAdapter(MessagingProvider):
    """
    Meta WhatsApp Cloud API adapter implementing MessagingProvider.
    Kept behind factory configuration until tenant/system WABA credentials or WAAPI
    credentials are assigned. Uses a pooled HTTP session with explicit timeouts.
    """

    provider_name = 'whatsapp_cloud'
    is_placeholder = False

    def __init__(self, session: Optional[requests.Session] = None, timeout: tuple = (5, 15)):
        self._session = session or requests.Session()
        self._timeout = timeout

    def _ensure_configured(self, config: TenantMessagingConfig) -> None:
        if not config.has_cloud_credentials:
            raise MessagingConfigurationError(
                'WhatsApp Cloud API credentials (phone_number_id / access_token) are not configured.'
            )

    def _base_url(self, config: TenantMessagingConfig, suffix: str) -> str:
        version = (config.graph_version or 'v21.0').strip()
        return f'https://graph.facebook.com/{version}/{config.phone_number_id}/{suffix.lstrip("/")}'

    @staticmethod
    def _normalize_recipient(phone: str) -> str:
        cleaned = (phone or '').strip().replace(' ', '').replace('-', '')
        return cleaned.lstrip('+')

    def _headers(self, config: TenantMessagingConfig, *, json_body: bool = True) -> Dict[str, str]:
        headers = {'Authorization': f'Bearer {config.access_token}'}
        if json_body:
            headers['Content-Type'] = 'application/json'
        return headers

    def _post_messages(
        self,
        payload: Dict,
        recipient_phone: str,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        self._ensure_configured(config)
        url = self._base_url(config, 'messages')
        try:
            resp = self._session.post(
                url,
                json=payload,
                headers=self._headers(config),
                timeout=self._timeout,
            )
        except requests.Timeout as exc:
            logger.warning('[WA_CLOUD_TIMEOUT] to=%s err=%s', mask_phone(recipient_phone), exc)
            return MessageSendResult(
                success=False,
                provider_name=self.provider_name,
                status='failed',
                transient_failure=True,
                error_code='timeout',
                error_message='WhatsApp Cloud API request timed out.',
            )
        except requests.RequestException as exc:
            logger.warning('[WA_CLOUD_NET_ERR] to=%s err=%s', mask_phone(recipient_phone), exc)
            return MessageSendResult(
                success=False,
                provider_name=self.provider_name,
                status='failed',
                transient_failure=True,
                error_code='network_error',
                error_message=str(exc),
            )

        body = {}
        try:
            body = resp.json() if resp.content else {}
        except ValueError:
            body = {}

        if 200 <= resp.status_code < 300:
            messages = body.get('messages') or []
            wamid = str(messages[0].get('id') or '') if messages and isinstance(messages[0], dict) else ''
            logger.info('[WA_CLOUD_SENT] to=%s wamid=%s', mask_phone(recipient_phone), wamid)
            return MessageSendResult(
                success=True,
                provider_name=self.provider_name,
                provider_message_id=wamid,
                status='accepted',
                raw_metadata=body,
            )

        err_obj = body.get('error') if isinstance(body.get('error'), dict) else {}
        err_code = str(err_obj.get('code') or resp.status_code)
        err_msg = str(err_obj.get('message') or f'HTTP {resp.status_code}')
        transient = resp.status_code in _TRANSIENT_STATUS_CODES
        logger.warning(
            '[WA_CLOUD_FAIL] status=%s transient=%s code=%s to=%s',
            resp.status_code,
            transient,
            err_code,
            mask_phone(recipient_phone),
        )
        return MessageSendResult(
            success=False,
            provider_name=self.provider_name,
            status='failed',
            transient_failure=transient,
            error_code=err_code,
            error_message=err_msg,
            raw_metadata=body,
        )

    def upload_media(
        self,
        media_bytes: bytes,
        mime_type: str,
        filename: str,
        *,
        config: TenantMessagingConfig,
    ) -> MediaUploadResult:
        self._ensure_configured(config)
        url = self._base_url(config, 'media')
        try:
            resp = self._session.post(
                url,
                headers=self._headers(config, json_body=False),
                data={'messaging_product': 'whatsapp', 'type': mime_type},
                files={'file': (filename, media_bytes, mime_type)},
                timeout=self._timeout,
            )
        except requests.RequestException as exc:
            return MediaUploadResult(
                success=False,
                provider_name=self.provider_name,
                transient_failure=True,
                error_code='network_error',
                error_message=str(exc),
            )

        body = {}
        try:
            body = resp.json() if resp.content else {}
        except ValueError:
            body = {}

        if 200 <= resp.status_code < 300 and body.get('id'):
            return MediaUploadResult(
                success=True,
                provider_name=self.provider_name,
                media_id=str(body['id']),
                raw_metadata=body,
            )

        err_obj = body.get('error') if isinstance(body.get('error'), dict) else {}
        return MediaUploadResult(
            success=False,
            provider_name=self.provider_name,
            transient_failure=resp.status_code in _TRANSIENT_STATUS_CODES,
            error_code=str(err_obj.get('code') or resp.status_code),
            error_message=str(err_obj.get('message') or f'Media upload HTTP {resp.status_code}'),
            raw_metadata=body,
        )

    def send_template_message(
        self,
        request: TemplateMessageRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        components = []
        if request.header_media_id:
            components.append({
                'type': 'header',
                'parameters': [{'type': 'image', 'image': {'id': request.header_media_id}}],
            })
        elif request.header_media_url:
            components.append({
                'type': 'header',
                'parameters': [{'type': 'image', 'image': {'link': request.header_media_url}}],
            })

        if request.body_parameters:
            components.append({
                'type': 'body',
                'parameters': [{'type': 'text', 'text': str(p)} for p in request.body_parameters],
            })

        if request.accept_button_payload:
            components.append({
                'type': 'button',
                'sub_type': 'quick_reply',
                'index': '0',
                'parameters': [{'type': 'payload', 'payload': request.accept_button_payload}],
            })
        if request.decline_button_payload:
            components.append({
                'type': 'button',
                'sub_type': 'quick_reply',
                'index': '1',
                'parameters': [{'type': 'payload', 'payload': request.decline_button_payload}],
            })

        payload = {
            'messaging_product': 'whatsapp',
            'to': self._normalize_recipient(request.recipient_phone),
            'type': 'template',
            'template': {
                'name': request.template_name or config.template_name,
                'language': {'code': request.language_code or config.template_lang},
                'components': components,
            },
        }
        return self._post_messages(payload, request.recipient_phone, config)

    def send_session_media_message(
        self,
        request: SessionMediaRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        image_obj = {'id': request.media_id} if request.media_id else {'link': request.media_url}
        if request.caption:
            image_obj['caption'] = request.caption[:1024]
        payload = {
            'messaging_product': 'whatsapp',
            'to': self._normalize_recipient(request.recipient_phone),
            'type': 'image',
            'image': image_obj,
        }
        return self._post_messages(payload, request.recipient_phone, config)

    def send_session_text_message(
        self,
        request: SessionTextRequest,
        *,
        config: TenantMessagingConfig,
    ) -> MessageSendResult:
        payload = {
            'messaging_product': 'whatsapp',
            'to': self._normalize_recipient(request.recipient_phone),
            'type': 'text',
            'text': {'preview_url': True, 'body': request.text[:4096]},
        }
        return self._post_messages(payload, request.recipient_phone, config)

    def verify_webhook(
        self,
        headers: Dict[str, str],
        raw_body: bytes,
        *,
        config: TenantMessagingConfig,
    ) -> bool:
        return verify_hmac_sha256_signature(headers, raw_body, config.webhook_secret)

    def parse_webhook(self, payload: Dict) -> List[IncomingWebhookEvent]:
        return parse_meta_webhook_payload(payload)
