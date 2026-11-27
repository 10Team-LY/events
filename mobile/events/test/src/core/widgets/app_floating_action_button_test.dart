import 'package:events/src/core/widgets/app_floating_action_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFloatingActionButton Widget Tests', () {
    testWidgets('Renders extended FAB with icon and text', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            floatingActionButton: AppFloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: 'Create Event',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Create Event'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);

      await tester.tap(find.text('Create Event'));
      expect(tapped, isTrue);
    });

    testWidgets('Scales down when isVisible is false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            floatingActionButton: AppFloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: 'Create Event',
              isVisible: false,
              onPressed: () {},
            ),
          ),
        ),
      );

      final animatedScale = tester.widget<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      expect(animatedScale.scale, 0.0);
    });

    testWidgets(
      'Scales down when software keyboard is open (viewInsets.bottom > 0)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                viewInsets: EdgeInsets.only(bottom: 300.0), // Keyboard open
              ),
              child: Scaffold(
                floatingActionButton: AppFloatingActionButton.extended(
                  icon: const Icon(Icons.add),
                  label: 'Create Event',
                  onPressed: () {},
                ),
              ),
            ),
          ),
        );

        final animatedScale = tester.widget<AnimatedScale>(
          find.byType(AnimatedScale),
        );
        expect(animatedScale.scale, 0.0);
      },
    );
  });
}
