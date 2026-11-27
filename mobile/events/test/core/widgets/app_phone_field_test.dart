import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/models/country_code.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/app_phone_field.dart';
import 'package:events/src/core/widgets/country_picker_bottom_sheet.dart';

Widget buildTestWidget({
  required Widget child,
  ThemeData? theme,
  Locale? locale,
}) {
  return MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale ?? const Locale('en'),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CountryCodes Catalog & Extraction Tests', () {
    test('Default country is strictly Libya (+218, LY)', () {
      expect(CountryCodes.defaultCountry.dialCode, equals('+218'));
      expect(CountryCodes.defaultCountry.isoCode, equals('LY'));
      expect(CountryCodes.defaultCountry.flag, equals('🇱🇾'));
      expect(CountryCodes.defaultCountry.nameEn, equals('Libya'));
      expect(CountryCodes.defaultCountry.nameAr, equals('ليبيا'));
      expect(CountryCodes.all.first, equals(CountryCodes.defaultCountry));
    });

    test('extractCountry correctly parses Libyan phone numbers', () {
      final res1 = CountryCodes.extractCountry('+218927633595');
      expect(res1.country.dialCode, equals('+218'));
      expect(res1.nationalNumber, equals('927633595'));

      final res2 = CountryCodes.extractCountry('00218927633595');
      expect(res2.country.dialCode, equals('+218'));
      expect(res2.nationalNumber, equals('927633595'));

      final res3 = CountryCodes.extractCountry('0927633595');
      expect(res3.country.dialCode, equals('+218'));
      expect(res3.nationalNumber, equals('927633595'));
    });

    test('extractCountry correctly parses other international numbers', () {
      final saudi = CountryCodes.extractCountry('+966501234567');
      expect(saudi.country.dialCode, equals('+966'));
      expect(saudi.country.isoCode, equals('SA'));
      expect(saudi.nationalNumber, equals('501234567'));

      final egypt = CountryCodes.extractCountry('+201012345678');
      expect(egypt.country.dialCode, equals('+20'));
      expect(egypt.country.isoCode, equals('EG'));
      expect(egypt.nationalNumber, equals('1012345678'));
    });
  });

  group('AppPhoneField Widget & UI Tests', () {
    testWidgets('renders Libya flag and +218 prefix by default', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(child: const AppPhoneField(labelText: 'Phone Number')),
      );
      await tester.pumpAndSettle();

      expect(find.text('🇱🇾'), findsOneWidget);
      expect(find.text('+218'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
    });

    testWidgets(
      'formats national input with local 0 into valid +218 E.164 string',
      (tester) async {
        String emitted = '';

        await tester.pumpWidget(
          buildTestWidget(
            child: AppPhoneField(onChanged: (full) => emitted = full),
          ),
        );
        await tester.pumpAndSettle();

        // Enter 0927633595
        await tester.enterText(find.byType(TextField), '0927633595');
        await tester.pumpAndSettle();

        // The emitted number must strip local '0' and prepend +218
        expect(emitted, equals('+218927633595'));
      },
    );

    testWidgets(
      'pasting full international number automatically switches country and national number',
      (tester) async {
        String emitted = '';

        await tester.pumpWidget(
          buildTestWidget(
            child: AppPhoneField(onChanged: (full) => emitted = full),
          ),
        );
        await tester.pumpAndSettle();

        // Paste Saudi phone number
        await tester.enterText(find.byType(TextField), '+966501234567');
        await tester.pumpAndSettle();

        // Flag and dial code must update to Saudi Arabia
        expect(find.text('🇸🇦'), findsOneWidget);
        expect(find.text('+966'), findsOneWidget);
        expect(emitted, equals('+966501234567'));
      },
    );

    testWidgets(
      'tapping country selector opens CountryPickerBottomSheet and selects new country',
      (tester) async {
        String emitted = '';

        await tester.pumpWidget(
          buildTestWidget(
            child: AppPhoneField(onChanged: (full) => emitted = full),
          ),
        );
        await tester.pumpAndSettle();

        // Tap country prefix button
        await tester.tap(find.text('+218'));
        await tester.pumpAndSettle();

        // Verify bottom sheet opened
        expect(find.byType(CountryPickerBottomSheet), findsOneWidget);

        // Search for Egypt
        await tester.enterText(find.byType(TextField).last, 'Egypt');
        await tester.pumpAndSettle();

        // Tap Egypt in list
        await tester.tap(find.text('Egypt').last);
        await tester.pumpAndSettle();

        // Selector must now display Egypt
        expect(find.text('🇪🇬'), findsOneWidget);
        expect(find.text('+20'), findsOneWidget);

        // Enter Egyptian number
        await tester.enterText(find.byType(TextField), '1012345678');
        await tester.pumpAndSettle();

        expect(emitted, equals('+201012345678'));
      },
    );

    testWidgets(
      'readOnly: true disables country picker and locks text input with proper styling',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            child: const AppPhoneField(
              initialValue: '+218927633595',
              readOnly: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('🇱🇾'), findsOneWidget);
        expect(find.text('+218'), findsOneWidget);
        expect(find.text('927633595'), findsOneWidget);

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.readOnly, isTrue);

        // Tapping country prefix should not open picker
        await tester.tap(find.text('+218'));
        await tester.pumpAndSettle();
        expect(find.byType(CountryPickerBottomSheet), findsNothing);
      },
    );
  });
}
