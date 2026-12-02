from io import BytesIO
from functools import lru_cache
from typing import Dict, List, Mapping, Optional, Tuple

import qrcode
from PIL import Image, ImageDraw, ImageFont

from .catalog import TEMPLATES_DIR, get_palette_for_template, get_template_layout
from .ports import CardRenderer, EventRenderContext
from .shaping import contains_arabic, get_shaping_engine, load_font, prepare_line_for_draw

DEFAULT_PASS_HONORIFIC_AR = 'تشريفكم يسعدنا ويزيد الحفل بهاءً'
DEFAULT_PASS_HONORIFIC_EN = 'Your presence is our greatest honor'

AR_DAYS = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد']
AR_MONTHS = [
    '', 'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
]


@lru_cache(maxsize=12)
def _load_background_image(bg_path_str: str) -> Image.Image:
    with Image.open(bg_path_str) as im:
        return im.convert('RGB').copy()


def format_event_date(event: EventRenderContext) -> str:
    dt = event.date
    if (event.lang or 'ar').lower().startswith('en'):
        return dt.strftime('%A, %d %B %Y')
    day_name = AR_DAYS[dt.weekday()]
    month_name = AR_MONTHS[dt.month]
    return f'{day_name}، {dt.day} {month_name} {dt.year}'


def format_event_time(event: EventRenderContext) -> str:
    dt = event.date
    hour24 = dt.hour
    minute = dt.minute
    if (event.lang or 'ar').lower().startswith('en'):
        suffix = 'AM' if hour24 < 12 else 'PM'
        h12 = hour24 % 12 or 12
        return f'{h12}:{minute:02d} {suffix}'
    suffix = 'صباحاً' if hour24 < 12 else 'مساءً'
    h12 = hour24 % 12 or 12
    return f'الساعة {h12}:{minute:02d} {suffix}'


def _resolve_color(color_spec: str, palette: dict) -> Tuple[int, int, int]:
    colors_map = palette.get('colors') or {}
    if color_spec.startswith('@'):
        key = color_spec[1:]
        hex_val = colors_map.get(key) or palette.get('swatch_hex') or '#1C1B18'
    else:
        hex_val = color_spec
    h = hex_val.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def _resolve_element_text(
    source: str,
    fields: Mapping[str, str],
    field_specs: Mapping[str, dict],
    event: EventRenderContext,
    guest_name: Optional[str],
) -> str:
    if source.startswith('literal:'):
        return source[len('literal:'):]

    if source == 'guest_name':
        if guest_name is not None and str(guest_name).strip():
            return str(guest_name).strip()
        if (event.lang or 'ar').lower().startswith('en'):
            return DEFAULT_PASS_HONORIFIC_EN
        return DEFAULT_PASS_HONORIFIC_AR

    if source == 'couple_names':
        groom = (fields.get('groomName') or '').strip()
        bride = (fields.get('brideName') or '').strip()
        if groom and bride:
            return f'{groom}  &  {bride}'
        return groom or bride

    if source == 'venue_name':
        return (event.venue_name or '').strip()

    if source == 'date':
        return format_event_date(event)

    if source == 'time':
        return format_event_time(event)

    if source == 'location_line':
        parts = [p.strip() for p in (event.venue_address, event.city) if p and p.strip()]
        return ' — '.join(parts)

    # Regular editable field with catalog default fallback
    val = fields.get(source)
    if val is not None and str(val).strip():
        return str(val).strip()
    spec = field_specs.get(source) or {}
    return str(spec.get('default') or '').strip()


def _measure_line_width(
    draw: ImageDraw.ImageDraw,
    line: str,
    font: ImageFont.FreeTypeFont,
    *,
    use_raqm: bool,
) -> float:
    prepared, direction = prepare_line_for_draw(line, use_raqm=use_raqm)
    if not prepared:
        return 0.0
    kwargs = {'font': font}
    if direction:
        kwargs['direction'] = direction
    bbox = draw.textbbox((0, 0), prepared, **kwargs)
    return float(max(0, bbox[2] - bbox[0]))


