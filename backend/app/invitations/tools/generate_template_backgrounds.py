"""
Deterministic Pillow script that builds the MARASAM built-in static template catalog:
- 4 categories (wedding, graduation, general, exhibition) x 2 templates x 3 palettes
- 1080x1620 background PNGs, 360x540 thumbnails, layout.json (schema=1), and catalog.json.

Run from backend/app/:
    python invitations/tools/generate_template_backgrounds.py
"""
import json
import math
from pathlib import Path
from typing import Dict, List, Tuple

from PIL import Image, ImageDraw

BASE_DIR = Path(__file__).resolve().parents[1]
TEMPLATES_DIR = BASE_DIR / 'templates'
CANVAS_W = 1080
CANVAS_H = 1620
THUMB_W = 360
THUMB_H = 540


def _hex_to_rgb(hex_color: str) -> Tuple[int, int, int]:
    h = hex_color.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def _lerp_color(c1: Tuple[int, int, int], c2: Tuple[int, int, int], t: float) -> Tuple[int, int, int]:
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
    )


def _draw_vertical_gradient(w: int, h: int, top_hex: str, bottom_hex: str) -> Image.Image:
    c1 = _hex_to_rgb(top_hex)
    c2 = _hex_to_rgb(bottom_hex)
    # Draw gradient in 1px wide strip then resize cleanly (very fast + smooth)
    strip = Image.new('RGB', (1, h))
    px = strip.load()
    for y in range(h):
        px[0, y] = _lerp_color(c1, c2, y / max(1, h - 1))
    return strip.resize((w, h), Image.Resampling.BILINEAR)


def _draw_radial_glow(img: Image.Image, center: Tuple[int, int], radius: int, color_hex: str, max_alpha: int) -> None:
    overlay = Image.new('RGBA', img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    r, g, b = _hex_to_rgb(color_hex)
    steps = 16
    for i in range(steps, 0, -1):
        frac = i / steps
        rad = int(radius * frac)
        alpha = int(max_alpha * ((1.0 - frac) ** 2))
        if alpha <= 0:
            continue
        cx, cy = center
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(r, g, b, alpha))
    merged = Image.alpha_composite(img.convert('RGBA'), overlay)
    img.paste(merged.convert('RGB'))


