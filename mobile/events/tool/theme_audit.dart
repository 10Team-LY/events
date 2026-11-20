// ignore_for_file: avoid_print
import 'dart:io';

void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    print('Error: lib directory not found. Please run from mobile/events root.');
    exit(1);
  }

  final files = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  final findings = <String, List<AuditFinding>>{};
  int totalViolations = 0;

  final colorPattern = RegExp(r'Color\(0x[0-9a-fA-F]+\)|Color\.fromARGB|Color\.fromRGBO');
  final colorsNamedPattern = RegExp(r'\bColors\.(?!transparent\b)[a-zA-Z]+');
  final brightnessPattern = RegExp(r'\bBrightness\.dark\b|\bisDark\s*\?|Theme\.of\(context\)\.brightness');

  for (final file in files) {
    final normalizedPath = file.path.replaceAll(r'\', '/');
    // Exclude core/theme directory where tokens are defined
    if (normalizedPath.contains('lib/src/core/theme/')) {
      continue;
    }

    final lines = file.readAsLinesSync();
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();

      // Skip comments
      if (trimmed.startsWith('//') || trimmed.startsWith('/*') || trimmed.startsWith('*')) {
        continue;
      }

      String? issue;
      if (colorPattern.hasMatch(line)) {
        issue = 'Hardcoded Color literal';
      } else if (colorsNamedPattern.hasMatch(line)) {
        issue = 'Material Colors.* reference';
      } else if (brightnessPattern.hasMatch(line)) {
        issue = 'Brightness conditional';
      }

      if (issue != null) {
        findings.putIfAbsent(normalizedPath, () => []).add(
          AuditFinding(line: i + 1, issue: issue, text: trimmed),
        );
        totalViolations++;
      }
    }
  }

  print('================================================================');
  print('               GUESTFLOW THEME AUDIT REPORT                     ');
  print('================================================================');
  print('Total files with violations: ${findings.length}');
  print('Total violations found: $totalViolations\n');

  for (final entry in findings.entries) {
    print('FILE: ${entry.key} (${entry.value.length} issues)');
    for (final f in entry.value) {
      print('  L${f.line.toString().padRight(4)} [${f.issue}] ${f.text}');
    }
    print('');
  }
}

class AuditFinding {
  final int line;
  final String issue;
  final String text;

  AuditFinding({required this.line, required this.issue, required this.text});
}

