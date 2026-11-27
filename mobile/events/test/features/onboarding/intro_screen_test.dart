import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/locale_provider.dart';
import 'package:events/src/features/onboarding/presentation/onboarding_screen.dart';

Widget _buildTestWidget({Locale locale = const Locale('en')}) {
  return ChangeNotifierProvider(
    create: (_) => LocaleProvider(initialLocale: locale),
    child: Builder(
      builder: (context) {
        final loc = context.watch<LocaleProvider>().locale;
        return MaterialApp(
          locale: loc,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const IntroScreen(),
        );
      },
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'IntroScreen renders Slide 1 and advances to Slide 2 and 3 via Next button',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestWidget());
      await tester.pumpAndSettle();

      // Slide 1 initial state
      expect(find.text('Run every event from one place'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('I already have an account'), findsNothing);

      // Tap "Next" -> Slide 2
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Invite guests on WhatsApp'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      // Tap "Next" -> Slide 3
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Fast check-in, even offline'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('I already have an account'), findsNothing);
    },
  );

  testWidgets('IntroScreen renders Arabic copy in RTL directionality', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestWidget(locale: const Locale('ar')));
    await tester.pumpAndSettle();

    // Arabic Slide 1 headline
    expect(find.text('نظّم فعالياتك من مكان واحد'), findsOneWidget);
    expect(
      find.text('الصالات والضيوف والدعوات، كلها من هاتفك.'),
      findsOneWidget,
    );
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);
  });

  testWidgets(
    'IntroScreen adapts to small screen (320x568) without RenderFlex overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320 * 2.0, 568 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestWidget());
      await tester.pumpAndSettle();

      // Should build without throwing any layout or overflow exception
      expect(tester.takeException(), isNull);
      expect(find.text('Run every event from one place'), findsOneWidget);
    },
  );

  testWidgets('IntroScreen adapts to 200% text scale without overflow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: _buildTestWidget(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Run every event from one place'), findsOneWidget);
  });
}
