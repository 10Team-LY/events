/// Normalizes Arabic and Latin text for search indexing and matching.
/// Mirrors `backend/app/events/text_utils.py` exactly to guarantee consistency:
/// 1. Strips Arabic Harakat (Fatha, Damma, Kasra, Sukun, Tanween, Shadda, etc.).
/// 2. Strips Tatweel (ـ / kashida).
/// 3. Normalizes Alef forms (أ, إ, آ, ٱ) to a plain Alef (ا).
/// 4. Normalizes Alef Maqsura (ى) to Ya (ي).
/// 5. Normalizes Ta Marbuta (ة) to Ha (ه).
/// 6. Lowercases Latin characters.
/// 7. Collapses extra whitespace and trims edges.
String normalizeArabicText(String? text) {
  if (text == null || text.isEmpty) {
    return '';
  }

  // 1. Remove Harakat (diacritics: U+064B to U+0652, plus U+0670)
  var result = text.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');

  // 2. Remove Tatweel (U+0640)
  result = result.replaceAll(RegExp(r'\u0640'), '');

  // 3. Normalize Alef variants: أ, إ, آ, ٱ -> ا
  result = result.replaceAll(RegExp(r'[أإآٱ]'), 'ا');

  // 4. Normalize Alef Maqsura: ى -> ي
  result = result.replaceAll('ى', 'ي');

  // 5. Normalize Ta Marbuta: ة -> ه
  result = result.replaceAll('ة', 'ه');

  // 6. Lowercase Latin characters
  result = result.toLowerCase();

  // 7. Collapse whitespace and trim
  result = result.replaceAll(RegExp(r'\s+'), ' ').trim();

  return result;
}

