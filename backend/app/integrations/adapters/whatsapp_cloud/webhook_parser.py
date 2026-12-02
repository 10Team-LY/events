import hashlib
import hmac
from datetime import datetime, timezone as dt_timezone
from typing import Dict, List, Optional, Tuple

from integrations.contracts import IncomingWebhookEvent

_CONFIRM_KEYWORDS = {'confirm', 'accept', 'yes', 'قبول', 'تأكيد', 'نعم', 'موافق'}
_DECLINE_KEYWORDS = {'decline', 'reject', 'no', 'اعتذار', 'رفض', 'لا', 'معتذر'}
_OPT_OUT_KEYWORDS = {'stop', 'unsubscribe', 'optout', 'opt out', 'cancel messages', 'إيقاف', 'ايقاف', 'توقف', 'إلغاء الاشتراك', 'الغاء الاشتراك'}


def mask_phone(phone: str) -> str:
    """Masks recipient phone numbers for PII-safe structured logging."""
    cleaned = (phone or '').strip()
    if len(cleaned) <= 6:
        return '***'
    return f'{cleaned[:4]}***{cleaned[-4:]}'


def verify_hmac_sha256_signature(headers: Dict[str, str], raw_body: bytes, secret: str) -> bool:
    """
    Verifies Meta Cloud API `X-Hub-Signature-256: sha256=<hex>` signature
    using constant-time comparison.
    """
    if not secret:
        return False
    lowered = {str(k).lower(): str(v) for k, v in (headers or {}).items()}
    sig_header = lowered.get('x-hub-signature-256') or lowered.get('http_x_hub_signature_256') or ''
    if not sig_header.startswith('sha256='):
        return False
    expected = 'sha256=' + hmac.new(
        secret.encode('utf-8'),
        raw_body or b'',
        hashlib.sha256,
    ).hexdigest()
    return hmac.compare_digest(sig_header.strip(), expected)


def extract_rsvp_action_and_token(raw_payload: str, fallback_text: str = '') -> Tuple[str, str]:
    """
    Extracts ('confirm' | 'decline' | 'opt_out' | '', '<rsvp_token>') from button payload
    such as `RSVP_ACCEPT:<uuid>`, `RSVP_DECLINE:<uuid>`, or `RSVP_OPT_OUT:<uuid>` / STOP keywords.
    """
    text = (raw_payload or '').strip()
    upper = text.upper()
    if upper.startswith('RSVP_ACCEPT:'):
        return 'confirm', text.split(':', 1)[1].strip()
    if upper.startswith('RSVP_DECLINE:'):
        return 'decline', text.split(':', 1)[1].strip()
    if upper.startswith('RSVP_OPT_OUT:'):
        return 'opt_out', text.split(':', 1)[1].strip()

    probe = (fallback_text or text).strip().lower()
    if probe in _OPT_OUT_KEYWORDS or any(kw == probe or probe.startswith(f'{kw} ') for kw in _OPT_OUT_KEYWORDS):
        return 'opt_out', ''
    for kw in _CONFIRM_KEYWORDS:
        if kw in probe:
            return 'confirm', ''
    for kw in _DECLINE_KEYWORDS:
        if kw in probe:
            return 'decline', ''
    return '', ''


def _parse_unix_ts(raw_ts) -> Optional[datetime]:
    if raw_ts is None or raw_ts == '':
        return None
    try:
        return datetime.fromtimestamp(int(raw_ts), tz=dt_timezone.utc)
    except (ValueError, TypeError):
        return None


