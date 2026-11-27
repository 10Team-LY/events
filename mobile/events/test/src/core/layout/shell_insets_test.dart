import 'package:events/src/core/layout/shell_insets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShellInsetsData Tests', () {
    test('Calculates bottomInset without FAB correctly', () {
      const insets = ShellInsetsData(
        navHeight: 68.0,
        navBottomMargin: 8.0,
        safeBottom: 34.0, // Gesture navigation
        fabClearance: 56.0,
        fabVisible: false,
      );

      // navHeight(68) + navBottomMargin(8) + safeBottom(34) + 16 = 126.0
      expect(insets.bottomInset, 126.0);
      expect(insets.navClearance, 126.0);
    });

    test('Calculates bottomInset with visible FAB correctly', () {
      const insets = ShellInsetsData(
        navHeight: 68.0,
        navBottomMargin: 8.0,
        safeBottom: 34.0,
        fabClearance: 56.0,
        fabVisible: true,
      );

      // navHeight(68) + navBottomMargin(8) + safeBottom(34) + fabClearance(56) + 16 = 182.0
      expect(insets.bottomInset, 182.0);
      expect(insets.navClearance, 126.0);
    });

    test(
      'Calculates bottomInset with 3-button navigation (48px safe area)',
      () {
        const insets = ShellInsetsData(
          navHeight: 68.0,
          navBottomMargin: 8.0,
          safeBottom: 48.0,
          fabClearance: 56.0,
          fabVisible: false,
        );

        // 68 + 8 + 48 + 16 = 140.0
        expect(insets.bottomInset, 140.0);
      },
    );
  });

  group('ShellScrollPadding & SliverShellBottomInset Widget Tests', () {
    testWidgets('ShellScrollPadding reads from ShellInsets inherited widget', (
      tester,
    ) async {
      const insets = ShellInsetsData(
        navHeight: 68.0,
        navBottomMargin: 8.0,
        safeBottom: 24.0,
        fabVisible: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ShellInsets(
            data: insets,
            child: Scaffold(
              body: Column(children: [Text('Content'), ShellScrollPadding()]),
            ),
          ),
        ),
      );

      final paddingWidget = tester.widget<SizedBox>(find.byType(SizedBox).last);
      expect(paddingWidget.height, insets.bottomInset);
    });

    testWidgets(
      'SliverShellBottomInset renders matching spacer in CustomScrollView',
      (tester) async {
        const insets = ShellInsetsData(
          navHeight: 72.0,
          navBottomMargin: 8.0,
          safeBottom: 0.0,
          fabVisible: false,
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: ShellInsets(
              data: insets,
              child: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: Text('Item')),
                    SliverShellBottomInset(),
                  ],
                ),
              ),
            ),
          ),
        );

        final sizedBoxes = tester.widgetList<SizedBox>(find.byType(SizedBox));
        expect(
          sizedBoxes.any((box) => box.height == insets.bottomInset),
          isTrue,
        );
      },
    );
  });
}
