import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/guest_facet_counts.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';
import 'package:events/src/features/guests/presentation/widgets/guest_list_item.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

void main() {
  group('GuestModel Tests', () {
    test('Correct initials extraction', () {
      final guest1 = GuestItemModel(
        id: 1,
        eventId: 10,
        name: 'Sarah Connor',
        phone: '+966501234567',
        allowedCompanions: 1,
        confirmedCompanions: 1,
        qrToken: 'test_token_1',
        rsvpStatus: 'confirmed',
        createdAt: DateTime.now(),
      );
      expect(guest1.initials, 'SC');

      final guestSingle = guest1.copyWith(name: 'Madonna');
      expect(guestSingle.initials, 'M');

      final guestArabic = guest1.copyWith(name: 'أحمد علي');
      expect(guestArabic.initials, 'أع');
    });

    test('RSVP status getters', () {
      final now = DateTime.now();
      final accepted = GuestItemModel(
        id: 1,
        eventId: 1,
        name: 'Guest 1',
        phone: '123',
        qrToken: 'token_1',
        rsvpStatus: 'confirmed',
        createdAt: now,
      );
      expect(accepted.isAccepted, isTrue);
      expect(accepted.isDeclined, isFalse);
      expect(accepted.isPending, isFalse);

      final declined = accepted.copyWith(rsvpStatus: 'declined');
      expect(declined.isAccepted, isFalse);
      expect(declined.isDeclined, isTrue);
      expect(declined.isPending, isFalse);

      final pending = accepted.copyWith(rsvpStatus: 'pending');
      expect(pending.isAccepted, isFalse);
      expect(pending.isDeclined, isFalse);
      expect(pending.isPending, isTrue);
    });

    test('Json serialization roundtrip', () {
      final json = {
        'id': 42,
        'event': 5,
        'table': 2,
        'table_name': 'VIP-1',
        'name': 'John Connor',
        'phone': '+966512345678',
        'allowed_companions': 2,
        'confirmed_companions': 1,
        'total_party_size': 2,
        'qr_token': 'test_token',
        'is_confirmed': true,
        'is_checked_in': false,
        'rsvp_status': 'confirmed',
        'whatsapp_status': 'delivered',
        'rsvp_responded_at': '2026-11-06T00:00:00Z',
        'confirmed_at': '2026-11-06T00:00:00Z',
        'created_at': '2026-11-05T00:00:00Z',
      };

      final model = GuestItemModel.fromJson(json);
      expect(model.id, 42);
      expect(model.eventId, 5);
      expect(model.tableId, 2);
      expect(model.tableNumber, 'VIP-1');
      expect(model.name, 'John Connor');
      expect(model.totalPartySize, 2);
      expect(model.isAccepted, isTrue);
    });
  });

  group('TableModel Tests', () {
    test('Capacity and occupancy calculation', () {
      const table = TableModel(
        id: 1,
        eventId: 1,
        tableNumber: 'Table 1',
        capacity: 10,
        seatedCount: 7,
        isFull: false,
      );
      expect(table.availableSeats, 3);
      expect(table.occupancyRatio, closeTo(0.7, 0.001));

      final fullTable = table.copyWith(seatedCount: 10, isFull: true);
      expect(fullTable.availableSeats, 0);
      expect(fullTable.occupancyRatio, 1.0);
      expect(fullTable.isFull, isTrue);
    });
  });

  group('GuestFacetCounts Tests', () {
    test('Json parsing with defaults', () {
      final json = {
        'all': 100,
        'accepted': 60,
        'declined': 10,
        'pending': 30,
        'checked_in': 45,
        'unassigned_table': 20,
        'unassigned_confirmed': 15,
        'no_reply_3d': 5,
        'failed_invites': 2,
        'needs_fixing': 1,
      };

      final facets = GuestFacetCounts.fromJson(json);
      expect(facets.all, 100);
      expect(facets.accepted, 60);
      expect(facets.unassignedConfirmed, 15);
      expect(facets.noReply3d, 5);
      expect(facets.failedInvites, 2);
      expect(facets.needsFixing, 1);
    });
  });

  group('GuestListItem Widget Tests', () {
    testWidgets('Renders guest name, phone, table, and companions badge', (
      tester,
    ) async {
      final guest = GuestItemModel(
        id: 1,
        eventId: 1,
        tableId: 3,
        tableNumber: 'Table A',
        name: 'Sara Ahmed',
        phone: '+966500000000',
        allowedCompanions: 2,
        confirmedCompanions: 2,
        qrToken: 'token_123',
        rsvpStatus: 'confirmed',
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(body: GuestListItem(guest: guest)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sara Ahmed'), findsOneWidget);
      expect(find.text('+966500000000'), findsOneWidget);
      expect(find.text('Table A'), findsOneWidget);
      expect(find.text('+2'), findsOneWidget);
      expect(find.text('SA'), findsOneWidget);
    });
  });
}
