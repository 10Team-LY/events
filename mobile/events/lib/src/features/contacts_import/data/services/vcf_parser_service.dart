import 'dart:convert';
import '../../domain/models/import_contact_model.dart';

class VcfParserService {
  const VcfParserService();

  /// Parses vCard text (2.1, 3.0, 4.0) into a list of [ImportContactModel].
  List<ImportContactModel> parseVcfText(String vcfContent) {
    if (vcfContent.trim().isEmpty) return [];

    final rawCards = _splitIntoCards(vcfContent);
    final List<ImportContactModel> results = [];
    int cardIndex = 0;

    for (final rawCard in rawCards) {
      try {
        final contact = _parseSingleCard(rawCard, 'vcf_${cardIndex++}');
        if (contact != null) {
          results.add(contact);
        }
      } catch (_) {
        // Gracefully ignore corrupt card and continue parsing next cards
      }
    }

    return results;
  }

  /// Extracts individual BEGIN:VCARD ... END:VCARD blocks.
  List<String> _splitIntoCards(String content) {
    final List<String> cards = [];
    final lines = content.split(RegExp(r'\r?\n'));
    final StringBuffer currentCard = StringBuffer();
    bool insideCard = false;

    for (final line in lines) {
      final trimmedUpper = line.trim().toUpperCase();
      if (trimmedUpper.startsWith('BEGIN:VCARD')) {
        insideCard = true;
        currentCard.clear();
        currentCard.writeln(line);
      } else if (trimmedUpper.startsWith('END:VCARD')) {
        if (insideCard) {
          currentCard.writeln(line);
          cards.add(currentCard.toString());
          insideCard = false;
        }
      } else if (insideCard) {
        currentCard.writeln(line);
      }
    }

    return cards;
  }

  /// Parses a single vCard string.
  ImportContactModel? _parseSingleCard(String cardContent, String fallbackId) {
    final lines = _unfoldLines(cardContent);

    String? fullName;
    String? structuredName;
    final List<String> phoneNumbers = [];
    final List<String> emails = [];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final colonIndex = _findPropertyDelimiter(trimmed);
      if (colonIndex == -1) continue;

      final header = trimmed.substring(0, colonIndex).trim();
      final rawValue = trimmed.substring(colonIndex + 1).trim();

      final parts = header.split(';');
      final propName = parts[0].toUpperCase();
      final params = parts.skip(1).toList();

      final decodedValue = _decodeValue(rawValue, params);

      switch (propName) {
        case 'FN':
          if (decodedValue.isNotEmpty) {
            fullName = _unescapeVCardText(decodedValue);
          }
          break;
        case 'N':
          if (decodedValue.isNotEmpty) {
            structuredName = _formatStructuredName(decodedValue);
          }
          break;
        case 'TEL':
          final cleanPhone = _sanitizePhone(decodedValue);
          if (cleanPhone.isNotEmpty && !phoneNumbers.contains(cleanPhone)) {
            phoneNumbers.add(cleanPhone);
          }
          break;
        case 'EMAIL':
          final cleanEmail = decodedValue.trim();
          if (cleanEmail.isNotEmpty && !emails.contains(cleanEmail)) {
            emails.add(cleanEmail);
          }
          break;
      }
    }

    // Resolve name: prefer FN, fallback to structured N
    final resolvedName = (fullName != null && fullName.trim().isNotEmpty)
        ? fullName.trim()
        : (structuredName != null && structuredName.trim().isNotEmpty)
            ? structuredName.trim()
            : '';

    // If completely empty without name and without phone, skip
    if (resolvedName.isEmpty && phoneNumbers.isEmpty && emails.isEmpty) {
      return null;
    }

    final selectedPhone = phoneNumbers.isNotEmpty ? phoneNumbers.first : '';
    final selectedEmail = emails.isNotEmpty ? emails.first : null;

    String? validationError;
    if (resolvedName.isEmpty) {
      validationError = 'Missing name';
    } else if (selectedPhone.isEmpty) {
      validationError = 'Missing phone number';
    }

