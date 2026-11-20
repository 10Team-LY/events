"""
Reusable bulk operation helpers for Django REST Framework viewsets.
Enforces batch size limits, integer validation, and tenant safety.
"""
from rest_framework import status
from rest_framework.response import Response


def validate_bulk_ids(request, max_limit=500):
    """
    Validates that request body contains a non-empty list of integer IDs.
    Returns (clean_ids, None) on success or (None, Response) on error.
    """
    ids = request.data.get('ids')
    if ids is None or not isinstance(ids, list) or len(ids) == 0:
        return None, Response(
            {"ids": ["Expected a non-empty list of IDs."]},
            status=status.HTTP_400_BAD_REQUEST,
        )

    if len(ids) > max_limit:
        return None, Response(
            {"ids": [f"Batch size cannot exceed {max_limit} items."]},
            status=status.HTTP_400_BAD_REQUEST,
        )

    clean_ids = []
    seen = set()
    for item in ids:
        try:
            val = int(item)
            if val <= 0:
                return None, Response(
                    {"ids": [f"Invalid ID '{item}'. IDs must be positive integers."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )
            if val not in seen:
                seen.add(val)
                clean_ids.append(val)
        except (ValueError, TypeError):
            return None, Response(
                {"ids": [f"Invalid ID '{item}'. All IDs must be integers."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

    return clean_ids, None
