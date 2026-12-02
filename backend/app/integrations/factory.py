import logging
from typing import Dict, Optional, Type

from django.conf import settings

from integrations.adapters.placeholder_whatsapp.adapter import PlaceholderWhatsAppAdapter
from integrations.adapters.whatsapp_cloud.adapter import WhatsAppCloudAPIAdapter
from integrations.contracts import MessagingProvider, TenantMessagingConfig

logger = logging.getLogger('events')

# Provider registry: add future providers (e.g. 'waapi': WaapiMessagingAdapter) here
# without changing callers, outbox models, Celery tasks, or webhook views.
_PROVIDER_REGISTRY: Dict[str, Type[MessagingProvider]] = {
    'placeholder': PlaceholderWhatsAppAdapter,
    'placeholder_whatsapp': PlaceholderWhatsAppAdapter,
    'whatsapp_cloud': WhatsAppCloudAPIAdapter,
}


def build_default_messaging_config() -> TenantMessagingConfig:
    """Builds messaging configuration from Django settings / environment variables."""
    return TenantMessagingConfig(
        provider_type=(getattr(settings, 'WHATSAPP_PROVIDER', 'placeholder') or 'placeholder').strip().lower(),
        phone_number_id=(getattr(settings, 'WHATSAPP_PHONE_NUMBER_ID', '') or '').strip(),
        waba_id=(getattr(settings, 'WHATSAPP_WABA_ID', '') or '').strip(),
        access_token=(getattr(settings, 'WHATSAPP_ACCESS_TOKEN', '') or '').strip(),
        webhook_secret=(getattr(settings, 'WHATSAPP_APP_SECRET', '') or '').strip(),
        verify_token=(getattr(settings, 'WHATSAPP_VERIFY_TOKEN', 'guestflow-wa-verify-placeholder') or '').strip(),
        graph_version=(getattr(settings, 'WHATSAPP_CLOUD_GRAPH_VERSION', 'v21.0') or 'v21.0').strip(),
        template_name=(getattr(settings, 'WHATSAPP_DEFAULT_TEMPLATE_NAME', 'marasam_invitation_rsvp') or '').strip(),
        template_lang=(getattr(settings, 'WHATSAPP_DEFAULT_TEMPLATE_LANG', 'ar') or 'ar').strip(),
        allow_placeholder_fallback=bool(getattr(settings, 'WHATSAPP_ALLOW_PLACEHOLDER_FALLBACK', True)),
    )


def register_messaging_provider(key: str, adapter_cls: Type[MessagingProvider]) -> None:
    """Allows registering additional messaging adapters (such as WAAPI) dynamically."""
    _PROVIDER_REGISTRY[key.strip().lower()] = adapter_cls


def get_messaging_provider(
    config: Optional[TenantMessagingConfig] = None,
    *,
    strict: bool = False,
) -> MessagingProvider:
    """
    Factory resolving the active MessagingProvider adapter.
    When provider_type is 'whatsapp_cloud' (or unrecognized) and credentials are
    unassigned, falls back to PlaceholderWhatsAppAdapter if allow_placeholder_fallback
    is enabled and strict=False.
    """
    resolved = config or build_default_messaging_config()
    provider_key = (resolved.provider_type or 'placeholder').strip().lower()

    if provider_key == 'whatsapp_cloud' and not resolved.has_cloud_credentials and not strict:
        if resolved.allow_placeholder_fallback:
            logger.info(
                '[WA_FACTORY_FALLBACK] WhatsApp Cloud API credentials unassigned; using PlaceholderWhatsAppAdapter.'
            )
            return PlaceholderWhatsAppAdapter()

    adapter_cls = _PROVIDER_REGISTRY.get(provider_key)
    if adapter_cls is None:
        if resolved.allow_placeholder_fallback and not strict:
            logger.warning(
                '[WA_FACTORY_UNKNOWN] Unknown provider "%s"; using PlaceholderWhatsAppAdapter.',
                provider_key,
            )
            return PlaceholderWhatsAppAdapter()
        raise ValueError(f'Unsupported messaging provider: {provider_key}')

    return adapter_cls()
