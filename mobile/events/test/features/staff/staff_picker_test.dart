import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_picker_sheet.dart';

class MockStaffRepoForPicker extends Fake implements StaffRepository {
  @override
  Future<List<StaffMemberModel>> getStaffList({
    bool? isActive,
    String? status,
    int? assignedEvent,
    String? search,
  }) async {
    return [];
  }
}

void main() {
  testWidgets(
    'StaffPickerSheet displays invited and active staff without blocking',
    (tester) async {
      final mockRepo = MockStaffRepoForPicker();
      final staffProv = StaffProvider(mockRepo);

      final s1 = StaffMemberModel(
        id: 1,
        fullName: 'Yousef Gatekeeper',
        phoneNumber: '0911234567',
        isActive: true,
        status: 'invited',
      );
      final s2 = StaffMemberModel(
        id: 2,
        fullName: 'Bilal Gatekeeper',
        phoneNumber: '0921234567',
        isActive: true,
        status: 'active',
      );
      final s3 = StaffMemberModel(
        id: 3,
        fullName: 'Deactivated Gatekeeper',
        phoneNumber: '0931234567',
        isActive: false,
        status: 'disabled',
      );

      staffProv.allStaff.addAll([s1, s2, s3]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<StaffProvider>.value(value: staffProv),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: Scaffold(
              body: StaffPickerSheet(eventId: 10, isMultiSelect: true),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify s1 (invited) and s2 (active) are displayed, while s3 (disabled) is not
      expect(find.text('Yousef Gatekeeper'), findsOneWidget);
      expect(find.text('Bilal Gatekeeper'), findsOneWidget);
      expect(find.text('Deactivated Gatekeeper'), findsNothing);

      // Tap Yousef to select
      await tester.tap(find.text('Yousef Gatekeeper'));
      await tester.pumpAndSettle();

      // Verify selected count badge shows '1'
      expect(find.text('1'), findsOneWidget);
    },
  );
}
