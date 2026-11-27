import 'package:events/src/core/widgets/app_keyboard_aware_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppKeyboardAwareSheet Tests', () {
    testWidgets(
      'Renders header, scrollable content, and fixed footer above keyboard',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

        const footerButtonKey = Key('footer_button');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return Center(
                    child: ElevatedButton(
                      onPressed: () {
                        AppKeyboardAwareSheet.show(
                          context: context,
                          builder: (_) => AppKeyboardAwareSheet(
                            title: 'Test Form Sheet',
                            content: ListView(
                              children: const [
                                TextField(
                                  decoration: InputDecoration(
                                    hintText: 'Enter name',
                                  ),
                                ),
                                SizedBox(height: 500),
                                Text('Bottom of form'),
                              ],
                            ),
                            footer: ElevatedButton(
                              key: footerButtonKey,
                              onPressed: () {},
                              child: const Text('Save Form'),
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Sheet'),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        // Open sheet
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(find.text('Test Form Sheet'), findsOneWidget);
        expect(find.byKey(footerButtonKey), findsOneWidget);

        final initialFooterRect = tester.getRect(find.byKey(footerButtonKey));

        // Simulate soft keyboard appearance (300px inset)
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();

        final keyboardFooterRect = tester.getRect(find.byKey(footerButtonKey));

        // Footer must be lifted up by 300px
        expect(
          initialFooterRect.bottom - keyboardFooterRect.bottom,
          closeTo(300, 1.0),
        );
        expect(find.byKey(footerButtonKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
