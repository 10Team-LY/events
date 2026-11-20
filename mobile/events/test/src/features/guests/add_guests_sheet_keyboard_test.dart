import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/widgets/app_phone_field.dart';
import 'package:events/src/core/widgets/app_text_field.dart';
import 'package:events/src/features/guests/data/models/directory_guest_model.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:events/src/features/guests/presentation/widgets/add_guests_sheet.dart';

class _FakeDirectoryGuestRepository implements DirectoryGuestRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Map<String, dynamic>> bulkCreate({
    required List<Map<String, dynamic>> guests,
    int? eventId,
    List<int>? groupIds,
    String onDuplicate = 'skip',
  }) async {
    return {
      'created_count': guests.length,
      'updated_count': 0,
      'duplicates_count': 0,
      'duplicates': [],
      'errors': [],
    };
  }

  @override
  Future<List<GuestGroupModel>> fetchGroups() async => [];

  @override
  Future<PaginatedDirectoryGuestsResponse> fetchGuests({
    String? search,
    int? groupId,
    bool? isActive,
    String? ordering,
    int page = 1,
    int pageSize = 50,
  }) async {
    return PaginatedDirectoryGuestsResponse(
      guests: [],
      totalCount: 0,
      hasNext: false,
    );
  }
}

class _FakeGuestRepository implements GuestRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AddGuestsSheet Keyboard-Aware Tests', () {
    testWidgets('Action buttons remain visible above virtual keyboard in Quick Add tab', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final fakeDirRepo = _FakeDirectoryGuestRepository();
      final fakeGuestRepo = _FakeGuestRepository();
      final dirProvider = DirectoryGuestsProvider(fakeDirRepo);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<DirectoryGuestRepository>.value(value: fakeDirRepo),
            Provider<GuestRepository>.value(value: fakeGuestRepo),
            ChangeNotifierProvider<DirectoryGuestsProvider>.value(value: dirProvider),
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
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () => AddGuestsSheet.show(context),
                    child: const Text('Open Add Guests'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Open AddGuestsSheet
      await tester.tap(find.text('Open Add Guests'));
      await tester.pumpAndSettle();

      // Switch to Quick Add tab (Tab 3: index 2)
      await tester.tap(find.byIcon(Icons.person_add_alt_rounded));
      await tester.pumpAndSettle();

      // Assert Save Guest and Add Another buttons exist
      expect(find.text('Save Guest'), findsOneWidget);
      expect(find.text('Add Another'), findsOneWidget);

      final saveButtonInitial = tester.getRect(find.text('Save Guest'));

      // Simulate soft keyboard appearance (320px inset)
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();

      // Assert zero exceptions and buttons remain visible and rendered
      final ex = tester.takeException();
      if (ex is FlutterError) {
        debugPrint(ex.toStringDeep());
      }
      expect(ex, isNull);
      expect(find.text('Save Guest'), findsOneWidget);
      expect(find.text('Add Another'), findsOneWidget);

      final saveButtonWithKeyboard = tester.getRect(find.text('Save Guest'));

      // The button must have been lifted above the keyboard
      expect(saveButtonInitial.bottom - saveButtonWithKeyboard.bottom, closeTo(320, 1.0));

      // Enter name and phone into Quick Add inputs
      final nameFinder = find.descendant(
        of: find.byWidgetPredicate((w) => w is AppTextField && w.name == 'guest_name'),
        matching: find.byType(TextField),
      );
      final phoneFinder = find.descendant(
        of: find.byType(AppPhoneField),
        matching: find.byType(TextField),
      );

      await tester.enterText(nameFinder, 'Salim Ahmed');
      await tester.enterText(phoneFinder, '912345678');
      await tester.pumpAndSettle();

      // Tap Add Another to queue
      await tester.tap(find.text('Add Another'));
      await tester.pumpAndSettle();

      // Buttons remain visible above virtual keyboard
      expect(find.text('Save Guest'), findsOneWidget);
      expect(find.text('Add Another'), findsOneWidget);

      // Dismiss virtual keyboard
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      // Verify queued item appears on screen
      expect(find.textContaining('Salim Ahmed'), findsOneWidget);
      expect(find.text('Save Guest'), findsOneWidget);

      // Drain any pending toast animations/timers
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Paste List tab keeps Validate and Preview button visible above keyboard', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final fakeDirRepo = _FakeDirectoryGuestRepository();
      final fakeGuestRepo = _FakeGuestRepository();
      final dirProvider = DirectoryGuestsProvider(fakeDirRepo);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<DirectoryGuestRepository>.value(value: fakeDirRepo),
            Provider<GuestRepository>.value(value: fakeGuestRepo),
            ChangeNotifierProvider<DirectoryGuestsProvider>.value(value: dirProvider),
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
                builder: (context) {
                  return ElevatedButton(
                    onPressed: () => AddGuestsSheet.show(context),
                    child: const Text('Open Add Guests'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Open AddGuestsSheet
      await tester.tap(find.text('Open Add Guests'));
      await tester.pumpAndSettle();

      // Switch to Paste List tab (Tab 2: index 1)
      await tester.tap(find.byIcon(Icons.paste_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Validate & Preview'), findsOneWidget);

      final validateInitial = tester.getRect(find.text('Validate & Preview'));

      // Raise virtual keyboard
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Validate & Preview'), findsOneWidget);

      final validateWithKeyboard = tester.getRect(find.text('Validate & Preview'));
      expect(validateInitial.bottom - validateWithKeyboard.bottom, closeTo(300, 1.0));
    });
  });
}
