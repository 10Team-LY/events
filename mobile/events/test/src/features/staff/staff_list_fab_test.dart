import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/always_right_fab_location.dart';
import 'package:events/src/core/widgets/app_empty_state.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/screens/staff_list_screen.dart';

class _FakeStaffRepository extends Fake implements StaffRepository {
  List<StaffMemberModel> staffList = [
    StaffMemberModel(
      id: 1,
      fullName: 'Ahmad Al-Ghamdi',
      phoneNumber: '+218921112233',
      role: 'staff',
      isActive: true,
      status: 'active',
    ),
  ];

  @override
  Future<List<StaffMemberModel>> getStaffList({
    bool? isActive,
    String? status,
    int? assignedEvent,
    String? search,
  }) async => staffList;
}

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  bool get isAuthenticated => true;

  @override
  String? get role => 'owner';

  @override
  bool get isOwner => true;

  @override
  bool get isStaff => false;

  @override
  String? get tenantSlug => 'test-tenant';

  @override
  bool hasPermission(String permission) => true;
}

void main() {
  testWidgets(
    'StaffListScreen FAB uses AlwaysRightFloatFabLocation and scales down with keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final staffRepo = _FakeStaffRepository();
      final staffProv = StaffProvider(staffRepo);
      final authProv = _FakeAuthProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<StaffProvider>.value(value: staffProv),
            ChangeNotifierProvider<AuthProvider>.value(value: authProv),
            Provider<StaffRepository>.value(value: staffRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('ar')],
            locale: const Locale('en'),
            home: const StaffListScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify FAB is placed via Scaffold floatingActionButtonLocation
      final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold));
      final fabScaffold = scaffolds.firstWhere(
        (s) => s.floatingActionButtonLocation != null,
        orElse: () => scaffolds.first,
      );
      expect(
        fabScaffold.floatingActionButtonLocation,
        isA<AlwaysRightFloatFabLocation>(),
      );

      // Verify FAB is extended initially
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // Simulate software keyboard opening (300px inset)
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Find the AnimatedScale wrapping the FAB
      final scaleFinder = find.ancestor(
        of: find.byType(FloatingActionButton),
        matching: find.byType(AnimatedScale),
      );
      expect(scaleFinder, findsOneWidget);

      final scaleWidget = tester.widget<AnimatedScale>(scaleFinder);
      expect(scaleWidget.scale, equals(0.0));
    },
  );

  testWidgets(
    'StaffListScreen Empty State displays AppEmptyState and hides FAB',
    (tester) async {
      final staffRepo = _FakeStaffRepository()..staffList = [];
      final staffProv = StaffProvider(staffRepo);
      final authProv = _FakeAuthProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<StaffProvider>.value(value: staffProv),
            ChangeNotifierProvider<AuthProvider>.value(value: authProv),
            Provider<StaffRepository>.value(value: staffRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('ar')],
            locale: const Locale('en'),
            home: const StaffListScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Centered empty state must be shown with action button
      expect(find.byType(AppEmptyState), findsOneWidget);
      expect(find.text('No staff members yet'), findsOneWidget);
      expect(find.text('+ Add Staff'), findsOneWidget);

      // FAB must be completely hidden
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );
}
