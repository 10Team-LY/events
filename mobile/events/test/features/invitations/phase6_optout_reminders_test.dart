import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/api_constants.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/theme/app_theme.dart';
import 'package:events/src/features/guests/data/models/directory_guest_model.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/presentation/widgets/guest_list_item.dart';
import 'package:events/src/features/invitations/presentation/widgets/send_invitations_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _Phase6StubAdapter implements HttpClientAdapter {
  Map<String, dynamic>? lastCampaignBody;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == ApiConstants.invitationsMessagingReadiness) {
      return ResponseBody.fromString(
        jsonEncode({
          'ready': true,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'template_name': 'marasam_invitation_rsvp',
          'template_approved': true,
          'pacing_seconds_per_message': 1.5,
          'estimated_seconds': 30,
          'unit_cost_usd': 0.035,
          'estimated_cost_usd': 0.0,
          'estimated_live_cost_usd': 0.70,
          'daily_cap': 250,
          'used_today': 245,
          'remaining_today': 5,
          'messaging_tier': 'TIER_250',
          'quality_rating': 'GREEN',
          'in_quiet_hours': true,
          'send_window': {
            'start': '09:00',
            'end': '22:00',
            'timezone': 'Africa/Tripoli',
          },
          'counts': {
            'total_guests': 25,
            'valid_phones': 20,
            'unsent': 12,
            'no_reply': 6,
            'failed': 2,
            'opted_out': 3,
          },
          'checks': [
            {
              'key': 'provider_channel',
              'ok': true,
              'label_ar': 'Sandbox ready',
              'label_en': 'Sandbox ready',
              'required': true,
            },
          ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }

    if (options.path == ApiConstants.invitationsMessagePreview) {
      return ResponseBody.fromString(
        jsonEncode({'text': 'مرحباً بكم في حفل المساء', 'warnings': []}),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }

    if (options.path.endsWith('/campaigns/') && options.method == 'POST') {
      if (options.data is Map) {
        lastCampaignBody = Map<String, dynamic>.from(options.data as Map);
      }
      return ResponseBody.fromString(
        jsonEncode({
          'campaign': {
            'id': 'camp-p6-1',
            'event_id': 77,
            'name': 'No-Reply Reminder',
            'campaign_kind': lastCampaignBody?['campaign_kind'] ?? 'initial',
            'reminder_after_days': 3,
            'status': 'sending',
            'total_targets': 5,
            'queued_count': 5,
          },
          'queued_count': 5,
          'deferred_count': 1,
          'quiet_hours_delayed': true,
          'quiet_hours_delay_seconds': 3600,
          'provider': 'placeholder_whatsapp',
          'is_placeholder': true,
          'changes': {},
          'deleted': {},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }

    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  test('Drift schema v13 applies do_not_message across directory & event guests', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, 13);

    await db.applySyncChanges(
      changes: {
        'guests': [
          {
            'id': 11,
            'name': 'Dir OptOut',
            'phone': '+218911111111',
            'default_companions': 0,
            'notes': '',
            'do_not_message': true,
            'is_active': true,
            'group_ids': <int>[],
            'version': 2,
          },
        ],
        'event_guests': [
          {
            'id': 101,
            'event': 77,
            'guest': 11,
            'name': 'Dir OptOut',
            'phone': '+218911111111',
            'qr_token': 'qr-p6-101',
            'rsvp_token': 'rsvp-p6-101',
            'rsvp_status': 'pending',
            'whatsapp_status': 'not_sent',
            'do_not_message': true,
            'version': 2,
          },
        ],
      },
      deleted: const {},
    );

    final dirGuests = await db.getDirectoryGuests();
    final eventGuests = await db.getEventGuests(77);
    expect(dirGuests.single.doNotMessage, isTrue);
    expect(eventGuests.single.doNotMessage, isTrue);

    final model = DirectoryGuestModel.fromLocal(dirGuests.single);
    expect(model.doNotMessage, isTrue);
  });

  testWidgets('GuestListItem displays Opted Out badge when doNotMessage is true', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: GuestListItem(
            guest: GuestItemModel(
              id: 50,
              eventId: 77,
              name: 'Nadia OptOut',
              phone: '+218922222222',
              qrToken: 'qr-50',
              doNotMessage: true,
              createdAt: DateTime(2026, 12, 1),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Opted Out'), findsOneWidget);
  });

  testWidgets(
    'SendInvitationsSheet renders quiet hours, daily cap, opt-out exclusion, cost & sends reminder_no_reply',
    (tester) async {
      final adapter = _Phase6StubAdapter();
      final dioClient = DioClient(dio: Dio()..httpClientAdapter = adapter);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiProvider(
            providers: [
              Provider<DioClient>.value(value: dioClient),
              Provider<AppDatabase>.value(value: db),
            ],
            child: const Scaffold(
              body: SendInvitationsSheet(eventId: 77),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shows opted-out exclusion, quiet-hours notice, daily cap notice, sandbox cost estimate
      expect(find.textContaining('3 opted-out'), findsOneWidget);
      expect(find.textContaining('09:00-22:00'), findsOneWidget);
      expect(find.textContaining('5 of 250'), findsOneWidget);
      expect(find.textContaining('\$0.00 (Sandbox)'), findsOneWidget);

      // Select No-Reply Reminder campaign kind
      await tester.tap(find.text('No-Reply Reminder'));
      await tester.pumpAndSettle();

      // Accept consent & submit Send Now
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send Now'));
      await tester.pumpAndSettle();

      expect(adapter.lastCampaignBody?['campaign_kind'], 'reminder_no_reply');
      expect(adapter.lastCampaignBody?['filter'], 'no_reply');
      expect(adapter.lastCampaignBody?['defer_over_cap'], isTrue);
    },
  );
}
