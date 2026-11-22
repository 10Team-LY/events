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


def get_phone_lookup_variants(raw_input: str | None, default_country_code: str = '218') -> list[str]:
    """
    Generates all common representations of a phone number for resilient credential lookup.
    Handles:
    - Libyan domestic (0927633595) <-> international (+218927633595, 218927633595, 927633595)
    - Saudi domestic (0512345678) <-> international (+966512345678, 966512345678, 512345678)
    - Egyptian domestic (01012345678) <-> international (+201012345678, 201012345678, 1012345678)
    - Other regional dial codes (+971, +962, +965, +973, +974, +968, +216, +213, +212, etc.)
    - Formats with whitespace, hyphens, parentheses, and leading 00.
    """
    if not raw_input:
        return []

    raw_str = str(raw_input).strip()
    if '@' in raw_str:
        return []

    cleaned = re.sub(r'[\s\-\(\)\.]', '', raw_str)
    if not cleaned or len(cleaned) < 6:
        return [raw_str] if raw_str else []

    # If it contains letters other than leading +, not a phone number
    if re.search(r'[a-zA-Z]', cleaned):
        return [raw_str]

    variants = set()
    variants.add(raw_str)
    variants.add(cleaned)

    # Standard E.164 normalization
    norm = normalize_phone_number(cleaned, default_country_code=default_country_code)
    if norm:
        variants.add(norm)
        if norm.startswith('+'):
            variants.add(norm[1:])
            variants.add('00' + norm[1:])

    # Leading 00 international prefix
    working = cleaned
    if working.startswith('00'):
        working = '+' + working[2:]
        variants.add(working)

    known_codes = [
        '218', '966', '20', '971', '962', '965', '973', '974',
        '968', '216', '213', '212', '964', '963', '961', '970',
        '967', '249', '90', '44', '1',
    ]

    if working.startswith('+'):
        digits_only = working[1:]
        variants.add(digits_only)
        variants.add('00' + digits_only)

        for code in known_codes:
            if digits_only.startswith(code) and len(digits_only) > len(code):
                national = digits_only[len(code):]
                variants.add(national)
                variants.add('0' + national)
                break
    else:
        # Does not start with '+'
        matched_code = False
        for code in known_codes:
            if working.startswith(code) and len(working) > len(code) + 5:
                variants.add('+' + working)
                variants.add('00' + working)
                national = working[len(code):]
                variants.add('0' + national)
                variants.add(national)
                matched_code = True
                break

        if not matched_code:
            if working.startswith('0'):
                national = working[1:]
                variants.add(national)
                if working.startswith('09') and len(working) == 10:
                    variants.add('+218' + national)
                    variants.add('218' + national)
                    variants.add('00218' + national)
                elif working.startswith('05') and len(working) == 10:
                    variants.add('+966' + national)
                    variants.add('966' + national)
                    variants.add('00966' + national)
                elif working.startswith('01') and len(working) == 11:
                    variants.add('+20' + national)
                    variants.add('20' + national)
                    variants.add('0020' + national)
                else:
                    variants.add(f'+{default_country_code}' + national)
                    variants.add(f'{default_country_code}' + national)
                    variants.add(f'00{default_country_code}' + national)
            elif len(working) == 9 and working.startswith('9'):
                variants.add('0' + working)
                variants.add('+218' + working)
                variants.add('218' + working)
                variants.add('00218' + working)
            elif len(working) == 9 and working.startswith('5'):
                variants.add('0' + working)
                variants.add('+966' + working)
                variants.add('966' + working)
                variants.add('00966' + working)
            elif len(working) == 10 and working.startswith('1'):
                variants.add('0' + working)
                variants.add('+20' + working)
                variants.add('20' + working)
                variants.add('0020' + working)
            else:
                variants.add('0' + working)
                variants.add(f'+{default_country_code}' + working)
                variants.add(f'{default_country_code}' + working)
                variants.add(f'00{default_country_code}' + working)

    return sorted(list(variants), key=lambda x: (len(x), x))


