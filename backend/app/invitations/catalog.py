import hashlib
import json
from functools import lru_cache
from pathlib import Path
from typing import Dict, List, Optional, Tuple

INVITATIONS_DIR = Path(__file__).resolve().parent
TEMPLATES_DIR = INVITATIONS_DIR / 'templates'
FONTS_DIR = INVITATIONS_DIR / 'fonts'

MIN_QR_WIDTH_RATIO = 0.28


class TemplateNotFoundError(ValueError):
    pass


@lru_cache(maxsize=1)
def get_catalog() -> dict:
    catalog_path = TEMPLATES_DIR / 'catalog.json'
    return json.loads(catalog_path.read_text(encoding='utf-8'))


@lru_cache(maxsize=32)
def get_template_layout(template_id: str) -> dict:
    layout_path = TEMPLATES_DIR / template_id / 'layout.json'
    if not layout_path.is_file():
        raise TemplateNotFoundError(f"Unknown invitation template '{template_id}'.")
    return json.loads(layout_path.read_text(encoding='utf-8'))


@lru_cache(maxsize=1)
def get_catalog_etag() -> str:
    h = hashlib.sha256()
    catalog_path = TEMPLATES_DIR / 'catalog.json'
    if catalog_path.is_file():
        h.update(catalog_path.read_bytes())
    for item in get_catalog().get('templates', []):
        tid = item['id']
        layout_path = TEMPLATES_DIR / tid / 'layout.json'
        if layout_path.is_file():
            h.update(layout_path.read_bytes())
    return f'"{h.hexdigest()[:24]}"'


def get_template_summary(template_id: str) -> Optional[dict]:
    for tmpl in get_catalog().get('templates', []):
        if tmpl['id'] == template_id:
            return tmpl
    return None


def get_palette_for_template(layout: dict, palette_id: Optional[str] = None) -> dict:
    palettes = layout.get('palettes', [])
    if not palettes:
        raise ValueError(f"Template '{layout.get('id')}' defines no palettes.")
    if not palette_id:
        return palettes[0]
    for pal in palettes:
        if pal['id'] == palette_id:
            return pal
    raise ValueError(
        f"Invalid palette_id '{palette_id}' for template '{layout.get('id')}'."
    )


def _rects_overlap(a: Tuple[float, float, float, float], b: Tuple[float, float, float, float]) -> bool:
    ax1, ay1, ax2, ay2 = a
    bx1, by1, bx2, by2 = b
    return ax1 < bx2 and ax2 > bx1 and ay1 < by2 and ay2 > by1


def validate_template_layout(layout: dict, template_dir: Optional[Path] = None) -> List[str]:
    """
    Validates a template layout dictionary against MARASAM's strict geometry & asset contract:
    - schema == 1, canvas 1080x1620
    - QR block present, size >= 28% canvas width, inside canvas, #FFFFFF bg + quiet_zone >= 4,
      #000000 fg, ECC == 'Q', no overlap with any text box
    - Required 'guest_name' text element present
    - Referenced fonts, background PNGs, and thumb.png exist
    Returns list of error strings (empty if valid).
    """
    errors: List[str] = []
    tid = layout.get('id', '<unknown>')
    t_dir = template_dir or (TEMPLATES_DIR / str(tid))

    if layout.get('schema') != 1:
        errors.append(f"{tid}: schema must equal 1.")

    canvas = layout.get('canvas') or {}
    cw = canvas.get('width')
    ch = canvas.get('height')
    if cw != 1080 or ch != 1620:
        errors.append(f"{tid}: canvas must be 1080x1620 (got {cw}x{ch}).")
        cw = cw or 1080
        ch = ch or 1620

    # Check QR spec
    qr = layout.get('qr')
    if not isinstance(qr, dict):
        errors.append(f"{tid}: missing qr specification.")
        qr_rect = None
    else:
        qx = qr.get('x', 0)
        qy = qr.get('y', 0)
        qsize = qr.get('size', 0)
        qzone = qr.get('quiet_zone', 0)
        qfg = str(qr.get('fg', '')).upper()
        qbg = str(qr.get('bg', '')).upper()
        qecc = str(qr.get('ecc', '')).upper()

        if qsize < MIN_QR_WIDTH_RATIO * cw:
            errors.append(f"{tid}: qr size {qsize} < 28% of canvas width ({MIN_QR_WIDTH_RATIO * cw}).")
        if qx < 0 or qy < 0 or (qx + qsize) > cw or (qy + qsize) > ch:
            errors.append(f"{tid}: qr box extends outside canvas.")
        if qzone < 4:
            errors.append(f"{tid}: qr quiet_zone must be >= 4 modules.")
        if qfg != '#000000' or qbg != '#FFFFFF':
            errors.append(f"{tid}: qr must use fg=#000000 and bg=#FFFFFF.")
        if qecc != 'Q':
            errors.append(f"{tid}: qr ecc must be 'Q'.")
        qr_rect = (qx, qy, qx + qsize, qy + qsize)

    # Check elements & overlap
    elements = layout.get('elements') or []
    has_guest_name = False
    for elem in elements:
        eid = elem.get('id', '?')
        if elem.get('source') == 'guest_name':
            has_guest_name = True
        box = elem.get('box') or {}
        bx, by, bw, bh = box.get('x', -1), box.get('y', -1), box.get('w', 0), box.get('h', 0)
        if bx < 0 or by < 0 or bw <= 0 or bh <= 0 or (bx + bw) > cw or (by + bh) > ch:
            errors.append(f"{tid}.{eid}: element box out of canvas bounds.")
        if qr_rect is not None and _rects_overlap((bx, by, bx + bw, by + bh), qr_rect):
            errors.append(f"{tid}.{eid}: overlaps QR area.")
        font_name = elem.get('font', '')
        if font_name and not (FONTS_DIR / font_name).is_file():
            errors.append(f"{tid}.{eid}: missing bundled font '{font_name}'.")

    if not has_guest_name:
        errors.append(f"{tid}: missing required 'guest_name' element for personal invite cards.")

    # Check asset files
    if not (t_dir / 'thumb.png').is_file():
        errors.append(f"{tid}: missing thumb.png.")
    for pal in layout.get('palettes', []):
        bg = pal.get('background', '')
        if not bg or not (t_dir / bg).is_file():
            errors.append(f"{tid}: missing background file '{bg}' for palette '{pal.get('id')}'.")

    return errors
