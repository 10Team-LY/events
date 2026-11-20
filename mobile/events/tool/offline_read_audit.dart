import 'dart:io';

class AuditFinding {
  final int line;
  final String category;
  final String description;
  final String snippet;

  AuditFinding({
    required this.line,
    required this.category,
    required this.description,
    required this.snippet,
  });
}

void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    stdout.writeln('Error: lib directory not found. Please run from mobile/events root.');
    exit(1);
  }

  final dartFiles = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  final findings = <String, List<AuditFinding>>{};
  int totalFindings = 0;

  // Patterns for remote HTTP reads in presentation or provider layers
  final dioGetPattern = RegExp(r'(\bdio|\b_dio)\.get\(');
  final directHttpPattern = RegExp(r'\bhttp\.get\(');
  final directRepoReadPattern = RegExp(r'(\b_repository|\brepository|\brepo)\.(get|fetch)[A-Z]\w*\(');

  for (final file in dartFiles) {
    final normPath = file.path.replaceAll(r'\', '/');

    // Only audit presentation, views, screens, dialogs, and providers
    final isPresentationOrProvider = normPath.contains('/presentation/') ||
        normPath.contains('/views/') ||
        normPath.contains('/screens/') ||
        normPath.contains('/dialogs/') ||
        normPath.contains('/providers/');

    if (!isPresentationOrProvider) {
      continue;
    }

    // Exclude network infrastructure itself
    if (normPath.contains('/network/') || normPath.contains('/sync/')) {
      continue;
    }

    final lines = file.readAsLinesSync();
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.startsWith('//') || trimmed.startsWith('/*') || trimmed.startsWith('*')) {
        continue;
      }

      String? category;
      String? desc;

      if (dioGetPattern.hasMatch(line) || directHttpPattern.hasMatch(line)) {
        category = 'Direct Dio/HTTP in Presentation/Provider';
        desc = 'HTTP GET called directly instead of routing through repository/Drift cache';
      } else if (directRepoReadPattern.hasMatch(line)) {
        // Check if file uses Drift database
        final fileContent = lines.join('\n');
        final usesDrift = fileContent.contains('AppDatabase') ||
            fileContent.contains('select(') ||
            fileContent.contains('watchSingle') ||
            fileContent.contains('watch(');

        if (!usesDrift) {
          category = 'Remote Read without Local Drift Stream';
          desc = 'Remote repository read without local Drift persistence/stream observation';
        }
      }

      if (category != null && desc != null) {
        findings.putIfAbsent(normPath, () => []).add(
          AuditFinding(
            line: i + 1,
            category: category,
            description: desc,
            snippet: trimmed,
          ),
        );
        totalFindings++;
      }
    }
  }

  stdout.writeln('================================================================');
  stdout.writeln('         GUESTFLOW OFFLINE-FIRST READ ARCHITECTURE AUDIT        ');
  stdout.writeln('================================================================');
  stdout.writeln('Total candidate files scanned: ${dartFiles.length}');
  stdout.writeln('Total presentation/provider read findings: $totalFindings');
  stdout.writeln('');

  if (findings.isEmpty) {
    stdout.writeln('All audited presentation and provider files follow offline-first standards!');
  } else {
    for (final entry in findings.entries) {
      stdout.writeln('FILE: ${entry.key}');
      for (final f in entry.value) {
        stdout.writeln('  [Line ${f.line}] ${f.category}');
        stdout.writeln('    ${f.snippet}');
      }
      stdout.writeln('');
    }
  }
}

