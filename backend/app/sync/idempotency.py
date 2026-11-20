import hashlib
import json
import logging
from typing import Optional
from django.db import transaction
from rest_framework.response import Response
from rest_framework.utils.encoders import JSONEncoder
from .models import IdempotencyRecord

logger = logging.getLogger(__name__)


def get_idempotency_key(request) -> Optional[str]:
    """Extract idempotency key from request headers or META if provided."""
    key = None
    if hasattr(request, 'headers') and request.headers:
        key = (
            request.headers.get('Idempotency-Key') or
            request.headers.get('X-Idempotency-Key')
        )
    if not key and hasattr(request, 'META') and request.META:
        key = (
            request.META.get('HTTP_IDEMPOTENCY_KEY') or
            request.META.get('HTTP_X_IDEMPOTENCY_KEY')
        )
    return key


def check_idempotency(request) -> Optional[Response]:
    """
    Check if this idempotency key was previously processed.
    If yes, return the cached Response. If no, return None.
    """
    key = get_idempotency_key(request)
    if not key:
        return None

    record = IdempotencyRecord.objects.filter(key=key).first()
    if record:
        return Response(record.response_data, status=record.response_status)
    return None


def record_idempotency(request, response_status: int, response_data: dict) -> Optional[IdempotencyRecord]:
    """
    Store the response payload for a processed idempotency key.
    """
    key = get_idempotency_key(request)
    if not key:
        return None

    try:
        req_body = request.body.decode('utf-8') if hasattr(request, 'body') and request.body else ''
        req_hash = hashlib.sha256(req_body.encode('utf-8')).hexdigest()
    except Exception:
        req_hash = ''

    try:
        # Ensure Decimal, UUID, datetime and other complex objects are JSON-serializable
        json_safe_data = json.loads(json.dumps(response_data, cls=JSONEncoder))
        with transaction.atomic():
            record, _ = IdempotencyRecord.objects.get_or_create(
                key=key,
                defaults={
                    'endpoint': request.path,
                    'request_hash': req_hash,
                    'response_status': response_status,
                    'response_data': json_safe_data,
                }
            )
            return record
    except Exception as exc:
        logger.warning("record_idempotency failed for key '%s': %s", key, exc)
        return None

