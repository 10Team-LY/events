import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:drift/native.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/features/guests/data/models/directory_guest_model.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:events/src/features/events/presentation/widgets/select_guests_sheet.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';

class MockEventsRepository extends Fake implements EventsRepository {
  @override
  Future<PaginatedEventsResult> fetchEvents({
    String? status,
    bool? isActive,
    String? search,
    String? ordering,
    int? venueId,
    int page = 1,
    int pageSize = 20,
  }) async {
    return const PaginatedEventsResult(
      events: [],
      totalCount: 0,
      hasNext: false,
    );
  }
}

class MockDirGuestRepository extends Fake implements DirectoryGuestRepository {
  @override
  Future<PaginatedDirectoryGuestsResponse> fetchGuests({
    String? search,
    int? groupId,
    bool? isActive,
    String? ordering,
    int page = 1,
    int pageSize = 50,
  }) async {
    return const PaginatedDirectoryGuestsResponse(
      guests: [],
      totalCount: 0,
      hasNext: false,
    );
  }

  @override
  Future<List<GuestGroupModel>> fetchGroups() async {
    return [];
  }
}

void main() {
  testWidgets('SelectGuestsSheet reads guests from dirProv.allGuests locally', (
    tester,
  ) async {
    final dirRepo = MockDirGuestRepository();
    final dirProv = DirectoryGuestsProvider(dirRepo);
    final evRepo = MockEventsRepository();
    final evProv = EventsProvider(evRepo);

    // Pre-populate provider with mock guests in allGuests
    final g1 = DirectoryGuestModel(
      id: 101,
      name: 'Khaled Omar',
      phone: '+218911112222',
      createdAt: DateTime.now(),
    );
    final g2 = DirectoryGuestModel(
      id: 102,
      name: 'Salim Tariq',
      phone: '+218922223333',
      createdAt: DateTime.now(),
    );

    // Set dirProv internal list
    dirProv.allGuests.addAll([g1, g2]);
    dirProv.guests.addAll([g1, g2]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<DirectoryGuestsProvider>.value(value: dirProv),
          ChangeNotifierProvider<EventsProvider>.value(value: evProv),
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
          home: Scaffold(body: SelectGuestsSheet(eventId: 1)),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify both guests appear immediately
    expect(find.text('Khaled Omar'), findsOneWidget);
    expect(find.text('Salim Tariq'), findsOneWidget);

    // Search for Khaled
    await tester.enterText(find.byType(TextField).first, 'Khaled');
    await tester.pumpAndSettle();

    expect(find.text('Khaled Omar'), findsOneWidget);
    expect(find.text('Salim Tariq'), findsNothing);

    // Provider search query remains empty/unaffected
    expect(dirProv.searchQuery, isEmpty);
  });

  testWidgets(
    'SelectGuestsSheet falls back to AppDatabase when dirProv.allGuests is empty',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      // Insert guests directly into local SQLite database
      await db.applySyncChanges(
        changes: {
          'guests': [
            {
              'id': 201,
              'name': 'Local Guest Ahmed',
              'phone': '+218919998877',
              'is_active': true,
              'default_companions': 1,
              'notes': 'VIP',
            },
          ],
        },
        deleted: const {},
      );

      final dirRepo = MockDirGuestRepository();
      final dirProv = DirectoryGuestsProvider(
        dirRepo,
      ); // allGuests is empty initially
      final evRepo = MockEventsRepository();
      final evProv = EventsProvider(evRepo);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppDatabase>.value(value: db),
            ChangeNotifierProvider<DirectoryGuestsProvider>.value(
              value: dirProv,
            ),
            ChangeNotifierProvider<EventsProvider>.value(value: evProv),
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
            home: Scaffold(body: SelectGuestsSheet(eventId: 1)),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify local SQLite guest appears immediately even when dirProv.allGuests was empty
      expect(find.text('Local Guest Ahmed'), findsOneWidget);
    },
  );
}
