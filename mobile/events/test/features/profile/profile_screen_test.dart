import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/app_back_button.dart';
import 'package:events/src/features/profile/presentation/screens/profile_screen.dart';

void main() {
  group('ProfileScreen Localization & Overflow Hardening Tests', () {
    Widget buildTestWidget({
      required AuthProvider authProvider,
      Locale locale = const Locale('ar'),
      double screenWidth = 360,
    }) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: MaterialApp(
          locale: locale,
          theme: AppTheme.buildDarkTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          home: MediaQuery(
            data: MediaQueryData(size: Size(screenWidth, 800)),
            child: const ProfileScreen(),
          ),
        ),
      );
    }

    testWidgets(
      'never displays raw UUIDs when tenantSlug and user id are UUIDs in Arabic',
      (tester) async {
        final auth = AuthProvider();
        auth.setAuthenticated(
          role: 'owner',
          tenantSlug: '941a63c7-9fb0-4e03-9c03-516c606b9577',
          username: '941a63c7-9fb0-4e03-9c03-516c606b9577',
        );

        await tester.pumpWidget(
          buildTestWidget(authProvider: auth, locale: const Locale('ar')),
        );
        await tester.pumpAndSettle();

        // Verify raw UUID is NEVER rendered anywhere on screen
        expect(find.text('941a63c7-9fb0-4e03-9c03-516c606b9577'), findsNothing);

        // Verify friendly fallback name "المنظم" is shown for displayName, role chip, and role info row
        expect(find.text('المنظم'), findsNWidgets(3));

        // Verify workspace label and fallback value are "مساحة العمل"
        expect(find.text('مساحة العمل'), findsNWidgets(2));

        // Verify avatar initial is "ا" (Alef from المنظم)
        expect(find.text('ا'), findsOneWidget);
        expect(find.text('0'), findsNothing);
        expect(find.text('O'), findsNothing);
      },
    );

    testWidgets('renders custom name and initial when provided', (
      tester,
    ) async {
      final auth = AuthProvider();
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: '941a63c7-9fb0-4e03-9c03-516c606b9577',
        fullName: 'محمود أبو قمر',
        organizationName: 'مؤسسة فعاليات',
      );

      await tester.pumpWidget(
        buildTestWidget(authProvider: auth, locale: const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('محمود أبو قمر'), findsOneWidget);
      expect(find.text('مؤسسة فعاليات'), findsOneWidget);
      expect(find.text('م'), findsOneWidget); // Initial for "محمود"
    });

    testWidgets('renders without overflow on narrow 320px screen in RTL', (
      tester,
    ) async {
      final auth = AuthProvider();
      auth.setAuthenticated(
        role: 'owner',
        tenantSlug: '941a63c7-9fb0-4e03-9c03-516c606b9577',
        fullName: 'اسم منظم طويل جداً لاختبار عدم التجاوز',
        organizationName: 'مؤسسة الفعاليات والمؤتمرات الكبرى العالمية',
      );

      await tester.pumpWidget(
        buildTestWidget(
          authProvider: auth,
          locale: const Locale('ar'),
          screenWidth: 320,
        ),
      );
      await tester.pumpAndSettle();

      // Zero exceptions and overflow-free rendering
      expect(tester.takeException(), isNull);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(AppBackButton), findsOneWidget);
    });
  });
}
