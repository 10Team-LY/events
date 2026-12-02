import uuid as uuid_lib
from dataclasses import dataclass
from typing import List, Optional

from django.db.models import F
from django.utils import timezone
from django.utils.dateparse import parse_datetime

from sync.models import IdempotencyRecord
from .models import (
    CheckInLog,
    CheckInSource,
    EventPass,
    EventStaff,
    EventStatus,
)

PASS_QR_PREFIX = 'GFP1:'
MAX_PARTY_SIZE = 50


def is_pass_qr_payload(raw_value: Optional[str]) -> bool:
    return bool(raw_value and str(raw_value).strip().upper().startswith(PASS_QR_PREFIX))


def extract_pass_token(raw_value: Optional[str]) -> Optional[uuid_lib.UUID]:
    """Extracts a UUID from either `GFP1:<uuid>` or a raw `<uuid>` token."""
    if not raw_value:
        return None
    cleaned = str(raw_value).strip()
    if cleaned.upper().startswith(PASS_QR_PREFIX):
        cleaned = cleaned[len(PASS_QR_PREFIX):].strip()
    try:
        return uuid_lib.UUID(cleaned)
    except (ValueError, TypeError, AttributeError):
        return None


@dataclass
class PassEntryOutcome:
    ok: bool
    http_status: int
    status: str  # 'accepted' | 'duplicate' | 'error'
    code: str
    message: str
    flags: List[str]
    pass_obj: Optional[EventPass] = None
    log: Optional[CheckInLog] = None
    entered_count: int = 0
    quota: Optional[int] = None