def _draw_arch_frame(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    # Outer rectilinear frame safely in margin 0..56 / 1024..1080
    draw.rectangle([34, 34, CANVAS_W - 34, CANVAS_H - 34], outline=accent, width=3)
    draw.rectangle([46, 46, CANVAS_W - 46, CANVAS_H - 46], outline=secondary, width=1)
    # Corner rosettes (8-point geometric stars inside corner boxes)
    for cx, cy in [(46, 46), (CANVAS_W - 46, 46), (46, CANVAS_H - 46), (CANVAS_W - 46, CANVAS_H - 46)]:
        for angle_deg in (0, 45):
            rad = math.radians(angle_deg)
            dx = int(14 * math.cos(rad))
            dy = int(14 * math.sin(rad))
            draw.line([cx - dx, cy - dy, cx + dx, cy + dy], fill=accent, width=2)
    # Subtle top scalloped crown accent strictly above y=88
    draw.arc([290, 56, CANVAS_W - 290, 128], start=180, end=360, fill=accent, width=2)


def _draw_botanical_frame(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    draw.rectangle([38, 38, CANVAS_W - 38, CANVAS_H - 38], outline=secondary, width=2)
    # Corner botanical leaf clusters inside margin (<= 58px from edges)
    corners = [(56, 56, 1, 1), (CANVAS_W - 56, 56, -1, 1), (56, CANVAS_H - 56, 1, -1), (CANVAS_W - 56, CANVAS_H - 56, -1, -1)]
    for cx, cy, sx, sy in corners:
        for i in range(4):
            lx = cx + sx * (i * 18)
            ly = cy + sy * 4
            draw.ellipse([lx - 10, ly - 5, lx + 10, ly + 5], outline=accent, width=2)
            vx = cx + sx * 4
            vy = cy + sy * (i * 18)
            draw.ellipse([vx - 5, vy - 10, vx + 5, vy + 10], outline=accent, width=2)


def _draw_laurel_frame(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    draw.rectangle([32, 32, CANVAS_W - 32, CANVAS_H - 32], outline=accent, width=4)
    draw.rectangle([48, 48, CANVAS_W - 48, CANVAS_H - 48], outline=secondary, width=1)
    # Top emblem laurel dots strictly inside y=54..84
    for offset in range(-120, 121, 24):
        cx = CANVAS_W // 2 + offset
        cy = 68 + int(10 * math.cos(offset / 60.0))
        r = 5 if offset == 0 else 3
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=accent)


def _draw_modern_crest(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    draw.rectangle([36, 36, CANVAS_W - 36, CANVAS_H - 36], outline=secondary, width=2)
    # Stepped corner brackets
    L = 44
    for cx, cy, sx, sy in [(36, 36, 1, 1), (CANVAS_W - 36, 36, -1, 1), (36, CANVAS_H - 36, 1, -1), (CANVAS_W - 36, CANVAS_H - 36, -1, -1)]:
        draw.line([cx, cy, cx + sx * L, cy], fill=accent, width=5)
        draw.line([cx, cy, cx, cy + sy * L], fill=accent, width=5)
    # Minimal top diamond
    cx = CANVAS_W // 2
    draw.polygon([(cx, 54), (cx + 14, 68), (cx, 82), (cx - 14, 68)], outline=accent, fill=secondary)


def _draw_arabesque_frame(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    draw.rectangle([36, 36, CANVAS_W - 36, CANVAS_H - 36], outline=accent, width=3)
    draw.rectangle([50, 50, CANVAS_W - 50, CANVAS_H - 50], outline=secondary, width=1)
    # Repeating side margin diamonds (x=22 and x=1058)
    for y in range(140, CANVAS_H - 120, 90):
        for x in (22, CANVAS_W - 22):
            draw.polygon([(x, y - 6), (x + 6, y), (x, y + 6), (x - 6, y)], fill=accent)


def _draw_minimal_sleek(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    # Subtle top & bottom architectural ribbon + hairline frame
    draw.rectangle([0, 0, CANVAS_W, 18], fill=accent)
    draw.rectangle([0, CANVAS_H - 18, CANVAS_W, CANVAS_H], fill=accent)
    draw.rectangle([42, 42, CANVAS_W - 42, CANVAS_H - 42], outline=secondary, width=1)


def _draw_geometric_grid(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    # Subtle margin grid rails
    for x in (24, 36, CANVAS_W - 36, CANVAS_W - 24):
        draw.line([x, 48, x, CANVAS_H - 48], fill=secondary, width=1)
    draw.rectangle([48, 36, CANVAS_W - 48, 44], fill=accent)
    draw.rectangle([48, CANVAS_H - 44, CANVAS_W - 48, CANVAS_H - 36], fill=accent)


def _draw_executive_frame(draw: ImageDraw.ImageDraw, accent: Tuple[int, int, int], secondary: Tuple[int, int, int]) -> None:
    draw.rectangle([30, 30, CANVAS_W - 30, CANVAS_H - 30], outline=accent, width=3)
    draw.line([80, 1098, CANVAS_W - 80, 1098], fill=secondary, width=2)


MOTIF_DRAWERS = {
    'arch': _draw_arch_frame,
    'botanical': _draw_botanical_frame,
    'laurel': _draw_laurel_frame,
    'crest': _draw_modern_crest,
    'arabesque': _draw_arabesque_frame,
    'minimal': _draw_minimal_sleek,
    'grid': _draw_geometric_grid,
    'executive': _draw_executive_frame,
}


CATEGORY_FIELDS: Dict[str, List[dict]] = {
    'wedding': [
        {'key': 'groomName', 'label_ar': 'اسم العريس', 'label_en': 'Groom Name', 'required': True, 'max_length': 60, 'default': ''},
        {'key': 'brideName', 'label_ar': 'اسم العروس', 'label_en': 'Bride Name', 'required': True, 'max_length': 60, 'default': ''},
        {'key': 'familyLine', 'label_ar': 'اسم العائلة', 'label_en': 'Family Name / Line', 'required': False, 'max_length': 80, 'default': ''},
        {'key': 'headline', 'label_ar': 'العبارة الافتتاحية', 'label_en': 'Opening Blessing', 'required': False, 'max_length': 100, 'default': 'بارك الله لكما وبارك عليكما وجمع بينكما في خير'},
        {'key': 'extraNote', 'label_ar': 'ملاحظة إضافية', 'label_en': 'Extra Note', 'required': False, 'max_length': 120, 'default': ''},
    ],
    'graduation': [
        {'key': 'graduateName', 'label_ar': 'اسم الخريج / الخريجة', 'label_en': 'Graduate Name', 'required': True, 'max_length': 60, 'default': ''},
        {'key': 'degreeOrMajor', 'label_ar': 'التخصص أو الدرجة العلمية', 'label_en': 'Degree or Major', 'required': False, 'max_length': 80, 'default': ''},
        {'key': 'institution', 'label_ar': 'الجامعة أو المؤسسة', 'label_en': 'University / Institution', 'required': False, 'max_length': 80, 'default': ''},
        {'key': 'extraNote', 'label_ar': 'ملاحظة إضافية', 'label_en': 'Extra Note', 'required': False, 'max_length': 120, 'default': ''},
    ],
    'general': [
        {'key': 'eventTitle', 'label_ar': 'عنوان الفعالية', 'label_en': 'Event Title', 'required': True, 'max_length': 80, 'default': ''},
        {'key': 'hostName', 'label_ar': 'اسم الداعي / المضيف', 'label_en': 'Host Name', 'required': False, 'max_length': 80, 'default': ''},
        {'key': 'subtitle', 'label_ar': 'وصف مختصر', 'label_en': 'Subtitle', 'required': False, 'max_length': 120, 'default': ''},
    ],
    'exhibition': [
        {'key': 'exhibitionTitle', 'label_ar': 'عنوان المعرض', 'label_en': 'Exhibition Title', 'required': True, 'max_length': 80, 'default': ''},
        {'key': 'organizerName', 'label_ar': 'الجهة المنظمة', 'label_en': 'Organizer Name', 'required': False, 'max_length': 80, 'default': ''},
        {'key': 'tagline', 'label_ar': 'الشعار اللفظي', 'label_en': 'Tagline', 'required': False, 'max_length': 120, 'default': ''},
    ],
}


def _build_elements(category: str, font_primary: str, font_title: str) -> List[dict]:
    if category == 'wedding':
        top_elements = [
            {'id': 'headline', 'type': 'text', 'source': 'headline', 'box': {'x': 96, 'y': 110, 'w': 888, 'h': 84}, 'font': font_title, 'size': 34, 'min_size': 20, 'color': '@accent', 'align': 'center', 'max_lines': 2, 'line_height': 1.3},
            {'id': 'couple_names', 'type': 'text', 'source': 'couple_names', 'box': {'x': 96, 'y': 210, 'w': 888, 'h': 185}, 'font': font_title, 'size': 62, 'min_size': 26, 'color': '@primary', 'align': 'center', 'max_lines': 3, 'line_height': 1.25},
            {'id': 'family_line', 'type': 'text', 'source': 'familyLine', 'box': {'x': 96, 'y': 405, 'w': 888, 'h': 88}, 'font': font_primary, 'size': 32, 'min_size': 18, 'color': '@muted', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'extra_note', 'type': 'text', 'source': 'extraNote', 'box': {'x': 96, 'y': 505, 'w': 888, 'h': 96}, 'font': font_primary, 'size': 26, 'min_size': 16, 'color': '@muted', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
        ]
    elif category == 'graduation':
        top_elements = [
            {'id': 'grad_header', 'type': 'text', 'source': 'literal:حفل التخرج', 'box': {'x': 96, 'y': 112, 'w': 888, 'h': 74}, 'font': font_title, 'size': 34, 'min_size': 22, 'color': '@accent', 'align': 'center', 'max_lines': 1, 'line_height': 1.2},
            {'id': 'graduate_name', 'type': 'text', 'source': 'graduateName', 'box': {'x': 96, 'y': 206, 'w': 888, 'h': 165}, 'font': font_title, 'size': 64, 'min_size': 28, 'color': '@primary', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'degree_major', 'type': 'text', 'source': 'degreeOrMajor', 'box': {'x': 96, 'y': 386, 'w': 888, 'h': 88}, 'font': font_primary, 'size': 32, 'min_size': 18, 'color': '@accent', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'institution', 'type': 'text', 'source': 'institution', 'box': {'x': 96, 'y': 482, 'w': 888, 'h': 64}, 'font': font_primary, 'size': 28, 'min_size': 18, 'color': '@muted', 'align': 'center', 'max_lines': 1, 'line_height': 1.2},
            {'id': 'extra_note', 'type': 'text', 'source': 'extraNote', 'box': {'x': 96, 'y': 554, 'w': 888, 'h': 62}, 'font': font_primary, 'size': 24, 'min_size': 16, 'color': '@muted', 'align': 'center', 'max_lines': 2, 'line_height': 1.2},
        ]
    elif category == 'general':
        top_elements = [
            {'id': 'host_name', 'type': 'text', 'source': 'hostName', 'box': {'x': 96, 'y': 116, 'w': 888, 'h': 78}, 'font': font_primary, 'size': 32, 'min_size': 18, 'color': '@accent', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'event_title', 'type': 'text', 'source': 'eventTitle', 'box': {'x': 96, 'y': 210, 'w': 888, 'h': 175}, 'font': font_title, 'size': 62, 'min_size': 28, 'color': '@primary', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'subtitle', 'type': 'text', 'source': 'subtitle', 'box': {'x': 96, 'y': 405, 'w': 888, 'h': 140}, 'font': font_primary, 'size': 30, 'min_size': 18, 'color': '@muted', 'align': 'center', 'max_lines': 3, 'line_height': 1.3},
        ]
    else:  # exhibition
        top_elements = [
            {'id': 'organizer_name', 'type': 'text', 'source': 'organizerName', 'box': {'x': 96, 'y': 116, 'w': 888, 'h': 78}, 'font': font_primary, 'size': 30, 'min_size': 18, 'color': '@accent', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'exhibition_title', 'type': 'text', 'source': 'exhibitionTitle', 'box': {'x': 96, 'y': 210, 'w': 888, 'h': 175}, 'font': font_title, 'size': 60, 'min_size': 28, 'color': '@primary', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
            {'id': 'tagline', 'type': 'text', 'source': 'tagline', 'box': {'x': 96, 'y': 405, 'w': 888, 'h': 140}, 'font': font_primary, 'size': 30, 'min_size': 18, 'color': '@muted', 'align': 'center', 'max_lines': 3, 'line_height': 1.3},
        ]

    # Shared non-overlapping auto-metadata + guest_name block above QR stage (ends at y=1085)
    common_elements = [
        {'id': 'venue_name', 'type': 'text', 'source': 'venue_name', 'box': {'x': 96, 'y': 635, 'w': 888, 'h': 82}, 'font': font_title, 'size': 36, 'min_size': 20, 'color': '@primary', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
        {'id': 'date', 'type': 'text', 'source': 'date', 'box': {'x': 96, 'y': 726, 'w': 888, 'h': 64}, 'font': font_primary, 'size': 30, 'min_size': 18, 'color': '@accent', 'align': 'center', 'max_lines': 1, 'line_height': 1.2},
        {'id': 'time', 'type': 'text', 'source': 'time', 'box': {'x': 96, 'y': 796, 'w': 888, 'h': 60}, 'font': font_primary, 'size': 28, 'min_size': 18, 'color': '@muted', 'align': 'center', 'max_lines': 1, 'line_height': 1.2},
        {'id': 'location_line', 'type': 'text', 'source': 'location_line', 'box': {'x': 96, 'y': 866, 'w': 888, 'h': 84}, 'font': font_primary, 'size': 25, 'min_size': 16, 'color': '@muted', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
        {'id': 'guest_name', 'type': 'text', 'source': 'guest_name', 'box': {'x': 96, 'y': 972, 'w': 888, 'h': 102}, 'font': font_title, 'size': 40, 'min_size': 22, 'color': '@accent', 'align': 'center', 'max_lines': 2, 'line_height': 1.25},
    ]
    return top_elements + common_elements


TEMPLATE_SPECS = [
    {
        'id': 'wedding_royal_arch',
        'category': 'wedding',
        'name_ar': 'القوس الملكي',
        'name_en': 'Royal Arch',
        'motif': 'arch',
        'font_primary': 'Amiri-Regular.ttf',
        'font_title': 'Amiri-Bold.ttf',
        'palettes': [
            {'id': 'ivory_gold', 'label_ar': 'عاجي وذهبي', 'label_en': 'Ivory & Gold', 'bg_top': '#FBF8F1', 'bg_bottom': '#EFE6D5', 'accent': '#A67C2E', 'secondary': '#D4B87A', 'primary': '#1E1B16', 'muted': '#5C5346', 'glow': '#FFFDF7'},
            {'id': 'emerald_gold', 'label_ar': 'زمردي وذهبي', 'label_en': 'Emerald & Gold', 'bg_top': '#0E3A2F', 'bg_bottom': '#07221B', 'accent': '#E5C158', 'secondary': '#7A9E8E', 'primary': '#FAF6EE', 'muted': '#CBD8D1', 'glow': '#1B5E4D'},
            {'id': 'midnight_gold', 'label_ar': 'كحلي ليلي وذهبي', 'label_en': 'Midnight & Gold', 'bg_top': '#121826', 'bg_bottom': '#090D16', 'accent': '#E6C260', 'secondary': '#4B5E82', 'primary': '#F8FAFC', 'muted': '#CBD5E1', 'glow': '#1F2A44'},
        ],
    },
    {
        'id': 'wedding_floral_botanical',
        'category': 'wedding',
        'name_ar': 'إطار نباتي ناعم',
        'name_en': 'Botanical Wreath',
        'motif': 'botanical',
        'font_primary': 'Amiri-Regular.ttf',
        'font_title': 'Amiri-Bold.ttf',
        'palettes': [
            {'id': 'blush_rose', 'label_ar': 'وردي ناعم', 'label_en': 'Blush Rose', 'bg_top': '#FDF6F6', 'bg_bottom': '#F5E4E6', 'accent': '#9E5463', 'secondary': '#D5A7AF', 'primary': '#2B1B1E', 'muted': '#6A4E54', 'glow': '#FFFFFF'},
            {'id': 'sage_cream', 'label_ar': 'أخضر مريمي', 'label_en': 'Sage & Cream', 'bg_top': '#F6F9F4', 'bg_bottom': '#E6EEE2', 'accent': '#4F6D4B', 'secondary': '#9AB396', 'primary': '#1B241A', 'muted': '#526350', 'glow': '#FFFFFF'},
            {'id': 'burgundy_ivory', 'label_ar': 'عنابي وعاجي', 'label_en': 'Burgundy & Ivory', 'bg_top': '#4A1822', 'bg_bottom': '#2C0C13', 'accent': '#F2D6A2', 'secondary': '#A35867', 'primary': '#FDF7EE', 'muted': '#E3C8CC', 'glow': '#6E2534'},
        ],
    },
    {
        'id': 'grad_gold_laurel',
        'category': 'graduation',
        'name_ar': 'أكاليل التفوق الذهبية',
        'name_en': 'Gold Laurel',
        'motif': 'laurel',
        'font_primary': 'Tajawal-Regular.ttf',
        'font_title': 'Tajawal-Bold.ttf',
        'palettes': [
            {'id': 'navy_gold', 'label_ar': 'أزرق ملكي وذهبي', 'label_en': 'Navy & Gold', 'bg_top': '#102040', 'bg_bottom': '#081124', 'accent': '#E5BD52', 'secondary': '#4C6494', 'primary': '#F9FAFB', 'muted': '#CBD5E1', 'glow': '#1D3666'},
            {'id': 'charcoal_silver', 'label_ar': 'فحمي وفضي', 'label_en': 'Charcoal & Silver', 'bg_top': '#212630', 'bg_bottom': '#12151B', 'accent': '#D6DEE8', 'secondary': '#5E687A', 'primary': '#FFFFFF', 'muted': '#B4BECB', 'glow': '#343C4A'},
            {'id': 'cream_gold', 'label_ar': 'كريمي وذهبي', 'label_en': 'Cream & Gold', 'bg_top': '#FCF9F2', 'bg_bottom': '#F0E7D5', 'accent': '#A07424', 'secondary': '#CFB37C', 'primary': '#1C1914', 'muted': '#5E5648', 'glow': '#FFFFFF'},
        ],
    },
    {
        'id': 'grad_modern_crest',
        'category': 'graduation',
        'name_ar': 'الشعار الأكاديمي الحديث',
        'name_en': 'Modern Crest',
        'motif': 'crest',
        'font_primary': 'Tajawal-Regular.ttf',
        'font_title': 'Tajawal-Bold.ttf',
        'palettes': [
            {'id': 'teal_cream', 'label_ar': 'أخضر بترولي', 'label_en': 'Teal & Cream', 'bg_top': '#0E3B3E', 'bg_bottom': '#072224', 'accent': '#E6CFA3', 'secondary': '#467D80', 'primary': '#F9F6F0', 'muted': '#C7DBDC', 'glow': '#18595E'},
            {'id': 'royal_violet', 'label_ar': 'بنفسجي ملكي', 'label_en': 'Royal Violet', 'bg_top': '#261847', 'bg_bottom': '#150C2B', 'accent': '#E8C96D', 'secondary': '#6D54A3', 'primary': '#F8F7FC', 'muted': '#D2CAE6', 'glow': '#3D2770'},
            {'id': 'forest_gold', 'label_ar': 'أخضر غابات وذهبي', 'label_en': 'Forest & Gold', 'bg_top': '#143326', 'bg_bottom': '#0A1C14', 'accent': '#DBB65C', 'secondary': '#4B7A64', 'primary': '#F6FAF7', 'muted': '#C4D9CE', 'glow': '#204F3B'},
        ],
    },
    {
        'id': 'general_classic_arabesque',
        'category': 'general',
        'name_ar': 'الأرابيسك الكلاسيكي',
        'name_en': 'Classic Arabesque',
        'motif': 'arabesque',
        'font_primary': 'Amiri-Regular.ttf',
        'font_title': 'Amiri-Bold.ttf',
        'palettes': [
            {'id': 'sand_bronze', 'label_ar': 'رملي وبرونزي', 'label_en': 'Sand & Bronze', 'bg_top': '#F9F3E8', 'bg_bottom': '#EDE1CC', 'accent': '#8C6034', 'secondary': '#C9AE8B', 'primary': '#221B14', 'muted': '#615242', 'glow': '#FFFFFF'},
            {'id': 'obsidian_gold', 'label_ar': 'أسود مطفي وذهبي', 'label_en': 'Obsidian & Gold', 'bg_top': '#18181B', 'bg_bottom': '#0B0B0D', 'accent': '#E0B85C', 'secondary': '#524938', 'primary': '#F8F7F4', 'muted': '#C4C2BC', 'glow': '#2A2824'},
            {'id': 'pearl_slate', 'label_ar': 'لؤلؤي وأردوازي', 'label_en': 'Pearl & Slate', 'bg_top': '#F5F7FA', 'bg_bottom': '#E4EAF1', 'accent': '#385473', 'secondary': '#9AB0C7', 'primary': '#17212C', 'muted': '#4E6073', 'glow': '#FFFFFF'},
        ],
    },
    {
        'id': 'general_minimal_sleek',
        'category': 'general',
        'name_ar': 'التصميم البسيط الأنيق',
        'name_en': 'Minimal Sleek',
        'motif': 'minimal',
        'font_primary': 'Tajawal-Regular.ttf',
        'font_title': 'Tajawal-Bold.ttf',
        'palettes': [
            {'id': 'offwhite_charcoal', 'label_ar': 'أبيض هادئ وفحمي', 'label_en': 'Off-white & Charcoal', 'bg_top': '#FAFAFA', 'bg_bottom': '#ECEEF1', 'accent': '#2563EB', 'secondary': '#CBD5E1', 'primary': '#111827', 'muted': '#4B5563', 'glow': '#FFFFFF'},
            {'id': 'cobalt_ice', 'label_ar': 'أزرق كوبالت', 'label_en': 'Cobalt & Ice', 'bg_top': '#142B4F', 'bg_bottom': '#0B1930', 'accent': '#93C5FD', 'secondary': '#3B6099', 'primary': '#F8FAFC', 'muted': '#CBD5E1', 'glow': '#1F4278'},
            {'id': 'plum_rose', 'label_ar': 'برقوقي ووردي', 'label_en': 'Plum & Rose', 'bg_top': '#361A35', 'bg_bottom': '#1E0D1D', 'accent': '#F0B6C1', 'secondary': '#7A4677', 'primary': '#FDF7F9', 'muted': '#DEC9D4', 'glow': '#522850'},
        ],
    },
    {
        'id': 'expo_geometric_grid',
        'category': 'exhibition',
        'name_ar': 'الشبكة الهندسية',
        'name_en': 'Geometric Grid',
        'motif': 'grid',
        'font_primary': 'Tajawal-Regular.ttf',
        'font_title': 'Tajawal-Bold.ttf',
        'palettes': [
            {'id': 'slate_cyan', 'label_ar': 'أردوازي وسماوي', 'label_en': 'Slate & Cyan', 'bg_top': '#0F172A', 'bg_bottom': '#060B16', 'accent': '#22D3EE', 'secondary': '#273859', 'primary': '#F8FAFC', 'muted': '#CBD5E1', 'glow': '#162844'},
            {'id': 'ivory_indigo', 'label_ar': 'عاجي ونيلي', 'label_en': 'Ivory & Indigo', 'bg_top': '#F8FAFC', 'bg_bottom': '#E8EEF7', 'accent': '#4338CA', 'secondary': '#C7D2FE', 'primary': '#0F172A', 'muted': '#475569', 'glow': '#FFFFFF'},
            {'id': 'graphite_amber', 'label_ar': 'جرافيت وكهرماني', 'label_en': 'Graphite & Amber', 'bg_top': '#18181B', 'bg_bottom': '#0D0D10', 'accent': '#FBBF24', 'secondary': '#3F3F46', 'primary': '#FAFAFA', 'muted': '#D4D4D8', 'glow': '#27272A'},
        ],
    },
    {
        'id': 'expo_executive_dark',
        'category': 'exhibition',
        'name_ar': 'الإطار التنفيذي الفاخر',
        'name_en': 'Executive Frame',
        'motif': 'executive',
        'font_primary': 'Tajawal-Regular.ttf',
        'font_title': 'Tajawal-Bold.ttf',
        'palettes': [
            {'id': 'onyx_gold', 'label_ar': 'أونيكس وذهبي', 'label_en': 'Onyx & Gold', 'bg_top': '#111317', 'bg_bottom': '#07080A', 'accent': '#D9B45A', 'secondary': '#4A4330', 'primary': '#F9FAFB', 'muted': '#D1D5DB', 'glow': '#1E2129'},
            {'id': 'navy_copper', 'label_ar': 'كحلي ونحاسي', 'label_en': 'Navy & Copper', 'bg_top': '#0C1B30', 'bg_bottom': '#060E1B', 'accent': '#E08B5E', 'secondary': '#334C70', 'primary': '#F8FAFC', 'muted': '#CBD5E1', 'glow': '#162F52'},
            {'id': 'warm_stone', 'label_ar': 'حجري دافئ', 'label_en': 'Warm Stone', 'bg_top': '#F3F0EA', 'bg_bottom': '#E3DDD2', 'accent': '#8A5A2B', 'secondary': '#C4B9A7', 'primary': '#1E1D1A', 'muted': '#57534A', 'glow': '#FFFFFF'},
        ],
    },
]

CATEGORIES_META = [
    {'id': 'wedding', 'label_ar': 'فرح', 'label_en': 'Wedding'},
    {'id': 'graduation', 'label_ar': 'تخرج', 'label_en': 'Graduation'},
    {'id': 'general', 'label_ar': 'دعوة عامة', 'label_en': 'General'},
    {'id': 'exhibition', 'label_ar': 'معرض', 'label_en': 'Exhibition'},
]


def generate_all() -> None:
    TEMPLATES_DIR.mkdir(parents=True, exist_ok=True)
    catalog_templates = []

    for spec in TEMPLATE_SPECS:
        t_dir = TEMPLATES_DIR / spec['id']
        t_dir.mkdir(parents=True, exist_ok=True)

        palettes_meta = []
        first_bg: Image.Image | None = None

        for p_idx, pal in enumerate(spec['palettes']):
            img = _draw_vertical_gradient(CANVAS_W, CANVAS_H, pal['bg_top'], pal['bg_bottom'])
            _draw_radial_glow(img, (CANVAS_W // 2, 340), 420, pal['glow'], max_alpha=45)
            draw = ImageDraw.Draw(img)
            MOTIF_DRAWERS[spec['motif']](
                draw,
                _hex_to_rgb(pal['accent']),
                _hex_to_rgb(pal['secondary']),
            )

            bg_filename = f"background_{pal['id']}.png"
            img.save(t_dir / bg_filename, format='PNG', optimize=True)
            if p_idx == 0:
                first_bg = img

            palettes_meta.append({
                'id': pal['id'],
                'label_ar': pal['label_ar'],
                'label_en': pal['label_en'],
                'background': bg_filename,
                'swatch_hex': pal['accent'],
                'colors': {
                    'primary': pal['primary'],
                    'accent': pal['accent'],
                    'muted': pal['muted'],
                },
            })

        # Save representative 360x540 thumbnail with miniature QR tile placeholder visual
        assert first_bg is not None
        thumb = first_bg.resize((THUMB_W, THUMB_H), Image.Resampling.LANCZOS)
        t_draw = ImageDraw.Draw(thumb)
        p0 = spec['palettes'][0]
        # Minimal preview wire hints on thumb so organizer immediately grasps layout
        t_draw.rounded_rectangle([72, 92, 288, 114], radius=6, fill=_hex_to_rgb(p0['primary']))
        t_draw.rounded_rectangle([96, 132, 264, 146], radius=4, fill=_hex_to_rgb(p0['accent']))
        t_draw.rounded_rectangle([108, 224, 252, 236], radius=4, fill=_hex_to_rgb(p0['muted']))
        t_draw.rounded_rectangle([118, 368, 242, 492], radius=8, fill=(255, 255, 255), outline=_hex_to_rgb(p0['accent']), width=2)
        thumb.save(t_dir / 'thumb.png', format='PNG', optimize=True)

        layout = {
            'schema': 1,
            'id': spec['id'],
            'category': spec['category'],
            'name_ar': spec['name_ar'],
            'name_en': spec['name_en'],
            'canvas': {'width': CANVAS_W, 'height': CANVAS_H},
            'palettes': palettes_meta,
            'fields': CATEGORY_FIELDS[spec['category']],
            'elements': _build_elements(spec['category'], spec['font_primary'], spec['font_title']),
            'qr': {
                'x': 360,
                'y': 1135,
                'size': 360,
                'quiet_zone': 4,
                'fg': '#000000',
                'bg': '#FFFFFF',
                'ecc': 'Q',
            },
        }
        (t_dir / 'layout.json').write_text(json.dumps(layout, ensure_ascii=False, indent=2), encoding='utf-8')

        catalog_templates.append({
            'id': spec['id'],
            'category': spec['category'],
            'name_ar': spec['name_ar'],
            'name_en': spec['name_en'],
            'palettes': [
                {
                    'id': p['id'],
                    'label_ar': p['label_ar'],
                    'label_en': p['label_en'],
                    'swatch_hex': p['swatch_hex'],
                }
                for p in palettes_meta
            ],
            'fields': CATEGORY_FIELDS[spec['category']],
        })

    catalog = {
        'schema': 1,
        'categories': CATEGORIES_META,
        'templates': catalog_templates,
    }
    (TEMPLATES_DIR / 'catalog.json').write_text(json.dumps(catalog, ensure_ascii=False, indent=2), encoding='utf-8')
    print(f"Generated {len(catalog_templates)} templates across {len(CATEGORIES_META)} categories in {TEMPLATES_DIR}")


if __name__ == '__main__':
    generate_all()
