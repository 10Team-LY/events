import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Architecture Guardrail: url_launcher is never imported outside external_launcher.dart', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue, reason: 'Test must run from mobile/events root');

    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    final offendingFiles = <String>[];

    for (final file in dartFiles) {
      final normalizedPath = file.path.replaceAll(r'\', '/');
      if (normalizedPath.endsWith('core/utils/external_launcher.dart')) {
        continue;
      }

      final content = file.readAsStringSync();
      if (content.contains("import 'package:url_launcher/url_launcher.dart'") ||
          content.contains('import "package:url_launcher/url_launcher.dart"')) {
        offendingFiles.add(normalizedPath);
      }
    }

    expect(
      offendingFiles,
      isEmpty,
      reason:
          'Direct import of url_launcher found in: $offendingFiles. Route all external launches through ExternalLauncher.',
    );
  });
}

