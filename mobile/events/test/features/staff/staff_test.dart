import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/data/repositories/staff_repository.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';

class MockStaffRepository extends Fake implements StaffRepository {
  List<StaffMemberModel> staffToReturn = [];
  String temporaryPasswordToReturn = 'ABC234XYZ9';
  bool deactivateCalled = false;
  bool activateCalled = false;
  bool resetCalled = false;
  bool deleteCalled = false;

  @override
  Future<List<StaffMemberModel>> getStaffList({
    bool? isActive,
    String? status,
    int? assignedEvent,
    String? search,
  }) async {
    return List.from(staffToReturn);
  }

  @override
  Future<CreateStaffResponse> createStaff({
    required String fullName,
    required String phoneNumber,
    String? email,
    List<int>? eventIds,
    String? defaultRole,
  }) async {
    final newStaff = StaffMemberModel(
      id: 99,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email ?? '',
      role: 'staff',
      defaultRole: defaultRole ?? 'gate_scanner',
      isActive: true,
      status: 'invited',
      assignedEventsCount: eventIds?.length ?? 0,
      assignedEvents: (eventIds ?? [])
          .map((id) => StaffAssignedEventModel(id: id, title: 'Event $id', date: DateTime(2026, 11, 10), status: 'upcoming'))
          .toList(),
    );
    staffToReturn.add(newStaff);
    return CreateStaffResponse(
      staff: newStaff,
      temporaryPassword: temporaryPasswordToReturn,
    );
  }

  @override
  Future<StaffMemberModel> updateStaff(int staffId, {String? fullName, String? phoneNumber, String? email, String? defaultRole}) async {
    final idx = staffToReturn.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      final updated = staffToReturn[idx].copyWith(
        fullName: fullName ?? staffToReturn[idx].fullName,
        phoneNumber: phoneNumber ?? staffToReturn[idx].phoneNumber,
        email: email ?? staffToReturn[idx].email,
        defaultRole: defaultRole ?? staffToReturn[idx].defaultRole,
      );
      staffToReturn[idx] = updated;
      return updated;
    }
    throw Exception('Staff not found');
  }

  @override
  Future<StaffMemberModel> deactivateStaff(int staffId) async {
    deactivateCalled = true;
    final idx = staffToReturn.indexWhere((s) => s.id == staffId);
    final updated = staffToReturn[idx].copyWith(isActive: false, status: 'disabled');
    staffToReturn[idx] = updated;
    return updated;
  }

  @override
  Future<StaffMemberModel> activateStaff(int staffId) async {
    activateCalled = true;
    final idx = staffToReturn.indexWhere((s) => s.id == staffId);
    final updated = staffToReturn[idx].copyWith(isActive: true, status: 'active');
    staffToReturn[idx] = updated;
    return updated;
  }

  @override
  Future<String> resetPassword(int staffId) async {
    resetCalled = true;
    return temporaryPasswordToReturn;
  }

  @override
  Future<StaffMemberModel> assignEvents(int staffId, List<int> eventIds) async {
    final idx = staffToReturn.indexWhere((s) => s.id == staffId);
    final events = eventIds
        .map((id) => StaffAssignedEventModel(id: id, title: 'Event $id', date: DateTime(2026, 11, 10), status: 'upcoming'))
        .toList();
    final updated = staffToReturn[idx].copyWith(
      assignedEventsCount: eventIds.length,
      assignedEvents: events,
    );
    staffToReturn[idx] = updated;
    return updated;
  }

  @override
  Future<void> assignStaffToEvent(int eventId, List<int> staffIds) async {
    // updates staff list in mock
  }

  @override
  Future<void> deleteStaff(int staffId) async {
    deleteCalled = true;
    staffToReturn.removeWhere((s) => s.id == staffId);
  }

  @override
  Future<BulkDeleteStaffResult> bulkDeleteStaff(List<int> staffIds) async {
    deleteCalled = true;
    staffToReturn.removeWhere((s) => staffIds.contains(s.id));
    return BulkDeleteStaffResult(
      deletedCount: staffIds.length,
      deletedIds: staffIds,
      failedCount: 0,
      failed: const [],
    );
  }
}

