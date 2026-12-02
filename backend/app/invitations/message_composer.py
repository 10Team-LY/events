import re
from typing import Dict, List, Mapping, Optional, Tuple

from events.maps import build_directions_urls

from .catalog import get_template_layout
from .ports import EventRenderContext
from .renderer import format_event_date, format_event_time
from .validators import validate_message_placeholders

CATEGORY_DEFAULT_MESSAGES: Dict[str, Dict[str, str]] = {
    'wedding': {
        'ar': (
            'مرحباً {guest_name}\n'
            'نتشرف بدعوتكم لحضور حفل {event_title}\n'
            'التاريخ: {date} — {time}\n'
            'المكان: {venue_name} ({address})\n'
            'الموقع: {location_link}'
        ),
        'en': (
            'Dear {guest_name},\n'
            'You are warmly invited to celebrate {event_title}.\n'
            'Date: {date} at {time}\n'
            'Venue: {venue_name} ({address})\n'
            'Directions: {location_link}'
        ),
    },
    'graduation': {
        'ar': (
            'مرحباً {guest_name}\n'
            'يسعدنا حضوركم حفل تخرج {event_title}\n'
            'التاريخ: {date} — {time}\n'
            'المكان: {venue_name} ({address})\n'
            'الموقع: {location_link}'
        ),
        'en': (
            'Dear {guest_name},\n'
            'Join us to celebrate the graduation of {event_title}.\n'
            'Date: {date} at {time}\n'
            'Venue: {venue_name} ({address})\n'
            'Directions: {location_link}'
        ),
    },
    'general': {
        'ar': (
            'مرحباً {guest_name}\n'
            'تتشرف {host_names} بدعوتكم لحضور {event_title}\n'
            'التاريخ: {date} — {time}\n'
            'المكان: {venue_name} ({address})\n'
            'الموقع: {location_link}'
        ),
        'en': (
            'Hello {guest_name},\n'
            '{host_names} invites you to {event_title}.\n'
            'Date: {date} at {time}\n'
            'Venue: {venue_name} ({address})\n'
            'Directions: {location_link}'
        ),
    },
    'exhibition': {
        'ar': (
            'مرحباً {guest_name}\n'
            'ندعوكم لزيارة {event_title} بتنظيم {host_names}\n'
            'التاريخ: {date} — {time}\n'
            'المكان: {venue_name} ({address})\n'
            'الموقع: {location_link}'
        ),
        'en': (
            'Hello {guest_name},\n'
            'You are invited to attend {event_title} organized by {host_names}.\n'
            'Date: {date} at {time}\n'
            'Venue: {venue_name} ({address})\n'
            'Directions: {location_link}'
        ),
    },
}


def _extract_host_names(category: str, fields: Mapping[str, str], lang: str) -> str:
    if category == 'wedding':
        groom = (fields.get('groomName') or '').strip()
        bride = (fields.get('brideName') or '').strip()
        if groom and bride:
            return f'{groom} & {bride}'
        return groom or bride
    if category == 'graduation':
        return (fields.get('graduateName') or '').strip()
    if category == 'exhibition':
        return (fields.get('organizerName') or '').strip()
    host = (fields.get('hostName') or '').strip()
    return host or ('أصحاب الدعوة' if lang == 'ar' else 'Event Host')


def _compute_location_link(event_ctx: EventRenderContext) -> Optional[str]:
    lat = event_ctx.latitude
    lng = event_ctx.longitude
    if lat is None or lng is None:
        return None
    if float(lat) == 0.0 and float(lng) == 0.0:
        return None
    urls = build_directions_urls(float(lat), float(lng), event_ctx.place_id or None)
    return urls.get('directions_url_google')


def event_to_render_context(event, lang: str = 'ar') -> EventRenderContext:
    venue = getattr(event, 'venue', None)
    lat = float(venue.latitude) if (venue and venue.latitude is not None) else None
    lng = float(venue.longitude) if (venue and venue.longitude is not None) else None
    return EventRenderContext(
        event_id=event.id,
        title=event.title,
        date=event.date,
        ends_at=getattr(event, 'ends_at', None),
        venue_name=venue.name if venue else (getattr(event, 'venue_name', '') or ''),
        venue_address=venue.address if venue else (getattr(event, 'venue_address', '') or ''),
        city=(venue.city if venue else '') or '',
        latitude=lat,
        longitude=lng,
        place_id=(venue.place_id if venue else '') or '',
        access_mode=getattr(event, 'access_mode', 'personal_invites'),
        lang=lang,
    )


def render_message_with_warnings(
    event,
    guest=None,
    *,
    config: Optional[Mapping] = None,
    sample_guest_name: Optional[str] = None,
) -> Tuple[str, List[dict]]:
    """
    Server-side single source of truth for invitation message composition.
    Returns (rendered_text, warnings_list).
    """
    warnings: List[dict] = []
    cfg = config if config is not None else (getattr(event, 'invitation_config', None) or {})
    lang = (cfg.get('message_lang') or 'ar').lower()
    if lang not in ('ar', 'en'):
        lang = 'ar'

    template_id = cfg.get('template_id') or 'general_classic_arabesque'
    category = 'general'
    try:
        layout = get_template_layout(str(template_id))
        category = layout.get('category', 'general')
    except ValueError:
        category = 'general'

    fields = cfg.get('fields') or {}
    ctx = event if isinstance(event, EventRenderContext) else event_to_render_context(event, lang=lang)

    raw_template = (cfg.get('message_text') or '').strip()
    if raw_template:
        validate_message_placeholders(raw_template)
        tmpl = raw_template
    else:
        tmpl = CATEGORY_DEFAULT_MESSAGES.get(category, CATEGORY_DEFAULT_MESSAGES['general'])[lang]

    location_link = _compute_location_link(ctx)
    if not location_link and '{location_link}' in tmpl:
        warnings.append({
            'code': 'venue_no_location',
            'message': 'Venue has no GPS coordinates; location link omitted from message.',
        })

    guest_display = sample_guest_name
    if guest is not None:
        guest_display = getattr(guest, 'name', '') or sample_guest_name
    if not guest_display:
        guest_display = 'ضيفنا الكريم' if lang == 'ar' else 'Valued Guest'

    address_parts = [p.strip() for p in (ctx.venue_address, ctx.city) if p and p.strip()]
    values = {
        'event_title': ctx.title or fields.get('eventTitle') or fields.get('exhibitionTitle') or '',
        'guest_name': guest_display,
        'date': format_event_date(ctx),
        'time': format_event_time(ctx),
        'venue_name': ctx.venue_name,
        'address': '، '.join(address_parts) if lang == 'ar' else ', '.join(address_parts),
        'location_link': location_link or '',
        'host_names': _extract_host_names(category, fields, lang),
    }

    # If location_link is empty, strip any dedicated "label: {location_link}" line cleanly
    if not location_link:
        cleaned_lines = []
        for line in tmpl.splitlines():
            if '{location_link}' in line and not re.sub(r'\{location_link\}', '', line).strip(' :—-الموقعDirections'):
                continue
            cleaned_lines.append(line)
        tmpl = '\n'.join(cleaned_lines)

    rendered = tmpl.format(**values)
    # Clean leftover empty parentheses if address was empty
    rendered = re.sub(r'\s*\(\s*\)', '', rendered).strip()
    return rendered, warnings


def render_message(event, guest=None, *, config: Optional[Mapping] = None) -> str:
    text, _ = render_message_with_warnings(event, guest=guest, config=config)
    return text
