import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_empty_state.dart';
import 'package:events/src/core/widgets/app_pull_to_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppPullToRefresh and AppEmptyState layout tests', () {
    testWidgets(
      'renders AppPullToRefresh with wrapWithScrollable and AppEmptyState containing AppButton without intrinsic exceptions',
      (tester) async {
        bool refreshed = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppPullToRefresh(
                wrapWithScrollable: true,
                onRefresh: () async {
                  refreshed = true;
                },
                child: AppEmptyState(
                  icon: Icons.event_available_rounded,
                  title: 'No Events Yet',
                  description: 'Create your first event to get started.',
                  actionLabel: 'Create First Event',
                  onAction: () {},
                ),
              ),
            ),
          ),
        );

        // Verify widgets are in tree
        expect(find.text('No Events Yet'), findsOneWidget);
        expect(find.text('Create First Event'), findsOneWidget);
        expect(find.byType(AppButton), findsOneWidget);

        // Test pull-to-refresh drag gesture
        await tester.fling(
          find.text('No Events Yet'),
          const Offset(0.0, 300.0),
          1000.0,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(refreshed, isTrue);
      },
    );

    testWidgets(
      'AppButton functions safely inside IntrinsicHeight and IntrinsicWidth',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: IntrinsicHeight(
                child: IntrinsicWidth(
                  child: AppButton(label: 'Intrinsic Button', onPressed: () {}),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Intrinsic Button'), findsOneWidget);
      },
    );
  });
}