void main() {
  group('StaffMemberModel Serialization & Computed Properties', () {
    test('StaffMemberModel parses JSON correctly', () {
      final json = {
        'id': 10,
        'full_name': 'أحمد المنظم',
        'phone_number': '+966512345678',
        'email': 'ahmad@gateflow.com',
        'role': 'staff',
        'is_active': true,
        'status': 'active',
        'assigned_events_count': 2,
        'assigned_events': [
          {'id': 1, 'title': 'Gala Dinner', 'date': '2026-11-12', 'status': 'upcoming', 'venue_name': 'Grand Hall'},
          {'id': 2, 'title': 'Opening Summit', 'date': '2026-11-15', 'status': 'upcoming'},
        ],
        'last_login': '2026-11-06T10:00:00Z',
        'created_at': '2026-11-01T08:00:00Z',
      };

      final staff = StaffMemberModel.fromJson(json);

      expect(staff.id, equals(10));
      expect(staff.fullName, equals('أحمد المنظم'));
      expect(staff.phoneNumber, equals('+966512345678'));
      expect(staff.email, equals('ahmad@gateflow.com'));
      expect(staff.isCurrentlyActive, isTrue);
      expect(staff.isInvited, isFalse);
      expect(staff.isDisabled, isFalse);
      expect(staff.assignedEvents.length, equals(2));
      expect(staff.assignedEventIds, containsAll([1, 2]));
      expect(staff.initials, equals('أا'));
    });

    test('StaffMemberModel correctly identifies invited vs disabled states', () {
      final invitedStaff = StaffMemberModel(
        id: 1,
        fullName: 'Khalid Gate',
        phoneNumber: '+966500000001',
        status: 'invited',
        isActive: true,
      );
      expect(invitedStaff.isInvited, isTrue);
      expect(invitedStaff.isCurrentlyActive, isFalse);
      expect(invitedStaff.isDisabled, isFalse);
      expect(invitedStaff.initials, equals('KG'));

      final disabledStaff = StaffMemberModel(
        id: 2,
        fullName: 'Sara Operator',
        phoneNumber: '+966500000002',
        status: 'disabled',
        isActive: false,
      );
      expect(disabledStaff.isDisabled, isTrue);
      expect(disabledStaff.isCurrentlyActive, isFalse);
      expect(disabledStaff.isInvited, isFalse);
      expect(disabledStaff.initials, equals('SO'));
    });

    test('CreateStaffResponse parses response with temporary password', () {
      final json = {
        'data': {
          'id': 15,
          'full_name': 'Zaid Staff',
          'phone_number': '+966555555555',
          'role': 'staff',
          'is_active': true,
          'status': 'invited',
          'assigned_events_count': 0,
        },
        'temporary_password': 'SECURE_PWD_99',
      };

      final response = CreateStaffResponse.fromJson(json);
      expect(response.staff.id, equals(15));
      expect(response.staff.fullName, equals('Zaid Staff'));
      expect(response.temporaryPassword, equals('SECURE_PWD_99'));
    });
  });

  group('StaffProvider Filtering & Search Tests', () {
    late MockStaffRepository mockRepo;
    late StaffProvider provider;

    setUp(() {
      mockRepo = MockStaffRepository();
      mockRepo.staffToReturn = [
        StaffMemberModel(
          id: 1,
          fullName: 'أحمد علي',
          phoneNumber: '+966501111111',
          isActive: true,
          status: 'active',
          assignedEvents: [
            StaffAssignedEventModel(id: 101, title: 'Annual Gala', date: DateTime(2026, 11, 10), status: 'upcoming'),
          ],
        ),
        StaffMemberModel(
          id: 2,
          fullName: 'فاطمة محمد',
          phoneNumber: '+966502222222',
          isActive: true,
          status: 'invited',
        ),
        StaffMemberModel(
          id: 3,
          fullName: 'سالم الحربي',
          phoneNumber: '+966503333333',
          isActive: false,
          status: 'disabled',
        ),
        StaffMemberModel(
          id: 4,
          fullName: 'John Doe',
          phoneNumber: '+966504444444',
          isActive: true,
          status: 'active',
        ),
      ];
      provider = StaffProvider(mockRepo);
    });

    test('Filters staff by status accurately', () async {
      await provider.loadStaff();

      expect(provider.totalCount, equals(4));
      expect(provider.activeCount, equals(2));
      expect(provider.invitedCount, equals(1));
      expect(provider.disabledCount, equals(1));

      // Filter: Active
      provider.setFilter(StaffFilter.active);
      expect(provider.filteredStaff.length, equals(2));
      expect(provider.filteredStaff.map((s) => s.id), containsAll([1, 4]));

      // Filter: Invited
      provider.setFilter(StaffFilter.invited);
      expect(provider.filteredStaff.length, equals(1));
      expect(provider.filteredStaff.first.id, equals(2));

      // Filter: Disabled
      provider.setFilter(StaffFilter.disabled);
      expect(provider.filteredStaff.length, equals(1));
      expect(provider.filteredStaff.first.id, equals(3));

      // Filter: All
      provider.setFilter(StaffFilter.all);
      expect(provider.filteredStaff.length, equals(4));
    });

    test('Arabic-aware search query filters correctly', () async {
      await provider.loadStaff();

      // Search with normalized alef: 'احمد' matches 'أحمد علي'
      provider.setSearchQuery('احمد');
      expect(provider.filteredStaff.length, equals(1));
      expect(provider.filteredStaff.first.fullName, equals('أحمد علي'));

      // Search by phone digits
      provider.setSearchQuery('222222');
      expect(provider.filteredStaff.length, equals(1));
      expect(provider.filteredStaff.first.fullName, equals('فاطمة محمد'));

      // Empty query restores list
      provider.setSearchQuery('');
      expect(provider.filteredStaff.length, equals(4));
    });

    test('StaffProvider CRUD operations update internal state', () async {
      await provider.loadStaff();

      // Create
      final createResp = await provider.createStaff(
        fullName: 'جديد الحساب',
        phoneNumber: '+966509999999',
      );
      expect(createResp.temporaryPassword, equals('ABC234XYZ9'));
      expect(provider.totalCount, equals(5));

      // Deactivate
      final deactivated = await provider.deactivateStaff(1);
      expect(deactivated.isDisabled, isTrue);
      expect(mockRepo.deactivateCalled, isTrue);

      // Activate
      final activated = await provider.activateStaff(1);
      expect(activated.isCurrentlyActive, isTrue);
      expect(mockRepo.activateCalled, isTrue);

      // Reset Password
      final tempPwd = await provider.resetPassword(1);
      expect(tempPwd, equals('ABC234XYZ9'));
      expect(mockRepo.resetCalled, isTrue);

      // Assign Events
      final assigned = await provider.assignEvents(1, [101, 102]);
      expect(assigned.assignedEventsCount, equals(2));

      // Delete
      await provider.deleteStaff(4);
      expect(provider.totalCount, equals(4));
      expect(mockRepo.deleteCalled, isTrue);
    });

    test('StaffProvider supports multi-select and deleteSelected', () async {
      mockRepo.staffToReturn = [
        StaffMemberModel(
          id: 1,
          fullName: 'Staff Alpha',
          phoneNumber: '+218911111111',
          role: 'staff',
          isActive: true,
          status: 'active',
          assignedEventsCount: 0,
        ),
        StaffMemberModel(
          id: 2,
          fullName: 'Staff Beta',
          phoneNumber: '+218922222222',
          role: 'staff',
          isActive: true,
          status: 'invited',
          assignedEventsCount: 0,
        ),
        StaffMemberModel(
          id: 3,
          fullName: 'Staff Gamma',
          phoneNumber: '+218933333333',
          role: 'staff',
          isActive: false,
          status: 'disabled',
          assignedEventsCount: 0,
        ),
      ];
      final provider = StaffProvider(mockRepo);
      await provider.loadStaff();

      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);

      provider.startSelection(1);
      expect(provider.isMultiSelectMode, isTrue);
      expect(provider.isStaffSelected(1), isTrue);

      provider.toggleSelection(2);
      expect(provider.selectedCount, 2);

      provider.selectAll();
      expect(provider.selectedCount, 3);

      provider.clearSelection();
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);

      provider.toggleSelection(1);
      provider.toggleSelection(3);
      expect(provider.selectedCount, 2);

      final success = await provider.deleteSelected();
      expect(success, isTrue);
      expect(provider.isMultiSelectMode, isFalse);
      expect(provider.selectedCount, 0);
      expect(provider.allStaff.length, 1);
      expect(provider.allStaff.first.id, 2);
    });

    test('StaffMemberModel assignedEventIds and picker active staff qualification', () {
      final invitedStaff = StaffMemberModel(
        id: 1,
        fullName: 'New Invited Staff',
        phoneNumber: '0910000001',
        isActive: true,
        status: 'invited',
        assignedEvents: [
          StaffAssignedEventModel(id: 10, title: 'Wedding'),
          StaffAssignedEventModel(id: 20, title: 'Conference'),
        ],
      );

      final activeStaff = StaffMemberModel(
        id: 2,
        fullName: 'Active Staff',
        phoneNumber: '0910000002',
        isActive: true,
        status: 'active',
      );

      final disabledStaff = StaffMemberModel(
        id: 3,
        fullName: 'Disabled Staff',
        phoneNumber: '0910000003',
        isActive: false,
        status: 'disabled',
      );

      expect(invitedStaff.assignedEventIds, {10, 20});
      expect(invitedStaff.isActive && !invitedStaff.isDisabled, isTrue);
      expect(activeStaff.isActive && !activeStaff.isDisabled, isTrue);
      expect(disabledStaff.isActive && !disabledStaff.isDisabled, isFalse);
    });
  });
}
