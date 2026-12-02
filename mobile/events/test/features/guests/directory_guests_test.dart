import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/widgets/always_right_fab_location.dart';
import 'package:events/src/core/widgets/app_empty_state.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/presentation/widgets/custom_bottom_nav_bar.dart';
import 'package:events/src/features/home/presentation/views/guests_view.dart';
import 'package:events/src/features/guests/data/models/directory_guest_model.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';
import 'package:events/src/features/guests/presentation/providers/directory_guests_provider.dart';
import 'package:events/src/features/guests/presentation/widgets/group_members_selector_sheet.dart';

class FakeDirectoryGuestRepository implements DirectoryGuestRepository {
  List<GuestGroupModel> groupsToReturn = [];
  List<DirectoryGuestModel> guestsToReturn = [];
  int totalCountToReturn = 0;
  bool hasNextToReturn = false;

  String? lastSearchPassed;
  int? lastGroupIdPassed;

  @override
  Future<PaginatedDirectoryGuestsResponse> fetchGuests({
    String? search,
    int? groupId,
    bool? isActive,
    String? ordering,
    int page = 1,
    int pageSize = 50,
  }) async {
    lastSearchPassed = search;
    lastGroupIdPassed = groupId;

    var filtered = guestsToReturn;
    if (groupId != null) {
      filtered = filtered.where((g) => g.hasGroup(groupId)).toList();
    }
    if (search != null && search.isNotEmpty) {
      filtered = filtered
          .where((g) => g.name.toLowerCase().contains(search.toLowerCase()))
          .toList();
    }

    return PaginatedDirectoryGuestsResponse(
      guests: filtered,
      totalCount: totalCountToReturn > 0 ? totalCountToReturn : filtered.length,
      hasNext: hasNextToReturn,
    );
  }

  @override
  Future<List<GuestGroupModel>> fetchGroups() async {
    return groupsToReturn;
  }

  @override
  Future<DirectoryGuestModel> createGuest({
    required String name,
    required String phone,
    int defaultCompanions = 0,
    String notes = '',
    List<int>? groupIds,
  }) async {
    final guest = DirectoryGuestModel(
      id: 999,
      name: name,
      phone: phone,
      defaultCompanions: defaultCompanions,
      notes: notes,
      isActive: true,
      createdAt: DateTime.now(),
      groups: [],
    );
    guestsToReturn.add(guest);
    return guest;
  }

  @override
  Future<DirectoryGuestModel> updateGuest(
    int id, {
    String? name,
    String? phone,
    int? defaultCompanions,
    String? notes,
    bool? doNotMessage,
    bool? isActive,
    List<int>? groupIds,
  }) async {
    final index = guestsToReturn.indexWhere((g) => g.id == id);
    if (index != -1) {
      final existing = guestsToReturn[index];
      final updated = existing.copyWith(
        name: name,
        phone: phone,
        defaultCompanions: defaultCompanions,
        notes: notes,
        doNotMessage: doNotMessage,
        isActive: isActive,
      );
      guestsToReturn[index] = updated;
      return updated;
    }
    throw Exception('Guest not found');
  }

  @override
  Future<void> deleteGuest(int id) async {
    guestsToReturn.removeWhere((g) => g.id == id);
  }

  int bulkDeleteCallCount = 0;

  @override
  Future<void> bulkDeleteGuests(List<int> ids) async {
    bulkDeleteCallCount++;
    guestsToReturn.removeWhere((g) => ids.contains(g.id));
  }

  @override
  Future<void> bulkDeleteGroups(List<int> ids) async {
    groupsToReturn.removeWhere((g) => ids.contains(g.id));
  }

  @override
  Future<GuestGroupModel> createGroup(
    String name,
    String color, [
    String? description,
  ]) async {
    final grp = GuestGroupModel(
      id: 888,
      name: name,
      color: color,
      description: description ?? '',
      memberCount: 0,
      createdAt: DateTime.now(),
    );
    groupsToReturn.add(grp);
    return grp;
  }

  @override
  Future<GuestGroupModel> updateGroup(
    int id,
    String name,
    String color, [
    String? description,
  ]) async {
    final index = groupsToReturn.indexWhere((g) => g.id == id);
    if (index != -1) {
      final existing = groupsToReturn[index];
      final updated = existing.copyWith(
        name: name,
        color: color,
        description: description,
      );
      groupsToReturn[index] = updated;
      return updated;
    }
    throw Exception('Group not found');
  }

  @override
  Future<void> deleteGroup(int id) async {
    groupsToReturn.removeWhere((g) => g.id == id);
  }

  @override
  Future<void> addMembersToGroup(int groupId, List<int> guestIds) async {}

  @override
  Future<void> removeMembersFromGroup(int groupId, List<int> guestIds) async {}

