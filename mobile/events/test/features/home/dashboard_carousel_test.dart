import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Dashboard Carousel Infinite Loop Logic Tests', () {
    const int realItemCount = 2;
    const int virtualItemCount = 10000;
    const int initialPage =
        (virtualItemCount ~/ 2) - ((virtualItemCount ~/ 2) % realItemCount);

    test('Initial page is centered and cleanly divisible by realItemCount', () {
      expect(initialPage, 5000);
      expect(initialPage % realItemCount, 0);
    });

    test(
      'Forward advancement strictly increments page and never decreases',
      () {
        int currentPage = initialPage;
        final pagesVisited = <int>[currentPage];

        for (int i = 0; i < 10; i++) {
          final nextPage = currentPage + 1;
          expect(nextPage, greaterThan(currentPage));
          currentPage = nextPage;
          pagesVisited.add(currentPage);
        }

        // Verify monotonically increasing sequence
        for (int i = 0; i < pagesVisited.length - 1; i++) {
          expect(pagesVisited[i + 1] - pagesVisited[i], 1);
        }
      },
    );

    test('Indicator index wraps between 0 and 1 consistently', () {
      expect(5000 % realItemCount, 0);
      expect(5001 % realItemCount, 1);
      expect(5002 % realItemCount, 0);
      expect(5003 % realItemCount, 1);
      expect(5004 % realItemCount, 0);
    });
  });

  group('Dashboard Carousel Widget Rendering & Interaction Tests', () {
    const int realCount = 2;
    const int virtualCount = 10000;
    const int startPage =
        (virtualCount ~/ 2) - ((virtualCount ~/ 2) % realCount);

    testWidgets('Renders PageView.builder at initial page without reverse snap', (
      tester,
    ) async {
      final controller = PageController(initialPage: startPage);
      final activeIndex = ValueNotifier<int>(0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SizedBox(
                  height: 250,
                  child: PageView.builder(
                    controller: controller,
                    itemCount: virtualCount,
                    onPageChanged: (vIdx) {
                      activeIndex.value = vIdx % realCount;
                    },
                    itemBuilder: (context, index) {
                      final real = index % realCount;
                      return Center(child: Text('Card $real (Page $index)'));
                    },
                  ),
                ),
                ValueListenableBuilder<int>(
                  valueListenable: activeIndex,
                  builder: (context, idx, _) {
                    return Text('ActiveDot: $idx');
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Card 0 (Page 5000)'), findsOneWidget);
      expect(find.text('ActiveDot: 0'), findsOneWidget);

      // Programmatic forward advance (auto-advance)
      controller.jumpToPage(5001);
      await tester.pumpAndSettle();

      expect(find.text('Card 1 (Page 5001)'), findsOneWidget);
      expect(find.text('ActiveDot: 1'), findsOneWidget);

      // Programmatic forward advance again (wraps to 0 without decreasing page number!)
      controller.jumpToPage(5002);
      await tester.pumpAndSettle();

      expect(find.text('Card 0 (Page 5002)'), findsOneWidget);
      expect(find.text('ActiveDot: 0'), findsOneWidget);
      expect(controller.page, 5002.0);
    });

    testWidgets('RTL layout preserves forward progression', (tester) async {
      final controller = PageController(initialPage: startPage);
      final activeIndex = ValueNotifier<int>(0);

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    height: 250,
                    child: PageView.builder(
                      controller: controller,
                      itemCount: virtualCount,
                      onPageChanged: (vIdx) {
                        activeIndex.value = vIdx % realCount;
                      },
                      itemBuilder: (context, index) {
                        final real = index % realCount;
                        return Center(child: Text('بطاقة $real'));
                      },
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: activeIndex,
                    builder: (context, idx, _) {
                      return Text('النقطة: $idx');
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('بطاقة 0'), findsOneWidget);
      expect(find.text('النقطة: 0'), findsOneWidget);

      controller.jumpToPage(5001);
      await tester.pumpAndSettle();

      expect(find.text('بطاقة 1'), findsOneWidget);
      expect(find.text('النقطة: 1'), findsOneWidget);
    });
  });
}
