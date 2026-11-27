import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_confirmation_dialog.dart';
import 'package:events/src/core/theme/app_theme.dart';

void main() {
  testWidgets(
    'AppConfirmationDialog renders title, message, and action buttons',
    (tester) async {
      bool? confirmedResult;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmedResult = await AppConfirmationDialog.show(
                    context,
                    title: 'Delete Staff?',
                    message:
                        'Are you sure you want to delete this staff member?',
                    confirmLabel: 'Delete',
                    cancelLabel: 'Cancel',
                    isDestructive: true,
                    icon: Icons.delete_outline_rounded,
                  );
                },
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      // Tap to open dialog
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Verify dialog elements exist
      expect(find.text('Delete Staff?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to delete this staff member?'),
        findsOneWidget,
      );
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);

      // Tap confirm button
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Verify dialog popped with true
      expect(confirmedResult, isTrue);
      expect(find.byType(AppConfirmationDialog), findsNothing);
    },
  );

  testWidgets('AppConfirmationDialog returns false on cancel tap', (
    tester,
  ) async {
    bool? confirmedResult;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                confirmedResult = await AppConfirmationDialog.show(
                  context,
                  title: 'Reset Password?',
                  message: 'This will reset the temporary password.',
                  confirmLabel: 'Reset',
                );
              },
              child: const Text('Open Dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Dialog'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(confirmedResult, isFalse);
    expect(find.byType(AppConfirmationDialog), findsNothing);
  });
}
