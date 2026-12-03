import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/features/contacts_import/domain/models/import_contact_model.dart';
import 'package:events/src/features/contacts_import/presentation/widgets/contact_import_sheet.dart';
import 'package:material_ui/material_ui.dart';

Widget createTestWidget({
  required Widget child,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en'), Locale('ar')],
    theme: ThemeData.dark().copyWith(extensions: [AppColors.dark]),
    home: Scaffold(body: child),
  );
}

void main() {
  group('ContactImportSheet Widget Tests', () {
    testWidgets('renders source chooser when opened without initial source', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          child: const ContactImportSheet(target: ImportTarget.guests),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choose Import Method'), findsOneWidget);
      expect(find.text('Import from Contacts'), findsOneWidget);
      expect(find.text('Import from VCF File'), findsOneWidget);
      expect(find.byIcon(Icons.contacts_rounded), findsOneWidget);
      expect(find.byIcon(Icons.upload_file_rounded), findsOneWidget);
    });

    testWidgets('renders in Arabic RTL properly', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          locale: const Locale('ar'),
          child: const ContactImportSheet(target: ImportTarget.staff),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('اختر طريقة الاستيراد'), findsOneWidget);
      expect(find.text('استيراد من جهات الاتصال'), findsOneWidget);
      expect(find.text('استيراد من ملف VCF'), findsOneWidget);
    });

    testWidgets(
      'staff target starts unselected without Select All and allows manual tap collection',
      (tester) async {
        tester.view.physicalSize = const Size(320, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          createTestWidget(
            child: ContactImportSheet(
              target: ImportTarget.staff,
              initialSource: ImportSource.phoneContacts,
              debugInitialContacts: [
                ImportContactModel(
                  id: 's1',
                  name: 'Nora Staff',
                  phoneNumbers: ['0911111111'],
                  selectedPhone: '0911111111',
                  source: ImportSource.phoneContacts,
                ),
                ImportContactModel(
                  id: 's2',
                  name: 'Tariq Staff',
                  phoneNumbers: ['0922222222'],
                  selectedPhone: '0922222222',
                  source: ImportSource.phoneContacts,
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Select All'), findsNothing);
        expect(find.text('Deselect All'), findsNothing);
        expect(find.text('Import 0 Staff'), findsOneWidget);

        // Tap Nora Staff card to select manually
        await tester.tap(find.text('Nora Staff'));
        await tester.pumpAndSettle();

        expect(find.text('Deselect All'), findsOneWidget);
        expect(find.text('Import 1 Staff'), findsOneWidget);
      },
    );
  });
}
