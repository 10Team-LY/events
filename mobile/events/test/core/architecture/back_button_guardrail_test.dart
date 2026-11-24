import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Architecture Guardrail: raw BackButton or ad-hoc back IconButtons are never used outside app_back_button.dart', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue, reason: 'Test must run from mobile/events root');

    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    final offendingRawBackButton = <String>[];
    final offendingAdHocBack = <String>[];

    for (final file in dartFiles) {
      final normalizedPath = file.path.replaceAll(r'\', '/');
      if (normalizedPath.endsWith('core/widgets/app_back_button.dart')) {
        continue;
      }

      final content = file.readAsStringSync();

      // Check for raw Flutter BackButton
      // e.g. BackButton( or const BackButton(
      final rawBackButtonRegex = RegExp(r'\bBackButton\s*\(');
      if (rawBackButtonRegex.hasMatch(content)) {
        offendingRawBackButton.add(normalizedPath);
      }

      // Check for ad-hoc back buttons using Icons.arrow_back in presentation code
      // We check for arrow_back or arrow_back_ios inside an IconButton with pop
      if (content.contains('Navigator.of(context).pop') || content.contains('context.pop')) {
        if (content.contains('Icons.arrow_back') || content.contains('Icons.arrow_back_ios')) {
          offendingAdHocBack.add(normalizedPath);
        }
      }
    }

    expect(
      offendingRawBackButton,
      isEmpty,
      reason:
          'Raw Flutter BackButton found in: $offendingRawBackButton. Use AppBackButton for universal styling and tap compliance.',
    );

    expect(
      offendingAdHocBack,
      isEmpty,
      reason:
          'Ad-hoc back navigation using raw arrow icons found in: $offendingAdHocBack. Replace with AppBackButton.',
    );
  });
}
