import json
import string
from typing import Any, Dict, Set

from .catalog import (
    TemplateNotFoundError,
    get_palette_for_template,
    get_template_layout,
)

MAX_INVITATION_CONFIG_BYTES = 16 * 1024  # 16 KB hard limit
MAX_MESSAGE_TEXT_LEN = 2000

ALLOWED_CONFIG_KEYS = {
    'template_id',
    'palette_id',
    'fields',
    'message_text',
    'message_lang',
}

ALLOWED_MESSAGE_LANGS = {'ar', 'en'}

ALLOWED_PLACEHOLDERS: Set[str] = {
    'event_title',
    'guest_name',
    'date',
    'time',
    'venue_name',
    'address',
    'location_link',
    'host_names',
}


def validate_message_placeholders(text: str) -> None:
    """Validates format placeholders strictly against ALLOWED_PLACEHOLDERS."""
    if not isinstance(text, str):
        raise ValueError('message_text must be a string.')
    if len(text) > MAX_MESSAGE_TEXT_LEN:
        raise ValueError(f'message_text must not exceed {MAX_MESSAGE_TEXT_LEN} characters.')

    formatter = string.Formatter()
    try:
        parsed = list(formatter.parse(text))
    except ValueError as exc:
        raise ValueError(f'Malformed message template placeholder syntax: {exc}') from exc

    for _, field_name, format_spec, conversion in parsed:
        if field_name is None:
            continue
        if format_spec or conversion:
            raise ValueError(f"Format specifiers are not permitted in placeholder '{{{field_name}}}'.")
        if field_name not in ALLOWED_PLACEHOLDERS:
            raise ValueError(
                f"Unknown placeholder '{{{field_name}}}'. Allowed: {sorted(ALLOWED_PLACEHOLDERS)}."
            )


def validate_invitation_config(config: Any) -> Dict[str, Any]:
    """
    Validates Event.invitation_config (dict, <= 16 KB, known template/palette/fields,
    safe message placeholders). Empty dict {} is always allowed.
    """
    if config is None:
        return {}
    if not isinstance(config, dict):
        raise ValueError('invitation_config must be a JSON object.')
    if not config:
        return {}

    serialized = json.dumps(config, ensure_ascii=False).encode('utf-8')
    if len(serialized) > MAX_INVITATION_CONFIG_BYTES:
        raise ValueError(
            f'invitation_config exceeds maximum size of {MAX_INVITATION_CONFIG_BYTES} bytes.'
        )

    unknown_keys = set(config.keys()) - ALLOWED_CONFIG_KEYS
    if unknown_keys:
        raise ValueError(f'Unknown invitation_config keys: {sorted(unknown_keys)}.')

    template_id = config.get('template_id')
    if template_id:
        try:
            layout = get_template_layout(str(template_id))
        except TemplateNotFoundError as exc:
            raise ValueError(str(exc)) from exc

        palette_id = config.get('palette_id')
        if palette_id:
            get_palette_for_template(layout, str(palette_id))

        raw_fields = config.get('fields')
        if raw_fields is not None:
            if not isinstance(raw_fields, dict):
                raise ValueError('invitation_config.fields must be an object.')
            field_specs = {f['key']: f for f in layout.get('fields', [])}
            for key, val in raw_fields.items():
                if key not in field_specs:
                    raise ValueError(
                        f"Unknown field '{key}' for template '{template_id}'."
                    )
                if val is not None and not isinstance(val, (str, int, float)):
                    raise ValueError(f"Field '{key}' value must be a string.")
                text_val = '' if val is None else str(val)
                max_len = int(field_specs[key].get('max_length', 120))
                if len(text_val) > max_len:
                    raise ValueError(
                        f"Field '{key}' exceeds maximum length of {max_len} characters."
                    )
    elif config.get('palette_id') or config.get('fields'):
        raise ValueError('palette_id and fields require template_id.')

    msg_lang = config.get('message_lang')
    if msg_lang is not None and msg_lang not in ALLOWED_MESSAGE_LANGS:
        raise ValueError(f"message_lang must be one of {sorted(ALLOWED_MESSAGE_LANGS)}.")

    msg_text = config.get('message_text')
    if msg_text is not None and msg_text != '':
        validate_message_placeholders(msg_text)

    return config
