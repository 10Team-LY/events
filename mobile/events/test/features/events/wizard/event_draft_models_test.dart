import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';

void main() {
  group('EventDraft Models & Serialization', () {
    test('DraftStaffAssignment toJson and fromJson round-trip', () {
      final staff = DraftStaffAssignment(
        staffId: 10,
        staffName: 'Ahmed Staff',
        staffPhone: '+970599000000',
        role: 'gate_scanner',
        gateName: 'Gate 1',
        capabilities: const ['scan_tickets'],
        instructions: 'Check VIP badges',
        included: true,
      );

      final json = staff.toJson();
      final restored = DraftStaffAssignment.fromJson(json);

      expect(restored.staffId, 10);
      expect(restored.staffName, 'Ahmed Staff');
      expect(restored.staffPhone, '+970599000000');
      expect(restored.role, 'gate_scanner');
      expect(restored.gateName, 'Gate 1');
      expect(restored.capabilities, const ['scan_tickets']);
      expect(restored.instructions, 'Check VIP badges');
      expect(restored.included, true);
    });

    test('DraftGuest toJson and fromJson round-trip', () {
      final guest = DraftGuest(
        guestId: 101,
        snapshotName: 'Guest Person',
        snapshotPhone: '+970599000001',
        groupName: 'VIP Group',
        groupId: 5,
        allowedCompanions: 2,
        confirmedCompanions: 1,
        rsvpStatus: 'confirmed',
        tableNumber: '1',
        seatLocked: true,
      );

      final json = guest.toJson();
      final restored = DraftGuest.fromJson(json);

      expect(restored.guestId, 101);
      expect(restored.snapshotName, 'Guest Person');
      expect(restored.snapshotPhone, '+970599000001');
      expect(restored.groupName, 'VIP Group');
      expect(restored.groupId, 5);
      expect(restored.allowedCompanions, 2);
      expect(restored.confirmedCompanions, 1);
      expect(restored.rsvpStatus, 'confirmed');
      expect(restored.tableNumber, '1');
      expect(restored.seatLocked, true);
    });

    test('DraftTable toJson and fromJson round-trip', () {
      final table = DraftTable(
        tableNumber: '1',
        name: 'VIP Table A',
        capacity: 10,
        shape: 'round',
        zone: 'VIP',
      );

      final json = table.toJson();
      final restored = DraftTable.fromJson(json);

      expect(restored.tableNumber, '1');
      expect(restored.name, 'VIP Table A');
      expect(restored.capacity, 10);
      expect(restored.shape, 'round');
      expect(restored.zone, 'VIP');
    });

    test('EventDraftPayload toRequestPayload produces atomic schema', () {
      final now = DateTime.utc(2026, 12, 1, 18, 0);
      final ends = DateTime.utc(2026, 12, 1, 22, 0);

      final payload = EventDraftPayload(
        accessMode: 'personal_invites',
        title: 'Gala Night',
        date: now,
        endsAt: ends,
        venueId: 42,
        expectedGuests: 100,
        description: 'Annual corporate celebration',
        staff: const [
          DraftStaffAssignment(
            staffId: 5,
            staffName: 'Ali Scanner',
            role: 'gate_scanner',
            gateName: 'Main Gate',
          ),
        ],
        guests: const [
          DraftGuest(
            guestId: 1,
            snapshotName: 'First Guest',
            snapshotPhone: '+970599111222',
            allowedCompanions: 1,
            tableNumber: '1',
          ),
        ],
        tables: const [
          DraftTable(
            tableNumber: '1',
            name: 'Table 1',
            capacity: 8,
          ),
        ],
      );

      final req = payload.toRequestPayload(draftId: 'test-draft-uuid');

      expect(req['draft_id'], 'test-draft-uuid');
      final eventDict = req['event'] as Map<String, dynamic>;
      expect(eventDict['title'], 'Gala Night');
      expect(eventDict['date'], now.toIso8601String());
      expect(eventDict['ends_at'], ends.toIso8601String());
      expect(eventDict['venue_id'], 42);
      expect(eventDict['expected_guests'], 100);

      final staffList = req['staff'] as List;
      expect(staffList.length, 1);
      expect(staffList.first['staff_id'], 5);
      expect(staffList.first['role'], 'gate_scanner');
      expect(staffList.first['gate_name'], 'Main Gate');

      final tablesList = req['tables'] as List;
      expect(tablesList.length, 1);
      expect(tablesList.first['table_number'], '1');
      expect(tablesList.first['name'], 'Table 1');
      expect(tablesList.first['capacity'], 8);

      final guestsList = req['guests'] as List;
      expect(guestsList.length, 1);
      expect(guestsList.first['guest_id'], 1);
      expect(guestsList.first['snapshot_name'], 'First Guest');
      expect(guestsList.first['snapshot_phone'], '+970599111222');
      expect(guestsList.first['allowed_companions'], 1);
      expect(guestsList.first['table_number'], '1');
    });

    test('EventDraft serialization preserves all nested fields and state', () {
      final now = DateTime.now();
      final draft = EventDraft(
        draftId: 'local-uuid-1234',
        currentStep: 3,
        createdAt: now,
        updatedAt: now,
        tenantSlug: 'acme-corp',
        payload: const EventDraftPayload(
          title: 'Draft Title',
          expectedGuests: 50,
          guests: [
            DraftGuest(
              snapshotName: 'Draft Guest',
              snapshotPhone: '+970599999999',
            ),
          ],
        ),
      );

      final json = draft.toJson();
      final restored = EventDraft.fromJson(json);

      expect(restored.draftId, 'local-uuid-1234');
      expect(restored.currentStep, 3);
      expect(restored.tenantSlug, 'acme-corp');
      expect(restored.payload.title, 'Draft Title');
      expect(restored.payload.expectedGuests, 50);
      expect(restored.payload.guests.length, 1);
      expect(restored.payload.guests.first.snapshotName, 'Draft Guest');
    });
  });
}
