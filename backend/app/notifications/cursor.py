import base64
from datetime import datetime
from typing import Tuple, Optional
from django.utils.dateparse import parse_datetime


def encode_cursor(created_at: datetime, item_id: int) -> str:
    """
    Encodes a keyset cursor into an opaque URL-safe string.
    Format: base64_urlsafe(iso_timestamp|item_id)
    """
    raw = f"{created_at.isoformat()}|{item_id}"
    encoded = base64.urlsafe_b64encode(raw.encode('utf-8')).decode('utf-8')
    return encoded.rstrip('=')


def decode_cursor(cursor_str: str) -> Optional[Tuple[datetime, int]]:
    """
    Decodes an opaque URL-safe keyset cursor into (created_at, item_id).
    Returns None if cursor is malformed or invalid.
    """
    if not cursor_str:
        return None
    try:
        # Restore base64 padding
        padding = '=' * (-len(cursor_str) % 4)
        raw_bytes = base64.urlsafe_b64decode((cursor_str + padding).encode('utf-8'))
        raw = raw_bytes.decode('utf-8')
        parts = raw.split('|', 1)
        if len(parts) != 2:
            return None
        dt_str, id_str = parts[0], parts[1]
        dt = parse_datetime(dt_str)
        if dt is None:
            dt = datetime.fromisoformat(dt_str)
        item_id = int(id_str)
        return dt, item_id
    except Exception:
        return None
