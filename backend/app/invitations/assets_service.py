import hashlib
import json
from typing import Mapping, Optional, Tuple

from django.core.files.base import ContentFile
from django.core.files.storage import default_storage
from django.db import connection, transaction

from .catalog import get_catalog
from .message_composer import event_to_render_context
from .models import InvitationCardAsset
from .renderer import PillowCardRenderer

_DEFAULT_TEMPLATE_BY_MODE = {
    'wedding': 'wedding_royal_arch',
    'graduation': 'grad_gold_laurel',
    'general': 'general_classic_arabesque',
    'exhibition': 'expo_geometric_grid',
}


def resolve_render_params(event, *, override_config: Optional[Mapping] = None) -> Tuple[str, str, dict, str]:
    """
    Resolves (template_id, palette_id, fields, lang) from Event.invitation_config
    with sensible defaults so pass/guest cards always render cleanly even before customization.
    """
    cfg = dict(override_config if override_config is not None else (getattr(event, 'invitation_config', None) or {}))
    catalog = get_catalog()
    templates = {t['id']: t for t in catalog.get('templates', [])}

    template_id = cfg.get('template_id') or _DEFAULT_TEMPLATE_BY_MODE['general']
    if template_id not in templates:
        template_id = next(iter(templates))

    tmpl_meta = templates[template_id]
    palettes = [p['id'] for p in tmpl_meta.get('palettes', [])]
    palette_id = cfg.get('palette_id')
    if not palette_id or palette_id not in palettes:
        palette_id = palettes[0]

    fields = dict(cfg.get('fields') or {})
    # Populate default title if using 'general' or 'exhibition' without explicit field override
    category = tmpl_meta.get('category')
    if category == 'general' and not fields.get('eventTitle'):
        fields['eventTitle'] = event.title
    elif category == 'exhibition' and not fields.get('exhibitionTitle'):
        fields['exhibitionTitle'] = event.title
    elif category == 'wedding' and not (fields.get('groomName') or fields.get('brideName')):
        fields['headline'] = fields.get('headline') or event.title
    elif category == 'graduation' and not fields.get('graduateName'):
        fields['graduateName'] = event.title

    lang = cfg.get('message_lang') or 'ar'
    return template_id, palette_id, fields, lang


def compute_card_config_hash(
    *,
    template_id: str,
    palette_id: str,
    fields: Mapping,
    event_ctx,
    qr_payload: str,
    guest_name: Optional[str] = None,
    width: int = 1080,
) -> str:
    payload = {
        'v': 1,
        'template_id': template_id,
        'palette_id': palette_id,
        'fields': dict(fields),
        'title': event_ctx.title,
        'date': event_ctx.date.isoformat() if event_ctx.date else '',
        'ends_at': event_ctx.ends_at.isoformat() if event_ctx.ends_at else '',
        'venue_name': event_ctx.venue_name,
        'venue_address': event_ctx.venue_address,
        'city': event_ctx.city,
        'lang': event_ctx.lang,
        'qr_payload': qr_payload,
        'guest_name': guest_name or '',
        'width': width,
    }
    raw = json.dumps(payload, sort_keys=True, ensure_ascii=False).encode('utf-8')
    return hashlib.sha256(raw).hexdigest()


def _delete_storage_paths(paths: list[str]) -> None:
    for path in paths:
        if path and default_storage.exists(path):
            try:
                default_storage.delete(path)
            except Exception:
                pass


def get_or_render_card_asset(
    *,
    event,
    qr_payload: str,
    event_pass=None,
    event_guest=None,
    guest_name: Optional[str] = None,
    renderer: Optional[PillowCardRenderer] = None,
) -> Tuple[bytes, str, bool]:
    """
    Returns (png_bytes, config_hash, cache_hit).
    Re-renders only on hash miss; stores PNG via Django default_storage under
    tenant-prefixed path `cards/<schema>/<event_id>/<hash>.png`.
    """
    template_id, palette_id, fields, lang = resolve_render_params(event)
    ctx = event_to_render_context(event, lang=lang)
    config_hash = compute_card_config_hash(
        template_id=template_id,
        palette_id=palette_id,
        fields=fields,
        event_ctx=ctx,
        qr_payload=qr_payload,
        guest_name=guest_name,
        width=1080,
    )

    lookup_kwargs = {'event': event, 'config_hash': config_hash}
    if event_guest is not None:
        lookup_kwargs['event_guest'] = event_guest
    else:
        lookup_kwargs['event_pass'] = event_pass

    existing = InvitationCardAsset.objects.filter(**lookup_kwargs).first()
    if existing and existing.file_path and default_storage.exists(existing.file_path):
        with default_storage.open(existing.file_path, 'rb') as f:
            return f.read(), config_hash, True

    active_renderer = renderer or PillowCardRenderer()
    png_bytes = active_renderer.render_card(
        template_id=template_id,
        palette_id=palette_id,
        fields=fields,
        event=ctx,
        qr_payload=qr_payload,
        guest_name=guest_name,
        scale=1.0,
    )

    schema_name = getattr(connection, 'schema_name', 'public') or 'public'
    target_tag = f'g{event_guest.id}' if event_guest is not None else f'p{event_pass.id}'
    rel_path = f'cards/{schema_name}/{event.id}/{target_tag}_{config_hash[:16]}.png'

    if default_storage.exists(rel_path):
        default_storage.delete(rel_path)
    saved_path = default_storage.save(rel_path, ContentFile(png_bytes))

    with transaction.atomic():
        if event_guest is not None:
            stale_qs = InvitationCardAsset.objects.filter(
                event=event, event_guest=event_guest
            ).exclude(config_hash=config_hash)
        else:
            stale_qs = InvitationCardAsset.objects.filter(
                event=event, event_pass=event_pass
            ).exclude(config_hash=config_hash)

        stale_paths = list(stale_qs.values_list('file_path', flat=True))
        stale_qs.delete()

        InvitationCardAsset.objects.update_or_create(
            **lookup_kwargs,
            defaults={'file_path': saved_path, 'width': 1080},
        )
        transaction.on_commit(lambda: _delete_storage_paths(stale_paths))

    return png_bytes, config_hash, False
