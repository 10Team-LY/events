import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/connectivity/connectivity_state.dart';
import 'package:events/src/features/guests/data/models/directory_guest_model.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:events/src/features/events/presentation/widgets/select_guests_sheet.dart';
import 'package:events/src/features/events/presentation/providers/events_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/core/widgets/app_empty_state.dart';

class MockConnectivityMonitor extends ChangeNotifier
    with WidgetsBindingObserver
    implements ConnectivityMonitor {
  final ConnectivityState _state;

  MockConnectivityMonitor([ConnectivityState? state])
    : _state = state ?? ConnectivityState.online();

  @override
  ConnectivityState get state => _state;

  @override
  bool get isOnline => _state.isOnline;

  @override
  bool get isOffline => _state.isOffline;

  @override
  bool get isReconnecting => _state.isReconnecting;

  @override
  bool get isChecking => _state.isChecking;

  @override
  NetworkType get connectionType => _state.networkType;

  @override
  bool get isValidated => _state.isValidated;

  @override
  DateTime? get lastOnlineAt => _state.lastOnlineAt;

  @override
  DateTime? get lastChangedAt => _state.lastChangedAt;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

class MockGuestRepository extends Fake implements GuestRepository {
  List<int>? lastAddedGuestIds;
  int? lastEventId;

  @override
  Future<Map<String, dynamic>> addGuestsToEvent({
    required int eventId,
    List<int>? guestIds,
    List<int>? groupIds,
    int? sourceEventId,
    bool onlyConfirmedFromSource = false,
    int? defaultAllowedCompanions,
  }) async {
    lastEventId = eventId;
    lastAddedGuestIds = guestIds;
    return {'added_count': guestIds?.length ?? 0, 'already_in_event_count': 0};
  }
}

void main() {
  testWidgets(
    'SelectGuestsSheet displays AppEmptyState when directory has 0 contacts',
    (tester) async {
      final dirRepo = MockDirGuestRepository();
      final dirProv = DirectoryGuestsProvider(dirRepo);
      final evRepo = MockEventsRepository();
      final evProv = EventsProvider(evRepo);
      final guestRepo = MockGuestRepository();
      final monitor = MockConnectivityMonitor();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<DirectoryGuestsProvider>.value(
              value: dirProv,
            ),
            ChangeNotifierProvider<EventsProvider>.value(value: evProv),
            Provider<GuestRepository>.value(value: guestRepo),
            ChangeNotifierProvider<ConnectivityMonitor>.value(value: monitor),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ar'),
            home: Scaffold(body: SelectGuestsSheet(eventId: 10)),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify AppEmptyState is shown with "+ إضافة أو استيراد جهات اتصال"
      expect(find.byType(AppEmptyState), findsOneWidget);
      expect(find.text('+ إضافة أو استيراد جهات اتصال'), findsOneWidget);
    },
  );

  testWidgets(
    'SelectGuestsSheet selects only 3 contacts out of 5 and submits only those 3',
    (tester) async {
      final dirRepo = MockDirGuestRepository();
      final dirProv = DirectoryGuestsProvider(dirRepo);
      final evRepo = MockEventsRepository();
      final evProv = EventsProvider(evRepo);
      final guestRepo = MockGuestRepository();
      final monitor = MockConnectivityMonitor();

      // 5 contacts in directory
      final contacts = List.generate(
        5,
        (i) => DirectoryGuestModel(
          id: i + 1,
          name: 'Contact ${i + 1}',
          phone: '+21891000000$i',
          createdAt: DateTime.now(),
        ),
      );

      dirProv.allGuests.addAll(contacts);
      dirProv.guests.addAll(contacts);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<DirectoryGuestsProvider>.value(
              value: dirProv,
            ),
            ChangeNotifierProvider<EventsProvider>.value(value: evProv),
            Provider<GuestRepository>.value(value: guestRepo),
            ChangeNotifierProvider<ConnectivityMonitor>.value(value: monitor),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ar'),
            home: Scaffold(body: SelectGuestsSheet(eventId: 42)),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap only first 3 contacts
      await tester.tap(find.text('Contact 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contact 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contact 3'));
      await tester.pumpAndSettle();

      expect(find.text('المحدد: 3 ضيف'), findsOneWidget);

      // Tap submit button: "إضافة للفعالية"
      await tester.tap(find.text('إضافة للفعالية'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      // Verify that only the 3 selected contact IDs were submitted
      expect(guestRepo.lastEventId, 42);
      expect(guestRepo.lastAddedGuestIds, isNotNull);
      expect(guestRepo.lastAddedGuestIds!.length, 3);
      expect(guestRepo.lastAddedGuestIds, containsAll([1, 2, 3]));
      expect(guestRepo.lastAddedGuestIds, isNot(contains(4)));
      expect(guestRepo.lastAddedGuestIds, isNot(contains(5)));
    },
  );
}
