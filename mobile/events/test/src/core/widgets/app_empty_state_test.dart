import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_empty_state.dart';

void main() {
  testWidgets(
    'AppEmptyState renders in tight height constraints without RenderFlex overflow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height:
                    150, // Constraint under which overflow previously occurred
                child: AppEmptyState(
                  icon: Icons.apartment_rounded,
                  title: 'No Venues Found',
                  description: 'Start by creating your first venue.',
                  actionLabel: 'New Venue',
                  onAction: () {},
                ),
              ),
            ),
          ),
        ),
      );

      // Verify it rendered without throwing any layout exceptions
      expect(tester.takeException(), isNull);
      expect(find.text('No Venues Found'), findsOneWidget);
      expect(find.text('New Venue'), findsOneWidget);
    },
  );
}
