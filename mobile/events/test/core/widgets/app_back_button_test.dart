import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_back_button.dart';

void main() {
  group('AppBackButton Sizing & Target Tests', () {
    testWidgets('enforces at least 48dp tap target and exactly 40dp visual surface in AppBar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(),
            ),
          ),
        ),
      );

      final backBtnFinder = find.byType(AppBackButton);
      expect(backBtnFinder, findsOneWidget);

      final renderBox = tester.renderObject<RenderBox>(backBtnFinder);
      expect(renderBox.size.width, greaterThanOrEqualTo(48.0));
      expect(renderBox.size.height, greaterThanOrEqualTo(48.0));

      // Visual circular surface container
      final visualSizedBoxFinder = find.descendant(
        of: backBtnFinder,
        matching: find.byType(SizedBox),
      );
      final visualBox = tester.renderObject<RenderBox>(visualSizedBoxFinder.first);
      expect(visualBox.size.width, 40.0);
      expect(visualBox.size.height, 40.0);
    });

    testWidgets('enforces 48dp minimum tap target and 40dp visual circle in custom Row header', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  AppBackButton(),
                  Text('Title'),
                ],
              ),
            ),
          ),
        ),
      );

      final backBtnFinder = find.byType(AppBackButton);
      expect(backBtnFinder, findsOneWidget);

      final renderBox = tester.renderObject<RenderBox>(backBtnFinder);
      expect(renderBox.size.width, greaterThanOrEqualTo(48.0));
      expect(renderBox.size.height, greaterThanOrEqualTo(48.0));

      final visualSizedBoxFinder = find.descendant(
        of: backBtnFinder,
        matching: find.byType(SizedBox),
      );
      final visualBox = tester.renderObject<RenderBox>(visualSizedBoxFinder.first);
      expect(visualBox.size.width, 40.0);
      expect(visualBox.size.height, 40.0);
    });
  });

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
