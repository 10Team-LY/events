import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_stacked_bar.dart';

void main() {
  testWidgets('AppStackedBar returns shrink when total is 0', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppStackedBar(confirmed: 0, declined: 0, pending: 0),
        ),
      ),
    );
    expect(find.byType(SizedBox), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('AppStackedBar displays segments and legend when total > 0', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppStackedBar(confirmed: 10, declined: 2, pending: 3),
        ),
      ),
    );
    expect(find.text('10'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });
}