  @override
  Future<void> setGroupMembers(int groupId, List<int> guestIds) async {}

  @override
  Future<Map<String, dynamic>> bulkCreate({
    required List<Map<String, dynamic>> guests,
    int? eventId,
    List<int>? groupIds,
    String onDuplicate = 'skip',
  }) async {
    return {'created_count': guests.length, 'duplicate_count': 0};
  }

  @override
  Future<String> exportCsv({String? search, int? groupId}) async {
    return 'id,name,phone\n';
  }
}

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  bool _isStaff = false;

  @override
  bool get isStaff => _isStaff;

  set isStaff(bool value) {
    _isStaff = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('DirectoryGuestModel Tests', () {
    test('Initials extraction across Latin, Arabic and single names', () {
      final g1 = DirectoryGuestModel(
        id: 1,
        name: 'John Doe',
        phone: '+966512345678',
        defaultCompanions: 0,
        createdAt: DateTime.now(),
      );
      expect(g1.initials, 'JD');

      final g2 = g1.copyWith(name: 'Madonna');
      expect(g2.initials, 'M');

      final g3 = g1.copyWith(name: 'سالم خالد');
      expect(g3.initials, 'سخ');

      final gEmpty = g1.copyWith(name: '');
      expect(gEmpty.initials, '?');
    });

    test('Total party size incorporates default companions', () {
      final g1 = DirectoryGuestModel(
        id: 1,
        name: 'Test',
        phone: '+966512345678',
        defaultCompanions: 0,
        createdAt: DateTime.now(),
      );
      expect(g1.totalPartySize, 1);

      final g2 = g1.copyWith(defaultCompanions: 4);
      expect(g2.totalPartySize, 5);
    });

    test('hasGroup accurately checks membership', () {
      final group1 = GuestGroupModel(
        id: 10,
        name: 'VIP',
        color: 'amber',
        memberCount: 1,
        createdAt: DateTime.now(),
      );
      final guest = DirectoryGuestModel(
        id: 1,
        name: 'VIP Guest',
        phone: '+966512345678',
        groups: [group1],
        createdAt: DateTime.now(),
      );

      expect(guest.hasGroup(10), isTrue);
      expect(guest.hasGroup(99), isFalse);
    });

    test('Json serialization and deserialization roundtrip', () {
      final json = {
        'id': 42,
        'name': 'Hamza Ali',
        'phone': '+966555123456',
        'default_companions': 2,
        'notes': 'Allergic to peanuts',
        'is_active': true,
        'created_at': '2026-11-06T10:00:00Z',
        'groups': [
          {
            'id': 5,
            'name': 'Family',
            'color': 'emerald',
            'description': 'Immediate family',
            'member_count': 12,
            'created_at': '2026-11-01T00:00:00Z',
          },
        ],
      };

      final model = DirectoryGuestModel.fromJson(json);
      expect(model.id, 42);
      expect(model.name, 'Hamza Ali');
      expect(model.phone, '+966555123456');
      expect(model.defaultCompanions, 2);
      expect(model.totalPartySize, 3);
      expect(model.notes, 'Allergic to peanuts');
      expect(model.isActive, isTrue);
      expect(model.groups.length, 1);
      expect(model.groups.first.id, 5);
      expect(model.groups.first.name, 'Family');

      final serialized = model.toJson();
      expect(serialized['name'], 'Hamza Ali');
      expect(serialized['phone'], '+966555123456');
      expect(serialized['default_companions'], 2);
      expect(serialized['notes'], 'Allergic to peanuts');
    });
  });

  group('GuestGroupModel Tests', () {
    test('Color palette resolution supports named tokens', () {
      final g1 = GuestGroupModel(
        id: 1,
        name: 'Emerald',
        color: 'emerald',
        memberCount: 0,
        createdAt: DateTime.now(),
      );
      expect(g1.displayColor, const Color(0xFF059669));

      final g2 = g1.copyWith(color: 'purple');
      expect(g2.displayColor, const Color(0xFF7C3AED));

      final gDefault = g1.copyWith(color: 'unknown');
      expect(gDefault.displayColor, const Color(0xFFD97706));
    });
  });

  group('DirectoryGuestsProvider Tests', () {
    late FakeDirectoryGuestRepository fakeRepo;
    late DirectoryGuestsProvider provider;

    setUp(() {
      fakeRepo = FakeDirectoryGuestRepository();
      fakeRepo.groupsToReturn = [
        GuestGroupModel(
          id: 1,
          name: 'Family',
          color: 'emerald',
          memberCount: 2,
          createdAt: DateTime.now(),
        ),
        GuestGroupModel(
          id: 2,
          name: 'Friends',
          color: 'blue',
          memberCount: 1,
          createdAt: DateTime.now(),
        ),
      ];
      fakeRepo.guestsToReturn = [
        DirectoryGuestModel(
          id: 101,
          name: 'Ahmad Family',
          phone: '+966501111111',
          groups: [fakeRepo.groupsToReturn[0]],
          createdAt: DateTime.now(),
        ),
        DirectoryGuestModel(
          id: 102,
          name: 'Bilal Friend',
          phone: '+966502222222',
          groups: [fakeRepo.groupsToReturn[1]],
          createdAt: DateTime.now(),
        ),
      ];

      provider = DirectoryGuestsProvider(fakeRepo);
    });

    test('Initial loading loads both groups and guests', () async {
      expect(provider.isLoading, isFalse);
      expect(provider.guests, isEmpty);

      final future = provider.loadInitialData();
      expect(provider.isLoading, isTrue);

      await future;
      expect(provider.isLoading, isFalse);
      expect(provider.groups.length, 2);
      expect(provider.guests.length, 2);
      expect(provider.errorMessage, isNull);
    });

    test('Group filtering updates query and filters results', () async {
      await provider.loadInitialData();

      await provider.filterByGroup(1);
      expect(provider.selectedGroupId, 1);
      expect(provider.guests.length, 1);
      expect(provider.guests.first.id, 101);

      await provider.filterByGroup(null);
      expect(provider.selectedGroupId, isNull);
      expect(provider.guests.length, 2);
    });

    test('Selection state management: select, select all, clear', () async {
      await provider.loadInitialData();

      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);

      provider.toggleSelection(101);
      expect(provider.isMultiSelectMode, isTrue);
      expect(provider.selectedCount, 1);
      expect(provider.isGuestSelected(101), isTrue);
      expect(provider.isGuestSelected(102), isFalse);

      provider.selectAll();
      expect(provider.selectedCount, 2);
      expect(provider.isGuestSelected(102), isTrue);

      provider.clearSelection();
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);
    });

    test('setGroupMembers updates group members via repository', () async {
      await provider.loadInitialData();
      final success = await provider.setGroupMembers(1, [101, 102]);
      expect(success, isTrue);
    });
  });

  group('CustomBottomNavBar Role Gating Tests', () {
    testWidgets('Guests tab is completely hidden for staff users', (
      tester,
    ) async {
      final mockAuth = MockAuthProvider()..isStaff = true;
      final navProvider = NavigationProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: mockAuth),
            ChangeNotifierProvider<NavigationProvider>.value(
              value: navProvider,
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const Scaffold(bottomNavigationBar: CustomBottomNavBar()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // For staff, "Guests" label must NOT exist in the bottom navigation bar
      expect(find.text('Guests'), findsNothing);
      expect(find.byIcon(Icons.people_outline_rounded), findsNothing);

      // Other tabs must be present: Home, Events, Tasks, More
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);
    });

    testWidgets('Guests tab is visible for organizer/admin users', (
      tester,
    ) async {
      final mockAuth = MockAuthProvider()..isStaff = false;
      final navProvider = NavigationProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: mockAuth),
            ChangeNotifierProvider<NavigationProvider>.value(
              value: navProvider,
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const Scaffold(bottomNavigationBar: CustomBottomNavBar()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // For organizer, "Guests" label and icon MUST be visible
      expect(find.text('Guests'), findsOneWidget);
      expect(find.byIcon(Icons.people_outline_rounded), findsOneWidget);
    });
  });

  group('GuestsView FAB Tests', () {
    testWidgets('Empty State displays AppEmptyState and hides FAB', (
      tester,
    ) async {
      final fakeRepo = FakeDirectoryGuestRepository();
      fakeRepo.guestsToReturn = [];
      final dirProv = DirectoryGuestsProvider(fakeRepo);
      final mockAuth = MockAuthProvider()..isStaff = false;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: mockAuth),
            ChangeNotifierProvider<DirectoryGuestsProvider>.value(
              value: dirProv,
            ),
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
            home: Scaffold(body: GuestsView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(AppEmptyState), findsOneWidget);
      expect(find.text('No guests yet'), findsOneWidget);
    });

    testWidgets(
      'Populated State renders FAB with AlwaysRightFloatFabLocation above navigation bar',
      (tester) async {
        final fakeRepo = FakeDirectoryGuestRepository();
        fakeRepo.guestsToReturn = [
          DirectoryGuestModel(
            id: 1,
            name: 'Tariq Al-Mansoor',
            phone: '+966512345678',
            createdAt: DateTime.now(),
          ),
        ];
        final dirProv = DirectoryGuestsProvider(fakeRepo);
        final mockAuth = MockAuthProvider()..isStaff = false;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: mockAuth),
              ChangeNotifierProvider<DirectoryGuestsProvider>.value(
                value: dirProv,
              ),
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
              home: Scaffold(body: GuestsView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FloatingActionButton), findsOneWidget);
        final scaffold = tester.widget<Scaffold>(
          find.descendant(
            of: find.byType(GuestsView),
            matching: find.byType(Scaffold),
          ),
        );
        expect(
          scaffold.floatingActionButtonLocation,
          isA<AlwaysRightFloatFabLocation>(),
        );
        final fabLocation =
            scaffold.floatingActionButtonLocation
                as AlwaysRightFloatFabLocation;
        expect(fabLocation.offsetY, 0.0);
        expect(fabLocation.respectBottomNav, isTrue);
      },
    );
  });

  group('GroupMembersSelectorSheet Tests', () {
    testWidgets(
      'Renders all guests, pre-selects current members, and supports selection',
      (tester) async {
        final fakeRepo = FakeDirectoryGuestRepository();
        final group = GuestGroupModel(
          id: 1,
          name: 'VIP Group',
          color: 'emerald',
          memberCount: 1,
          createdAt: DateTime.now(),
        );
        fakeRepo.groupsToReturn = [group];
        fakeRepo.guestsToReturn = [
          DirectoryGuestModel(
            id: 101,
            name: 'Alice In Group',
            phone: '+966501111111',
            groups: [group],
            createdAt: DateTime.now(),
          ),
          DirectoryGuestModel(
            id: 102,
            name: 'Bob Not In Group',
            phone: '+966502222222',
            groups: [],
            createdAt: DateTime.now(),
          ),
        ];
        final dirProv = DirectoryGuestsProvider(fakeRepo);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<DirectoryGuestRepository>.value(value: fakeRepo),
              ChangeNotifierProvider<DirectoryGuestsProvider>.value(
                value: dirProv,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: Scaffold(body: GroupMembersSelectorSheet(group: group)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alice In Group'), findsOneWidget);
        expect(find.text('Bob Not In Group'), findsOneWidget);
        expect(find.text('Manage Group Guests'), findsOneWidget);
        expect(find.text('Save (1)'), findsOneWidget);

        // Tap Bob to add him
        await tester.tap(find.text('Bob Not In Group'));
        await tester.pumpAndSettle();

        expect(find.text('Save (2)'), findsOneWidget);
      },
    );

    test(
      'DirectoryGuestsProvider supports multi-select and deleteSelected',
      () async {
        final fakeRepo = FakeDirectoryGuestRepository();
        fakeRepo.guestsToReturn = [
          DirectoryGuestModel(
            id: 1,
            name: 'Guest One',
            phone: '+218911111111',
            createdAt: DateTime.now(),
          ),
          DirectoryGuestModel(
            id: 2,
            name: 'Guest Two',
            phone: '+218922222222',
            createdAt: DateTime.now(),
          ),
          DirectoryGuestModel(
            id: 3,
            name: 'Guest Three',
            phone: '+218933333333',
            createdAt: DateTime.now(),
          ),
        ];
        final provider = DirectoryGuestsProvider(fakeRepo);
        await provider.loadInitialData();

        expect(provider.isMultiSelectMode, isFalse);
        expect(provider.selectedCount, 0);

        provider.toggleSelection(1);
        provider.toggleSelection(2);
        expect(provider.isMultiSelectMode, isTrue);
        expect(provider.selectedCount, 2);
        expect(provider.isGuestSelected(1), isTrue);
        expect(provider.isGuestSelected(2), isTrue);
        expect(provider.isGuestSelected(3), isFalse);

        final success = await provider.deleteSelected();
        expect(success, isTrue);
        expect(provider.isMultiSelectMode, isFalse);
        expect(provider.selectedCount, 0);
        expect(provider.guests.length, 1);
        expect(provider.guests.first.id, 3);
      },
    );

    test(
      'DirectoryGuestsProvider allGuests exposes unfiltered list when search is active',
      () async {
        final fakeRepo = FakeDirectoryGuestRepository();
        fakeRepo.guestsToReturn = [
          DirectoryGuestModel(
            id: 1,
            name: 'Ahmed Ali',
            phone: '+218911111111',
            createdAt: DateTime.now(),
          ),
          DirectoryGuestModel(
            id: 2,
            name: 'Mahmoud Omar',
            phone: '+218922222222',
            createdAt: DateTime.now(),
          ),
        ];
        final provider = DirectoryGuestsProvider(fakeRepo);
        await provider.loadInitialData();

        expect(provider.allGuests.length, 2);
        expect(provider.guests.length, 2);

        provider.setSearchQuery('Ahmed');
        // Simulated filter
        expect(
          provider.allGuests.length,
          2,
        ); // Unfiltered for SelectGuestsSheet!

        provider.clear();
        expect(provider.allGuests, isEmpty);
        expect(provider.guests, isEmpty);
      },
    );
  });
}