    return ImportContactModel(
      id: fallbackId,
      name: resolvedName.isNotEmpty ? resolvedName : 'Unknown',
      phoneNumbers: phoneNumbers,
      selectedPhone: selectedPhone,
      emails: emails,
      selectedEmail: selectedEmail,
      source: ImportSource.vcfFile,
      isSelected: validationError == null,
      validationError: validationError,
    );
  }

  /// Unfolds multiline entries.
  /// Standard vCard: a line starting with space or tab is a continuation.
  /// vCard 2.1 Quoted-Printable: a line ending with '=' is a soft line break.
  List<String> _unfoldLines(String content) {
    final rawLines = content.split(RegExp(r'\r?\n'));
    final List<String> unfolded = [];

    for (int i = 0; i < rawLines.length; i++) {
      String line = rawLines[i];
      if (line.trim().isEmpty) continue;

      if ((line.startsWith(' ') || line.startsWith('\t')) && unfolded.isNotEmpty) {
        // RFC standard unfolding: remove leading space/tab and append to previous line
        unfolded[unfolded.length - 1] = unfolded.last + line.substring(1);
      } else if (unfolded.isNotEmpty && unfolded.last.endsWith('=')) {
        // vCard 2.1 Quoted-Printable soft line break
        unfolded[unfolded.length - 1] = unfolded.last.substring(0, unfolded.last.length - 1) + line;
      } else {
        unfolded.add(line);
      }
    }

    return unfolded;
  }

  /// Finds the delimiter ':' separating the property identifier/params from the value,
  /// skipping any colons that might be inside quoted parameter strings.
  int _findPropertyDelimiter(String line) {
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ':' && !inQuotes) {
        return i;
      }
    }
    return -1;
  }

  /// Decodes property values taking into account ENCODING (e.g. QUOTED-PRINTABLE) and CHARSET.
  String _decodeValue(String value, List<String> params) {
    bool isQuotedPrintable = false;
    String charset = 'UTF-8';

    for (final param in params) {
      final upper = param.toUpperCase();
      if (upper == 'ENCODING=QUOTED-PRINTABLE' || upper == 'QUOTED-PRINTABLE' || upper == 'ENCODING=Q') {
        isQuotedPrintable = true;
      } else if (upper.startsWith('CHARSET=')) {
        charset = upper.substring(8).trim();
      }
    }

    if (isQuotedPrintable) {
      return _decodeQuotedPrintable(value, charset);
    }

    return value;
  }

  /// Decodes Quoted-Printable byte sequences (e.g., =D8=B3=D8=A7=D9=85=D9=8A).
  String _decodeQuotedPrintable(String input, String charset) {
    try {
      final List<int> bytes = [];
      int i = 0;
      while (i < input.length) {
        final char = input[i];
        if (char == '=' && i + 2 < input.length) {
          final hex = input.substring(i + 1, i + 3);
          final byte = int.tryParse(hex, radix: 16);
          if (byte != null) {
            bytes.add(byte);
            i += 3;
            continue;
          }
        }
        bytes.addAll(utf8.encode(char));
        i++;
      }

      // Default to UTF-8 decoding
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      return input;
    }
  }

  /// Formats structured name `N:Family;Given;Additional;Prefix;Suffix`.
  String _formatStructuredName(String nValue) {
    final unescaped = _unescapeVCardText(nValue);
    final parts = unescaped.split(';');
    final family = parts.isNotEmpty ? parts[0].trim() : '';
    final given = parts.length > 1 ? parts[1].trim() : '';
    final additional = parts.length > 2 ? parts[2].trim() : '';
    final prefix = parts.length > 3 ? parts[3].trim() : '';
    final suffix = parts.length > 4 ? parts[4].trim() : '';

    final tokens = [prefix, given, additional, family, suffix]
        .where((t) => t.isNotEmpty)
        .toList();

    return tokens.join(' ');
  }

  /// Unescapes vCard 3.0 / 4.0 escape sequences (\,, \;, \\, \n).
  String _unescapeVCardText(String text) {
    return text
        .replaceAll(r'\,', ',')
        .replaceAll(r'\;', ';')
        .replaceAll(r'\\', r'\')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\N', '\n');
  }

  /// Normalizes telephone string preserving + and digits, stripping spaces and dashes.
  String _sanitizePhone(String raw) {
    final trimmed = raw.trim();
    // Keep leading '+' if present
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) return '';
    return hasPlus ? '+$digits' : digits;
  }
}
