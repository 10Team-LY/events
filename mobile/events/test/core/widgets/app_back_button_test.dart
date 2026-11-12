import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_back_button.dart';

void main() {
  group('AppBackButton RTL vs LTR UX Standard Tests', () {
    testWidgets('renders right-pointing arrow (>) in RTL (Arabic) environment', (tester) async {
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

      // Verify that in RTL, the icon is Icons.arrow_forward_ios_rounded pointing RIGHT (>)
      expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsOneWidget);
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

