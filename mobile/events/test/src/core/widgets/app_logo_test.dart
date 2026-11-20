import 'package:events/src/core/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppLogo Widget Tests', () {
    testWidgets('renders default logo icon and app name', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppLogo(size: 32),
          ),
        ),
      );

      expect(find.text('GuestFlow'), findsOneWidget);
      expect(find.byIcon(Icons.event_available_rounded), findsOneWidget);
    });

    testWidgets('renders brand image asset when showBrandIcon is true', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppLogo(size: 32, showBrandIcon: true),
          ),
        ),
      );

      expect(find.text('GuestFlow'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.event_available_rounded), findsNothing);
    });
  });
}
