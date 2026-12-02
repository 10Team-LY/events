"""
Centralized log & payload redaction for messaging secrets and PII (Phase 6.5).
"""
from __future__ import annotations

import logging
import re
from typing import Any

_BEARER_RE = re.compile(r'(Bearer\s+)[A-Za-z0-9\-_\.=+/]+', re.IGNORECASE)
_META_TOKEN_RE = re.compile(r'\bEAA[A-Za-z0-9]{12,}\b')
_KV_SECRET_RE = re.compile(
    r'(["\']?(?:access_token|app_secret|verify_token|api_key|wa_token|whatsapp_access_token|'
    r'whatsapp_app_secret|authorization|password|secret)["\']?\s*[:=]\s*["\']?)([^"\'\s,}]+)(["\']?)',
    re.IGNORECASE,
)
_PHONE_RE = re.compile(r'(?<![\w\-])(\+?\d{7,15})(?![\w\-])')

_SENSITIVE_KEY_SUBSTRINGS = (
    'access_token',
    'app_secret',
    'verify_token',
    'api_key',
    'authorization',
    'password',
    'secret',
    'token',
)


def mask_phone_digits(raw: str) -> str:
    digits = str(raw or '').strip()
    if not digits:
        return ''
    if len(digits) <= 4:
        return '*' * len(digits)
    return f"{'*' * (len(digits) - 4)}{digits[-4:]}"


def redact_text(text: str) -> str:
    if not text:
        return text
    cleaned = _BEARER_RE.sub(r'\1[REDACTED]', text)
    cleaned = _META_TOKEN_RE.sub('[REDACTED_WA_TOKEN]', cleaned)
    cleaned = _KV_SECRET_RE.sub(r'\1[REDACTED]\3', cleaned)
    cleaned = _PHONE_RE.sub(lambda m: mask_phone_digits(m.group(1)), cleaned)
    return cleaned


def redact_secrets(value: Any) -> Any:
    if isinstance(value, str):
        return redact_text(value)
    if isinstance(value, dict):
        redacted: dict[Any, Any] = {}
        for k, v in value.items():
            key_str = str(k).lower()
            if any(sub in key_str for sub in _SENSITIVE_KEY_SUBSTRINGS) and 'qr_token' not in key_str and 'rsvp_token' not in key_str:
                redacted[k] = '[REDACTED]'
            elif 'phone' in key_str or key_str in {'to', 'from', 'recipient_id'}:
                redacted[k] = mask_phone_digits(str(v or '')) if v else v
            else:
                redacted[k] = redact_secrets(v)
        return redacted
    if isinstance(value, list):
        return [redact_secrets(item) for item in value]
    if isinstance(value, tuple):
        return tuple(redact_secrets(item) for item in value)
    return value


class SensitiveDataFilter(logging.Filter):
    """Logging filter that strips WhatsApp/provider tokens, secrets, and raw phone PII."""

    def filter(self, record: logging.LogRecord) -> bool:
        try:
            formatted = record.getMessage() if record.args else str(record.msg)
            record.msg = redact_text(formatted)
            record.args = None
        except Exception:
            # Never break application logging if formatting fails
            pass
        return True
