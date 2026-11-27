import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_keyboard_aware_sheet.dart';
import 'package:events/src/core/widgets/app_phone_field.dart';
import 'package:events/src/core/widgets/app_text_field.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_form_sheet.dart';

class _FakeStaffRepository extends Fake implements StaffRepository {
  List<StaffMemberModel> staffList = [];

  @override
  Future<List<StaffMemberModel>> getStaffList({
    bool? isActive,
    String? status,
    int? assignedEvent,
    String? search,
  }) async => staffList;

  @override
  Future<CreateStaffResponse> createStaff({
    required String fullName,
    required String phoneNumber,
    String? email,
    List<int>? eventIds,
    String? defaultRole,
  }) async {
    final staff = StaffMemberModel(
      id: 99,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email ?? '',
      role: 'staff',
      defaultRole: defaultRole ?? 'gate_scanner',
      isActive: true,
      status: 'active',
      assignedEventsCount: eventIds?.length ?? 0,
    );
    staffList.add(staff);
    return CreateStaffResponse(
      staff: staff,
      temporaryPassword: 'TEMP_PASS_123',
    );
  }
}

class _FakeEventsRepository extends Fake implements EventsRepository {
  @override
  Future<PaginatedEventsResult> fetchEvents({
    String? status,
    String? search,
    String? ordering,
    int page = 1,
    int pageSize = 20,
  }) async {
    return PaginatedEventsResult(
      events: [
        EventSummaryModel(
          id: 1,
          title: 'Gala Night 2026',
          date: DateTime(2026, 12, 1),
          venueName: 'Royal Hall',
          status: 'upcoming',
        ),
      ],
      totalCount: 1,
      hasNext: false,
    );
  }
}

void main() {
  testWidgets(
    'StaffFormSheet renders header, scrollable fields, and sticky footer above keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final staffRepo = _FakeStaffRepository();
      final eventsRepo = _FakeEventsRepository();
      final staffProv = StaffProvider(staffRepo);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<StaffProvider>.value(value: staffProv),
            Provider<EventsRepository>.value(value: eventsRepo),
            Provider<StaffRepository>.value(value: staffRepo),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('ar')],
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => StaffFormSheet.show(ctx),
                  child: const Text('Open Staff Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      // Open sheet
      await tester.tap(find.text('Open Staff Sheet'));
      await tester.pumpAndSettle();

      // Verify sheet exists
      expect(find.byType(StaffFormSheet), findsOneWidget);
      expect(find.byType(AppKeyboardAwareSheet), findsOneWidget);
      expect(
        find.widgetWithText(AppKeyboardAwareSheet, 'Add Staff'),
        findsOneWidget,
      );

      // Find submit button
      final submitBtnFinder = find.widgetWithText(
        AppButton,
        'Create Staff & Generate Credentials',
      );
      expect(submitBtnFinder, findsOneWidget);

      final initialBtnY = tester.getTopLeft(submitBtnFinder).dy;

      // Simulate software keyboard opening (300px inset)
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      final keyboardBtnY = tester.getTopLeft(submitBtnFinder).dy;

      // Verify button moved UP to stay above the 300px keyboard
      expect(keyboardBtnY, lessThan(initialBtnY));
      expect(keyboardBtnY, lessThanOrEqualTo(500.0)); // 800 - 300 = 500

      // Verify form fields can still be interacted with
      expect(find.byType(AppTextField), findsWidgets);
      expect(find.byType(AppPhoneField), findsOneWidget);
    },
  );
}
