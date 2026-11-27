import 'package:events/src/core/constants/app_navigation_constants.dart';
import 'package:events/src/core/widgets/always_right_fab_location.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlwaysRightFloatFabLocation Tests', () {
    testWidgets('Positions FAB on physical right and above bottom navbar', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const fabKey = Key('test_fab');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            floatingActionButton: FloatingActionButton(
              key: fabKey,
              onPressed: () {},
              child: const Icon(Icons.add),
            ),
            floatingActionButtonLocation: const AlwaysRightFloatFabLocation(
              respectBottomNav: true,
              offsetX: 16.0,
            ),
          ),
        ),
      );

      final fabRect = tester.getRect(find.byKey(fabKey));

      // Right edge margin should be 16px
      expect(fabRect.right, 400 - 16.0);

      // Bottom margin should account for totalNavBarHeight (76) + fabSpacing (16) = 92.0
      const expectedBottomOffset =
          AppNavigationConstants.barHeight +
          AppNavigationConstants.bottomMargin +
          AppNavigationConstants.fabSpacing;
      expect(800 - fabRect.bottom, closeTo(expectedBottomOffset, 0.1));
    });

    testWidgets(
      'AlwaysRightFloatFabLocation.of(context) dynamically incorporates device viewPadding (< barHeight)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const fabKey = Key('test_fab_with_context');

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                viewPadding: EdgeInsets.only(bottom: 24.0),
                padding: EdgeInsets.only(bottom: 24.0),
              ),
              child: Builder(
                builder: (ctx) => Scaffold(
                  floatingActionButton: FloatingActionButton(
                    key: fabKey,
                    onPressed: () {},
                    child: const Icon(Icons.add),
                  ),
                  floatingActionButtonLocation: AlwaysRightFloatFabLocation.of(
                    ctx,
                    respectBottomNav: true,
                    offsetX: 16.0,
                  ),
                ),
              ),
            ),
          ),
        );

        final fabRect = tester.getRect(find.byKey(fabKey));

        // Right edge margin should be 16px
        expect(fabRect.right, 400 - 16.0);

        // Bottom margin should account for bottomSafeArea (24.0) + totalNavBarHeight (76) + fabSpacing (16) = 116.0
        const expectedBottomOffset =
            24.0 +
            AppNavigationConstants.barHeight +
            AppNavigationConstants.bottomMargin +
            AppNavigationConstants.fabSpacing;
        expect(800 - fabRect.bottom, closeTo(expectedBottomOffset, 0.1));
      },
    );

    testWidgets(
      'AlwaysRightFloatFabLocation.of(context) prevents double-counting when bottomSafeArea already includes navbar (>= barHeight)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const fabKey = Key('test_fab_self_healing');

        // In HomeScreen with extendBody: true, bottomSafeArea passed to nested scaffold is e.g. 110 (76 navbar + 34 gesture nav)
        const mockHomeScreenSafeArea = 110.0;

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                viewPadding: EdgeInsets.only(bottom: mockHomeScreenSafeArea),
                padding: EdgeInsets.only(bottom: mockHomeScreenSafeArea),
              ),
              child: Builder(
                builder: (ctx) => Scaffold(
                  floatingActionButton: FloatingActionButton(
                    key: fabKey,
                    onPressed: () {},
                    child: const Icon(Icons.add),
                  ),
                  floatingActionButtonLocation: AlwaysRightFloatFabLocation.of(
                    ctx,
                    respectBottomNav: true,
                    offsetX: 16.0,
                  ),
                ),
              ),
            ),
          ),
        );

        final fabRect = tester.getRect(find.byKey(fabKey));

        // Self-healing: instead of adding 110 + 76 + 16 = 202, it adds 110 + 16 = 126
        const expectedBottomOffset =
            mockHomeScreenSafeArea + AppNavigationConstants.fabSpacing;
        expect(800 - fabRect.bottom, closeTo(expectedBottomOffset, 0.1));

        // This ensures the visual gap above the 110px navbar is EXACTLY 16.0px
        final visualGapAboveNavBar =
            (800 - fabRect.bottom) - mockHomeScreenSafeArea;
        expect(visualGapAboveNavBar, closeTo(16.0, 0.1));
      },
    );

    testWidgets(
      'Positions FAB without bottom navbar when respectBottomNav is false',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const fabKey = Key('test_fab_secondary');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              floatingActionButton: FloatingActionButton(
                key: fabKey,
                onPressed: () {},
                child: const Icon(Icons.add),
              ),
              floatingActionButtonLocation: const AlwaysRightFloatFabLocation(
                respectBottomNav: false,
                offsetX: 16.0,
              ),
            ),
          ),
        );

        final fabRect = tester.getRect(find.byKey(fabKey));

        // Right edge margin should be 16px
        expect(fabRect.right, 400 - 16.0);

        // Bottom margin should be 16.0 when respectBottomNav is false
        expect(800 - fabRect.bottom, closeTo(16.0, 0.1));
      },
    );

    test('AppNavigationConstants.getFloatingBottomOffset calculation', () {
      // Test without context directly against expected static metrics
      expect(AppNavigationConstants.totalNavBarHeight, 76.0);
      expect(AppNavigationConstants.fabSpacing, 16.0);
    });
  });
}