def parse_meta_webhook_payload(payload: Dict) -> List[IncomingWebhookEvent]:
    """
    Normalizes Meta WhatsApp Cloud API webhooks (`entry[].changes[].value`)
    as well as standardized simulation payloads into IncomingWebhookEvent DTOs.
    """
    if not isinstance(payload, dict):
        return []

    events: List[IncomingWebhookEvent] = []

    # Fast path for simplified sandbox simulation payload
    if 'entry' not in payload and payload.get('type') in ('rsvp_reply', 'delivery_status', 'opt_out', 'account_update'):
        ev_type = payload['type']
        ev_id = str(payload.get('event_id') or f"sim:{ev_type}:{payload.get('provider_message_id') or payload.get('rsvp_token') or payload.get('sender_phone')}")
        action = str(payload.get('action') or ('opt_out' if ev_type == 'opt_out' else ''))
        events.append(
            IncomingWebhookEvent(
                event_type=ev_type,
                provider_event_id=ev_id,
                provider_message_id=str(payload.get('provider_message_id') or ''),
                context_message_id=str(payload.get('context_message_id') or payload.get('provider_message_id') or ''),
                phone_number_id=str(payload.get('phone_number_id') or ''),
                sender_phone=str(payload.get('sender_phone') or ''),
                action=action,
                button_payload=str(payload.get('button_payload') or ''),
                rsvp_token=str(payload.get('rsvp_token') or ''),
                delivery_status=str(payload.get('status') or ''),
                quality_rating=str(payload.get('quality_rating') or ''),
                messaging_tier=str(payload.get('messaging_tier') or ''),
                error_code=str(payload.get('error_code') or ''),
                error_message=str(payload.get('error_message') or ''),
                timestamp=_parse_unix_ts(payload.get('timestamp')),
                raw_payload=payload,
            )
        )
        return events

    for entry in payload.get('entry') or []:
        if not isinstance(entry, dict):
            continue
        for change in entry.get('changes') or []:
            if not isinstance(change, dict):
                continue
            value = change.get('value') or {}
            metadata = value.get('metadata') or {}
            phone_number_id = str(metadata.get('phone_number_id') or '')

            for msg in value.get('messages') or []:
                if not isinstance(msg, dict):
                    continue
                msg_id = str(msg.get('id') or '')
                msg_type = str(msg.get('type') or '')
                context_id = str((msg.get('context') or {}).get('id') or '')
                sender = str(msg.get('from') or '')
                ts = _parse_unix_ts(msg.get('timestamp'))

                btn_payload = ''
                btn_title = ''
                if msg_type == 'interactive':
                    inter = msg.get('interactive') or {}
                    reply = inter.get('button_reply') or {}
                    btn_payload = str(reply.get('id') or '')
                    btn_title = str(reply.get('title') or '')
                elif msg_type == 'button':
                    btn = msg.get('button') or {}
                    btn_payload = str(btn.get('payload') or '')
                    btn_title = str(btn.get('text') or '')
                elif msg_type == 'text':
                    btn_title = str((msg.get('text') or {}).get('body') or '')

                action, token = extract_rsvp_action_and_token(btn_payload, btn_title)
                if action == 'opt_out':
                    ev_type = 'opt_out'
                elif action in ('confirm', 'decline'):
                    ev_type = 'rsvp_reply'
                else:
                    ev_type = 'text'
                events.append(
                    IncomingWebhookEvent(
                        event_type=ev_type,
                        provider_event_id=msg_id or f"msg:{sender}:{btn_payload}:{msg.get('timestamp')}",
                        provider_message_id=msg_id,
                        context_message_id=context_id,
                        phone_number_id=phone_number_id,
                        sender_phone=sender if sender.startswith('+') else (f'+{sender}' if sender else ''),
                        action=action,
                        button_payload=btn_payload or btn_title,
                        rsvp_token=token,
                        timestamp=ts,
                        raw_payload=msg,
                    )
                )

            for st in value.get('statuses') or []:
                if not isinstance(st, dict):
                    continue
                wamid = str(st.get('id') or '')
                status_val = str(st.get('status') or '').lower()
                ts = _parse_unix_ts(st.get('timestamp'))
                recipient = str(st.get('recipient_id') or '')
                errors = st.get('errors') or []
                first_err = errors[0] if errors and isinstance(errors[0], dict) else {}
                err_code = str(first_err.get('code') or '')
                err_msg = str(first_err.get('title') or first_err.get('message') or '')
                events.append(
                    IncomingWebhookEvent(
                        event_type='delivery_status',
                        provider_event_id=f"status:{wamid}:{status_val}",
                        provider_message_id=wamid,
                        phone_number_id=phone_number_id,
                        sender_phone=recipient if recipient.startswith('+') else (f'+{recipient}' if recipient else ''),
                        delivery_status=status_val,
                        error_code=err_code,
                        error_message=err_msg,
                        timestamp=ts,
                        raw_payload=st,
                    )
                )

    return events
