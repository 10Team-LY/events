import re


def normalize_arabic_text(text: str | None) -> str:
    """
    Normalizes Arabic and Latin text for resilient search indexing and matching:
    1. Strips Arabic diacritics / Harakat (Fatha, Damma, Kasra, Sukun, Tanween, Shadda, etc.).
    2. Strips Tatweel (ـ / kashida).
    3. Normalizes all Alef forms (أ, إ, آ, ٱ) to a plain Alef (ا).
    4. Normalizes Alef Maqsura (ى) to Ya (ي).
    5. Normalizes Ta Marbuta (ة) to Ha (ه).
    6. Converts Latin characters to lowercase.
    7. Collapses consecutive whitespaces into a single space and strips boundaries.
    """
    if not text:
        return ""

    # 1. Remove Harakat (Arabic diacritics: U+064B to U+0652, plus Quranic superscript alef U+0670)
    text = re.sub(r'[\u064B-\u0652\u0670]', '', text)

    # 2. Remove Tatweel (U+0640)
    text = re.sub(r'\u0640', '', text)

    # 3. Normalize Alef variants: أ, إ, آ, ٱ -> ا
    text = re.sub(r'[أإآٱ]', 'ا', text)

    # 4. Normalize Alef Maqsura: ى -> ي
    text = re.sub(r'ى', 'ي', text)

    # 5. Normalize Ta Marbuta: ة -> ه
    text = re.sub(r'ة', 'ه', text)

    # 6. Lowercase Latin characters
    text = text.lower()

    # 7. Collapse whitespace
    text = re.sub(r'\s+', ' ', text).strip()

    return text


def normalize_phone_number(phone: str | None, default_country_code: str = '218') -> str:
    """
    Normalizes phone numbers to standard E.164 format with Libya (+218) default.
    Preserves all existing international numbers with leading '+'.
    """
    if not phone:
        return ""
    cleaned = re.sub(r'[\s\-\(\)]', '', str(phone).strip())
    if cleaned.startswith('+'):
        return cleaned
    if cleaned.startswith('00'):
        return '+' + cleaned[2:]
    # Check if number already starts with known dial codes without '+'
    if cleaned.startswith('218') and len(cleaned) >= 11:
        return '+' + cleaned
    if cleaned.startswith('966') and len(cleaned) >= 12:
        return '+' + cleaned
    # Libyan domestic numbers starting with 09 (e.g. 0927633595)
    if cleaned.startswith('09') and len(cleaned) == 10:
        return '+218' + cleaned[1:]
    # Saudi domestic numbers starting with 05
    if cleaned.startswith('05') and len(cleaned) == 10:
        return '+966' + cleaned[1:]
    # Other domestic numbers with leading 0
    if cleaned.startswith('0'):
        return f'+{default_country_code}' + cleaned[1:]
    # 9-digit Libyan numbers without leading zero (e.g. 927633595)
    if len(cleaned) == 9 and cleaned.startswith('9'):
        return '+218' + cleaned
    # 9-digit Gulf numbers without leading zero
    if len(cleaned) == 9 and cleaned.startswith('5'):
        return '+966' + cleaned
    # Default fallback: prepend default country code
    if len(cleaned) >= 8:
        return f'+{default_country_code}' + cleaned
    return cleaned

