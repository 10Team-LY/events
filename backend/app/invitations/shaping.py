import logging
import re
from functools import lru_cache
from typing import Optional

from PIL import ImageFont, features

from .catalog import FONTS_DIR

logger = logging.getLogger('events')

ARABIC_CHAR_RE = re.compile(r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]')


def contains_arabic(text: str) -> bool:
    return bool(ARABIC_CHAR_RE.search(text or ''))


@lru_cache(maxsize=1)
def get_shaping_engine() -> str:
    """
    Detects active Pillow Arabic shaping backend once per worker process and logs it.
    Returns 'raqm' when libraqm/fribidi/harfbuzz are available; otherwise 'fallback'.
    """
    if features.check('raqm'):
        logger.info('[CARD_SHAPING] Active engine: raqm (HarfBuzz + FriBidi native shaping)')
        return 'raqm'
    logger.warning('[CARD_SHAPING] Active engine: fallback (arabic-reshaper + python-bidi)')
    return 'fallback'


@lru_cache(maxsize=256)
def load_font(font_filename: str, pixel_size: int, *, use_raqm: bool = True) -> ImageFont.FreeTypeFont:
    font_path = FONTS_DIR / font_filename
    if not font_path.is_file():
        # Fall back cleanly to bundled Amiri or Cairo font if filename is omitted
        for candidate in ('Tajawal-Bold.ttf', 'Amiri-Bold.ttf', 'Tajawal-Regular.ttf', 'Amiri-Regular.ttf', 'Cairo[slnt,wght].ttf'):
            cand_path = FONTS_DIR / candidate
            if cand_path.is_file():
                font_path = cand_path
                break
    layout_engine = ImageFont.Layout.RAQM if (use_raqm and features.check('raqm')) else ImageFont.Layout.BASIC
    return ImageFont.truetype(str(font_path), size=max(8, int(pixel_size)), layout_engine=layout_engine)


def prepare_line_for_draw(line: str, *, use_raqm: Optional[bool] = None) -> tuple[str, Optional[str]]:
    """
    Prepares a single visual line of text for Pillow text measurement / rendering.
    Returns (prepared_text, direction_hint_for_pillow).
    """
    if not line:
        return '', None

    raqm_active = (get_shaping_engine() == 'raqm') if use_raqm is None else (use_raqm and features.check('raqm'))
    is_rtl = contains_arabic(line)

    if raqm_active:
        return line, ('rtl' if is_rtl else 'ltr')

    # Fallback path: shape ligatures + reorder BiDi explicitly
    import arabic_reshaper
    from bidi.algorithm import get_display

    reshaped = arabic_reshaper.reshape(line)
    visual_line = get_display(reshaped)
    return visual_line, None
