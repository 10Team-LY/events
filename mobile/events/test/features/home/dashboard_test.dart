import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/task_model.dart';
import 'package:events/src/features/home/data/models/dashboard_model.dart';
import 'package:events/src/features/home/data/models/sync_models.dart';
import 'package:events/src/features/home/data/services/check_in_sync_service.dart';

void main() {
  group('Home Dashboard Models Tests', () {
    test('VenueModel parses json correctly with coordinates and gates', () {
      final json = {
        'id': 1,
        'name': 'Grand Palace',
        'address': '123 Royal Ave',
        'city': 'Riyadh',
        'latitude': 24.7136,
        'longitude': 46.6753,
        'maps_url': 'https://maps.google.com/?q=24.7136,46.6753',
        'capacity': 500,
        'contact_phone': '+966512345678',
        'gates': ['Gate 1 - VIP', 'Gate 2 - Main'],
      };

      final venue = VenueModel.fromJson(json);
      expect(venue.id, 1);
      expect(venue.name, 'Grand Palace');
      expect(venue.latitude, 24.7136);
      expect(venue.gates.length, 2);
      expect(venue.gates.first, 'Gate 1 - VIP');
    });

    test('EventSummaryModel computes status and parses nested venue', () {
      final json = {
        'id': 10,
        'title': 'Tech Summit 2026',
        'date': '2026-10-30T18:00:00Z',
        'status': 'live',
        'venue_name': 'Grand Palace',
        'venue_address': '123 Royal Ave',
        'venue': {
          'id': 1,
          'name': 'Grand Palace',
          'address': '123 Royal Ave',
          'city': 'Riyadh',
        },
        'guest_count': 150,
        'confirmed_count': 120,
        'checked_in_count': 45,
      };

      final event = EventSummaryModel.fromJson(json);
      expect(event.id, 10);
      expect(event.isLive, isTrue);
      expect(event.isUpcoming, isFalse);
      expect(event.venue, isNotNull);
      expect(event.venue!.name, 'Grand Palace');
      expect(event.checkedInCount, 45);
    });

    test('TaskModel toggles and determines priority/overdue status', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 2));
      final task = TaskModel(
        id: 5,
        title: 'Check gate badges',
        priority: 'high',
        isCompleted: false,
        dueDate: pastDate,
      );

      expect(task.isHighPriority, isTrue);
      expect(task.isOverdue, isTrue);

      final completedTask = task.copyWith(isCompleted: true);
      expect(completedTask.isCompleted, isTrue);
      expect(completedTask.isOverdue, isFalse);
    });

    test('DashboardModel parses counts, percentages, and attention items', () {
      final json = {
        'counts': {
          'total_invited': 200,
          'confirmed': 160,
          'awaiting': 30,
          'declined': 10,
          'checked_in': 80,
        },
        'percentages': {
          'confirmed_pct': 80.0,
          'checked_in_pct': 40.0,
        },
        'needs_attention': [
          {
            'type': 'failed_whatsapp',
            'count': 3,
            'description': '3 WhatsApp invitations failed delivery',
          },
        ],
        'quick_actions': ['scan_qr', 'manual_lookup', 'add_task'],
      };

      final dashboard = DashboardModel.fromJson(json);
      expect(dashboard.counts.totalInvited, 200);
      expect(dashboard.percentages.confirmedPct, 80.0);
      expect(dashboard.needsAttention.length, 1);
      expect(dashboard.needsAttention.first.type, 'failed_whatsapp');
      expect(dashboard.quickActions, contains('scan_qr'));
    });

    test('SyncItemPayload serializes properly for backend batch sync', () {
      final payload = SyncItemPayload(
        qrToken: 'test-token-uuid',
        companionsCount: 2,
        scannedAt: DateTime(2026, 10, 25, 12, 0),
        idempotencyKey: 'idemp-1234',
        deviceInfo: 'Gate Scanner #1',
      );

      final json = payload.toJson();
      expect(json['qr_token'], 'test-token-uuid');
      expect(json['companions_count'], 2);
      expect(json['idempotency_key'], 'idemp-1234');
      expect(json['device_info'], 'Gate Scanner #1');
    });

    test('CheckInScanOutcome differentiates valid and conflict states', () {
      const validOutcome = CheckInScanOutcome(
        result: ScanValidationResult.valid,
        guestName: 'Sarah Connor',
        tableNumber: 'VIP-1',
        allowedCompanions: 2,
      );
      expect(validOutcome.isValid, isTrue);

      const conflictOutcome = CheckInScanOutcome(
        result: ScanValidationResult.alreadyCheckedIn,
        message: 'Ticket already scanned.',
      );
      expect(conflictOutcome.isValid, isFalse);
    });
  });
}