def record_pass_entry(
    *,
    raw_token: str,
    user,
    owning_organizer_id: int,
    party_size: int = 1,
    scanned_at=None,
    idempotency_key: Optional[str] = None,
    gate_name: str = '',
    device_info: str = '',
    source: str = CheckInSource.SCAN,
    offline_batch: bool = False,
    confirm_override: bool = False,
    endpoint_path: str = '/api/events/check-in/',
) -> PassEntryOutcome:
    """
    Shared atomic Event Pass headcount recorder for online `CheckInView`
    and offline batch `CheckInSyncView`.

    Concurrency: locks the `EventPass` row via `select_for_update()` and updates
    `entered_count` atomically using `F('entered_count') + party_size`.
    """
    # 1. Validate party_size (1..50)
    try:
        parsed_party_size = int(party_size)
    except (ValueError, TypeError):
        return PassEntryOutcome(
            ok=False,
            http_status=400,
            status='error',
            code='invalid_party_size',
            message=f'party_size must be an integer between 1 and {MAX_PARTY_SIZE}.',
            flags=[],
        )

    if parsed_party_size < 1 or parsed_party_size > MAX_PARTY_SIZE:
        return PassEntryOutcome(
            ok=False,
            http_status=400,
            status='error',
            code='invalid_party_size',
            message=f'party_size must be between 1 and {MAX_PARTY_SIZE}.',
            flags=[],
        )

    clean_source = source if source in CheckInSource.values else CheckInSource.SCAN

    # 2. Idempotency check by key (returns previously recorded result without double-counting)
    clean_key_uuid = None
    if idempotency_key:
        try:
            clean_key_uuid = uuid_lib.UUID(str(idempotency_key).strip())
        except (ValueError, TypeError, AttributeError):
            clean_key_uuid = None

        existing_idem = IdempotencyRecord.objects.filter(key=str(idempotency_key)).first()
        if existing_idem and existing_idem.response_data:
            cached = existing_idem.response_data
            if 'status' in cached:
                return PassEntryOutcome(
                    ok=cached.get('status') in ('accepted', 'success'),
                    http_status=existing_idem.response_status or 200,
                    status=cached.get('status', 'accepted'),
                    code=cached.get('code', 'pass_entered'),
                    message=cached.get('message', 'Pass entry already processed.'),
                    flags=list(cached.get('flags', [])),
                    entered_count=cached.get('entered_count', 0) or 0,
                    quota=cached.get('quota'),
                )

    if clean_key_uuid:
        existing_log = (
            CheckInLog.objects.select_related('event_pass')
            .filter(idempotency_key=clean_key_uuid)
            .first()
        )
        if existing_log and existing_log.event_pass:
            ep = existing_log.event_pass
            return PassEntryOutcome(
                ok=True,
                http_status=200,
                status='accepted',
                code='pass_entered',
                message='Pass entry already recorded (idempotent).',
                flags=[],
                pass_obj=ep,
                log=existing_log,
                entered_count=ep.entered_count,
                quota=ep.quota,
            )

    # 3. Parse & resolve EventPass (token or previous_token)
    parsed_token = extract_pass_token(raw_token)
    if not parsed_token:
        return PassEntryOutcome(
            ok=False,
            http_status=404,
            status='error',
            code='invalid_pass_token',
            message='Invalid pass QR token.',
            flags=[],
        )

    matched_via_previous = False
    event_pass = (
        EventPass.objects.select_for_update()
        .select_related('event')
        .filter(token=parsed_token)
        .first()
    )
    if not event_pass:
        event_pass = (
            EventPass.objects.select_for_update()
            .select_related('event')
            .filter(previous_token=parsed_token)
            .first()
        )
        if event_pass:
            matched_via_previous = True

    if not event_pass:
        return PassEntryOutcome(
            ok=False,
            http_status=404,
            status='error',
            code='pass_not_found',
            message='Event pass not found.',
            flags=[],
        )

    # Replaced pass on live/online scan: reject cleanly with friendly message
    if matched_via_previous and not offline_batch:
        return PassEntryOutcome(
            ok=False,
            http_status=409,
            status='error',
            code='pass_replaced',
            message='This pass QR has been replaced by a newer code.',
            flags=['rotated'],
            pass_obj=event_pass,
            entered_count=event_pass.entered_count,
            quota=event_pass.quota,
        )

    # 4. Tenant ownership & staff capability check
    event = event_pass.event
    if event.organizer_id != owning_organizer_id:
        return PassEntryOutcome(
            ok=False,
            http_status=403,
            status='error',
            code='forbidden',
            message='This pass belongs to a different event or tenant.',
            flags=[],
        )

    if getattr(user, 'is_staff_role', False):
        is_supervisor = (
            getattr(user, 'default_role', '') == 'supervisor'
            and event.is_supervised_by(user)
        )
        if not is_supervisor:
            if event.status == EventStatus.DRAFT:
                return PassEntryOutcome(
                    ok=False,
                    http_status=403,
                    status='error',
                    code='draft_event',
                    message='Cannot record pass entries on a draft event.',
                    flags=[],
                )
            assignment = EventStaff.objects.filter(event=event, staff=user).first()
            req_cap = 'manual_checkin' if clean_source == CheckInSource.MANUAL else 'scan_tickets'
            if not assignment or not assignment.has_capability(req_cap):
                return PassEntryOutcome(
                    ok=False,
                    http_status=403,
                    status='error',
                    code='missing_capability',
                    message=f"You do not have the '{req_cap}' capability for this event.",
                    flags=[],
                )

    # 5. Evaluate status flags against scanned_at
    if isinstance(scanned_at, str):
        parsed_time = parse_datetime(scanned_at)
    else:
        parsed_time = scanned_at
    effective_time = parsed_time or timezone.now()

    flags: List[str] = []
    if matched_via_previous:
        flags.append('rotated')
    if event_pass.revoked_at is not None:
        flags.append('revoked')
    if (
        (event_pass.valid_from and effective_time < event_pass.valid_from)
        or (event_pass.valid_until and effective_time > event_pass.valid_until)
    ):
        flags.append('outside_window')
    if event_pass.quota is not None and (event_pass.entered_count + parsed_party_size) > event_pass.quota:
        flags.append('over_quota')

    # Live online scan: block revoked; require confirmation for outside_window / over_quota unless confirm_override
    if not offline_batch:
        if 'revoked' in flags:
            return PassEntryOutcome(
                ok=False,
                http_status=403,
                status='error',
                code='pass_revoked',
                message='This event pass has been revoked.',
                flags=flags,
                pass_obj=event_pass,
                entered_count=event_pass.entered_count,
                quota=event_pass.quota,
            )
        if not confirm_override and ('outside_window' in flags or 'over_quota' in flags):
            code = 'over_quota' if 'over_quota' in flags else 'outside_window'
            return PassEntryOutcome(
                ok=False,
                http_status=409,
                status='warning',
                code=code,
                message='Entry requires confirmation due to pass limits or validity window.',
                flags=flags,
                pass_obj=event_pass,
                entered_count=event_pass.entered_count,
                quota=event_pass.quota,
            )

    # 6. Atomic F() update & CheckInLog insert
    now = timezone.now()
    EventPass.objects.filter(pk=event_pass.pk).update(
        entered_count=F('entered_count') + parsed_party_size,
        version=F('version') + 1,
        updated_at=now,
    )
    event_pass.refresh_from_db()

    log_kwargs = {
        'guest': None,
        'event_pass': event_pass,
        'staff': user if getattr(user, 'is_staff_role', False) else None,
        'companions_count': max(0, parsed_party_size - 1),
        'party_size': parsed_party_size,
        'source': clean_source,
        'scanned_at': effective_time,
        'gate_name': gate_name or '',
        'device_info': device_info or '',
    }
    if clean_key_uuid:
        log_kwargs['idempotency_key'] = clean_key_uuid

    log = CheckInLog.objects.create(**log_kwargs)

    # Bump event version cleanly so delta sync refreshes Event.pass_summary
    event.version = (event.version or 1) + 1
    event.save(update_fields=['version', 'updated_at'])

    if idempotency_key:
        record_payload = {
            'idempotency_key': str(idempotency_key),
            'type': 'pass_entry',
            'status': 'accepted',
            'code': 'pass_entered',
            'pass_id': event_pass.id,
            'entered_count': event_pass.entered_count,
            'quota': event_pass.quota,
            'flags': flags,
            'message': 'Pass entry recorded.',
        }
        IdempotencyRecord.objects.update_or_create(
            key=str(idempotency_key),
            defaults={
                'endpoint': endpoint_path,
                'response_status': 200,
                'response_data': record_payload,
            },
        )

    return PassEntryOutcome(
        ok=True,
        http_status=200,
        status='accepted',
        code='pass_entered',
        message='Pass entry recorded.',
        flags=flags,
        pass_obj=event_pass,
        log=log,
        entered_count=event_pass.entered_count,
        quota=event_pass.quota,
    )
