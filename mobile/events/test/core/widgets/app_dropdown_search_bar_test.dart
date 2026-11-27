import 'package:events/src/core/widgets/always_right_fab_location.dart';
import 'package:events/src/core/widgets/app_dropdown_search_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlwaysRightFloatFabLocation', () {
    testWidgets('positions FAB on the right side in LTR', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            floatingActionButton: const FloatingActionButton(
              heroTag: 'test_fab_ltr',
              onPressed: null,
              child: Icon(Icons.add),
            ),
            floatingActionButtonLocation: const AlwaysRightFloatFabLocation(
              offsetY: 70,
            ),
          ),
        ),
      );

      final fabRect = tester.getRect(find.byType(FloatingActionButton));
      expect(fabRect.right, equals(800.0 - 16.0));
    });

    testWidgets('positions FAB on the right side in RTL', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              floatingActionButton: const FloatingActionButton(
                heroTag: 'test_fab_rtl',
                onPressed: null,
                child: Icon(Icons.add),
              ),
              floatingActionButtonLocation: const AlwaysRightFloatFabLocation(
                offsetY: 70,
              ),
            ),
          ),
        ),
      );

      final fabRect = tester.getRect(find.byType(FloatingActionButton));
      // In RTL, standard endFloat would be on the left (around 16.0), but AlwaysRightFloatFabLocation stays on the right (800 - 16)!
      expect(fabRect.right, equals(800.0 - 16.0));
    });
  });

  group('AppDropdownSearchBar', () {
    testWidgets('renders search field, hint text and fires callbacks', (
      tester,
    ) async {
      final controller = TextEditingController();
      final focusNode = FocusNode();
      String changedText = '';
      bool collapsed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                AppDropdownSearchBar(
                  isOpen: true,
                  controller: controller,
                  focusNode: focusNode,
                  hintText: 'Search test...',
                  onChanged: (val) => changedText = val,
                  onClear: () => controller.clear(),
                  onCollapse: () => collapsed = true,
                  bottomChild: const Text('Filters Row'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Search test...'), findsOneWidget);
      expect(find.text('Filters Row'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Gala');
      expect(changedText, equals('Gala'));

      await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
      expect(collapsed, isTrue);

      controller.dispose();
      focusNode.dispose();
    });
  });
}
