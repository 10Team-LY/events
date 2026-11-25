import 'package:events/src/core/widgets/app_splash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppSplashView Widget Tests', () {
    testWidgets('renders brand image asset, title, and progress indicator', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AppSplashView(),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('MARASEM'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders statusMessage when provided', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AppSplashView(statusMessage: 'Preparing workspace...'),
        ),
      );

      expect(find.text('Preparing workspace...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
