import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_back_button.dart';

void main() {
  group('AppBackButton RTL vs LTR UX Standard Tests', () {
    testWidgets('renders right-pointing arrow (>) in RTL (Arabic) environment via auto-mirror', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              appBar: AppBar(
                leading: const AppBackButton(),
              ),
            ),
          ),
        ),
      );

      // Verify that in RTL, the icon has matchTextDirection: true and is mirrored by Flutter to point RIGHT (>)
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      final transforms = tester.widgetList<Transform>(find.byType(Transform));
      final hasMirror = transforms.any((t) => t.transform.storage[0] == -1.0);
      expect(hasMirror, isTrue, reason: 'Flutter must mirror arrow_back_ios_new_rounded in RTL so it points RIGHT (>)');
    });

    testWidgets('renders left-pointing arrow (<) in LTR (English) environment', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: Scaffold(
              appBar: AppBar(
                leading: const AppBackButton(),
              ),
            ),
          ),
        ),
      );

      // Verify that in LTR, the icon is strictly Icons.arrow_back_ios_new_rounded (<)
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
    });

    testWidgets('calls custom onPressed callback when tapped', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              appBar: AppBar(
                leading: AppBackButton(
                  onPressed: () => tapped = true,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });
  });
}

