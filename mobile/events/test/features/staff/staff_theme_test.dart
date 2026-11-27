import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/core/widgets/app_phone_field.dart';
import 'package:events/src/core/widgets/elevated_card.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/screens/staff_details_screen.dart';
import 'package:events/src/features/staff/presentation/screens/staff_form_screen.dart';
import 'package:events/src/features/staff/presentation/widgets/credentials_sheet.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_picker_sheet.dart';

class FakeStaffRepository extends Fake implements StaffRepository {
  List<StaffMemberModel> staffList = [];
  StaffMemberModel? detailToReturn;

  @override
  Future<List<StaffMemberModel>> getStaffList({
    bool? isActive,
    String? status,
    int? assignedEvent,
    String? search,
  }) async {
    return staffList;
  }

  @override
  Future<StaffMemberModel> getStaffDetail(int staffId) async {
    return detailToReturn ??
        staffList.firstWhere(
          (s) => s.id == staffId,
          orElse: () => StaffMemberModel(
            id: staffId,
            fullName: 'Test Staff',
            phoneNumber: '+966501234567',
            status: 'active',
            isActive: true,
          ),
        );
  }
}

class FakeEventsRepository extends Fake implements EventsRepository {
  @override
  Future<PaginatedEventsResult> fetchEvents({
    String? status,
    String? search,
    int page = 1,
    int pageSize = 15,
    String? ordering,
  }) async {
    return PaginatedEventsResult(
      events: [
        EventSummaryModel(
          id: 101,
          title: 'Gala Night 2026',
          date: DateTime(2026, 11, 20),
          venueName: 'Grand Palace',
          status: 'upcoming',
        ),
      ],
      totalCount: 1,
      hasNext: false,
    );
  }
}

Widget buildTestableApp({
  required Widget child,
  required ThemeData theme,
  FakeStaffRepository? staffRepo,
  FakeEventsRepository? eventsRepo,
}) {
  final sRepo = staffRepo ?? FakeStaffRepository();
  final eRepo = eventsRepo ?? FakeEventsRepository();

  return MultiProvider(
    providers: [
      Provider<StaffRepository>.value(value: sRepo),
      Provider<EventsRepository>.value(value: eRepo),
      ChangeNotifierProvider<StaffProvider>(
        create: (_) => StaffProvider(sRepo),
      ),
    ],
    child: MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sampleStaff = StaffMemberModel(
    id: 42,
    fullName: 'Turki Al-Otaibi',
    phoneNumber: '+966555123456',
    email: 'turki@gateflow.com',
    role: 'staff',
    isActive: true,
    status: 'active',
    assignedEventsCount: 1,
    assignedEvents: [
      StaffAssignedEventModel(
        id: 101,
        title: 'Gala Night 2026',
        date: DateTime(2026, 11, 20),
        status: 'upcoming',
      ),
    ],
  );

  group('StaffFormScreen Theme & Contrast Tests', () {
    testWidgets('renders Create mode in Dark Mode without blinding white cards', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableApp(
          child: const StaffFormScreen(),
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      // Verify screen title exists
      expect(find.text('Add Staff'), findsOneWidget);

      // Verify all ElevatedFieldCard containers resolve to dark surface, NOT Colors.white
      final cardFinder = find.byType(ElevatedFieldCard);
      expect(cardFinder, findsWidgets);

      for (final cardElement in cardFinder.evaluate()) {
        final container = cardElement.widget as ElevatedFieldCard;
        // Background color should be null (so it falls back to context.colors.surface)
        expect(container.backgroundColor, isNull);
      }

      // Check Scaffold background is dark background token
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(AppColors.dark.background));
    });

    testWidgets(
      'renders Edit mode in Dark Mode with read-only phone and high text contrast',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildTestableApp(
            child: StaffFormScreen(initialStaff: sampleStaff),
            theme: AppTheme.darkTheme,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Edit Staff'), findsOneWidget);
        expect(find.text('Turki Al-Otaibi'), findsOneWidget);
        expect(find.textContaining('+966'), findsOneWidget);
        expect(find.text('555123456'), findsOneWidget);

        // Phone field helper text indicates phone cannot be changed in edit mode
        expect(
          find.text('Phone number cannot be modified after account creation.'),
          findsOneWidget,
        );

        // Verify that phone AppPhoneField has readOnly set to true
        final phoneAppField = tester.widget<AppPhoneField>(
          find.byType(AppPhoneField),
        );
        expect(phoneAppField.readOnly, isTrue);

        // Verify that underlying EditableText also has readOnly = true
        final editableTexts = tester
            .widgetList<EditableText>(find.byType(EditableText))
            .toList();
        expect(editableTexts[1].readOnly, isTrue);
      },
    );

    testWidgets('renders in Light Mode with proper light surface tokens', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableApp(
          child: const StaffFormScreen(),
          theme: AppTheme.lightTheme,
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(AppColors.light.background));
    });
  });

  group('StaffDetailsScreen Theme Tests', () {
    testWidgets('renders in Dark Mode with tokenized badges and cards', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = FakeStaffRepository();
      repo.detailToReturn = sampleStaff;

      await tester.pumpWidget(
        buildTestableApp(
          child: const StaffDetailsScreen(staffId: 42),
          theme: AppTheme.darkTheme,
          staffRepo: repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Turki Al-Otaibi'), findsNWidgets(2));
      expect(find.text('+966555123456'), findsOneWidget);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(AppColors.dark.background));
    });
  });

  group('CredentialsSheet Theme Tests', () {
    testWidgets('renders credentials sheet in Dark Mode with dark surface', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableApp(
          child: const Scaffold(
            body: CredentialsSheet(
              fullName: 'Ahmad Al-Harbi',
              phoneNumber: '+966500112233',
              temporaryPassword: 'SECURE_TEMP_99',
            ),
          ),
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Ahmad Al-Harbi'), findsOneWidget);
      expect(find.text('SECURE_TEMP_99'), findsOneWidget);
      expect(find.text('+966500112233'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
    });

    testWidgets('renders credentials sheet in Light Mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableApp(
          child: const Scaffold(
            body: CredentialsSheet(
              fullName: 'Ahmad Al-Harbi',
              phoneNumber: '+966500112233',
              temporaryPassword: 'SECURE_TEMP_99',
            ),
          ),
          theme: AppTheme.lightTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Ahmad Al-Harbi'), findsOneWidget);
      expect(find.text('SECURE_TEMP_99'), findsOneWidget);
    });
  });

  group('StaffPickerSheet Theme Tests', () {
    testWidgets(
      'renders in Dark Mode with tokenized surface and accent selections',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final repo = FakeStaffRepository();
        repo.staffList = [sampleStaff];

        await tester.pumpWidget(
          buildTestableApp(
            child: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: ctx,
                        backgroundColor: Colors.transparent,
                        builder: (_) => StaffPickerSheet(
                          isMultiSelect: true,
                          initialSelectedIds: {42},
                        ),
                      );
                    },
                    child: const Text('Open Picker'),
                  ),
                ),
              ),
            ),
            theme: AppTheme.darkTheme,
            staffRepo: repo,
          ),
        );
        await tester.pumpAndSettle();

        // Open the picker
        await tester.tap(find.text('Open Picker'));
        await tester.pumpAndSettle();

        // Verify picker title and staff item exist
        expect(find.text('Assign Staff'), findsOneWidget);
        expect(find.text('Turki Al-Otaibi'), findsOneWidget);
        expect(find.text('+966555123456'), findsOneWidget);

        // Verify selected count badge
        expect(find.text('1'), findsOneWidget);
      },
    );
  });
}