def _wrap_text_to_width(
    draw: ImageDraw.ImageDraw,
    text: str,
    font: ImageFont.FreeTypeFont,
    max_width: float,
    *,
    use_raqm: bool,
) -> List[str]:
    paragraphs = text.splitlines() or [text]
    lines: List[str] = []

    for para in paragraphs:
        words = para.split()
        if not words:
            continue
        current = ''
        for word in words:
            candidate = word if not current else f'{current} {word}'
            if _measure_line_width(draw, candidate, font, use_raqm=use_raqm) <= max_width:
                current = candidate
                continue

            if current:
                lines.append(current)
                current = ''

            # Word itself fits on a fresh line?
            if _measure_line_width(draw, word, font, use_raqm=use_raqm) <= max_width:
                current = word
            else:
                # Hard-wrap unbroken very long tokens character by character
                chunk = ''
                for ch in word:
                    test_chunk = f'{chunk}{ch}'
                    if _measure_line_width(draw, test_chunk, font, use_raqm=use_raqm) <= max_width or not chunk:
                        chunk = test_chunk
                    else:
                        lines.append(chunk)
                        chunk = ch
                if chunk:
                    current = chunk

        if current:
            lines.append(current)

    return lines


def _fit_text_in_box(
    draw: ImageDraw.ImageDraw,
    text: str,
    font_name: str,
    max_size: int,
    min_size: int,
    box_w: float,
    box_h: float,
    max_lines: int,
    line_height: float,
    *,
    use_raqm: bool,
) -> Tuple[ImageFont.FreeTypeFont, List[str], int]:
    """
    Finds the largest font size in [min_size, max_size] where wrapped lines fit inside (box_w, box_h)
    and within max_lines. Falls back cleanly with ellipsis only if text exceeds even min_size.
    """
    hi = max(8, int(max_size))
    lo = max(8, min(hi, int(min_size)))
    step = 2 if (hi - lo) >= 6 else 1

    best_font = load_font(font_name, lo, use_raqm=use_raqm)
    best_lines: List[str] = []
    best_size = lo

    for sz in range(hi, lo - 1, -step):
        font = load_font(font_name, sz, use_raqm=use_raqm)
        wrapped = _wrap_text_to_width(draw, text, font, box_w, use_raqm=use_raqm)
        line_px = max(1.0, sz * line_height)
        total_h = len(wrapped) * line_px
        if len(wrapped) <= max_lines and total_h <= box_h:
            return font, wrapped, sz

    # Clamp to min_size & fit inside max_lines / box_h with ellipsis
    best_font = load_font(font_name, lo, use_raqm=use_raqm)
    wrapped = _wrap_text_to_width(draw, text, best_font, box_w, use_raqm=use_raqm)
    allowed_lines = max(1, min(max_lines, int(box_h // max(1.0, lo * line_height)) or 1))
    if len(wrapped) > allowed_lines:
        clamped = wrapped[:allowed_lines]
        last = clamped[-1]
        while last and _measure_line_width(draw, f'{last}…', best_font, use_raqm=use_raqm) > box_w:
            last = last[:-1]
        clamped[-1] = f'{last.rstrip()}…' if last else '…'
        best_lines = clamped
    else:
        best_lines = wrapped
    return best_font, best_lines, best_size


class PillowCardRenderer(CardRenderer):
    """
    Pure Pillow invitation card renderer using RAQM (when available) or arabic-reshaper/bidi fallback.
    Completely free of Django DB/ORM access for fast deterministic synthesis.
    """

    def __init__(self, *, use_raqm: Optional[bool] = None):
        if use_raqm is None:
            self.use_raqm = get_shaping_engine() == 'raqm'
        else:
            self.use_raqm = bool(use_raqm)

    def render_card(
        self,
        template_id: str,
        palette_id: str,
        fields: Mapping[str, str],
        event: EventRenderContext,
        *,
        qr_payload: str,
        guest_name: Optional[str] = None,
        scale: float = 1.0,
    ) -> bytes:
        layout = get_template_layout(template_id)
        palette = get_palette_for_template(layout, palette_id)
        canvas_w = int(round(layout['canvas']['width'] * scale))
        canvas_h = int(round(layout['canvas']['height'] * scale))

        bg_path = TEMPLATES_DIR / template_id / palette['background']
        img = _load_background_image(str(bg_path)).copy()
        if (img.width, img.height) != (canvas_w, canvas_h):
            img = img.resize((canvas_w, canvas_h), Image.Resampling.BILINEAR)

        draw = ImageDraw.Draw(img)
        field_specs = {f['key']: f for f in layout.get('fields', [])}

        # 1. Draw text elements inside strict bounding boxes
        for elem in layout.get('elements', []):
            if elem.get('type') != 'text':
                continue
            text = _resolve_element_text(
                elem['source'], fields, field_specs, event, guest_name
            )
            if not text:
                continue

            box = elem['box']
            bx = box['x'] * scale
            by = box['y'] * scale
            bw = box['w'] * scale
            bh = box['h'] * scale
            max_sz = int(round(elem['size'] * scale))
            min_sz = int(round(elem.get('min_size', 14) * scale))
            max_lines = int(elem.get('max_lines', 2))
            line_height = float(elem.get('line_height', 1.25))
            color = _resolve_color(elem.get('color', '@primary'), palette)
            align = elem.get('align', 'center')

            font, lines, chosen_sz = _fit_text_in_box(
                draw,
                text,
                elem.get('font', 'Cairo-Regular.ttf'),
                max_sz,
                min_sz,
                bw,
                bh,
                max_lines,
                line_height,
                use_raqm=self.use_raqm,
            )

            line_step = chosen_sz * line_height
            total_text_h = len(lines) * line_step
            start_y = by + max(0.0, (bh - total_text_h) / 2.0)

            for idx, line in enumerate(lines):
                prepared, direction = prepare_line_for_draw(line, use_raqm=self.use_raqm)
                kwargs = {'font': font}
                if direction:
                    kwargs['direction'] = direction
                bbox = draw.textbbox((0, 0), prepared, **kwargs)
                text_w = bbox[2] - bbox[0]

                if align == 'left':
                    px = bx - bbox[0]
                elif align == 'right':
                    px = (bx + bw) - text_w - bbox[0]
                else:
                    px = bx + (bw - text_w) / 2.0 - bbox[0]

                py = start_y + (idx * line_step) - bbox[1] * 0.25
                draw.text((px, py), prepared, fill=color, **kwargs)

        # 2. Draw crisp QR code with white tile + quiet zone + ECC Q
        qr_spec = layout['qr']
        qx = int(round(qr_spec['x'] * scale))
        qy = int(round(qr_spec['y'] * scale))
        qsize = int(round(qr_spec['size'] * scale))
        quiet_zone = int(qr_spec.get('quiet_zone', 4))

        qr = qrcode.QRCode(
            version=None,
            error_correction=qrcode.constants.ERROR_CORRECT_Q,
            box_size=max(4, int(round(10 * scale))),
            border=quiet_zone,
        )
        qr.add_data(qr_payload)
        qr.make(fit=True)
        qr_img = qr.make_image(
            fill_color=qr_spec.get('fg', '#000000'),
            back_color=qr_spec.get('bg', '#FFFFFF'),
        ).convert('RGB')
        qr_img = qr_img.resize((qsize, qsize), Image.Resampling.NEAREST)
        img.paste(qr_img, (qx, qy))

        buf = BytesIO()
        img.save(buf, format='PNG', compress_level=6)
        return buf.getvalue()
