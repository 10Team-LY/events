import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/ghost_slot_block.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/slot_action_bar.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/time_axis.dart';
import 'package:material_ui/material_ui.dart';

Widget createTestWidget(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  group('Calendar Widget Tests', () {
    testWidgets('TimeAxis renders 24-hour markers', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const SingleChildScrollView(child: TimeAxis(hourHeight: 60.0)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('00:00'), findsOneWidget);
      expect(find.text('12:00'), findsOneWidget);
      expect(find.text('23:00'), findsOneWidget);
    });

    testWidgets('GhostSlotBlock renders time and duration chips', (
      tester,
    ) async {
      final slot = CalendarSlotSelection(
        venueId: 1,
        venueName: 'Al Nakheel Hall',
        date: DateTime(2026, 11, 20),
        startTime: const TimeOfDay(hour: 2, minute: 0),
        duration: const Duration(hours: 1),
      );

      Duration? updatedDuration;
      bool cleared = false;

      await tester.pumpWidget(
        createTestWidget(
          Stack(
            children: [
              GhostSlotBlock(
                slot: slot,
                hourHeight: 60.0,
                laneWidth: 200.0,
                onDurationChanged: (d) => updatedDuration = d,
                onClear: () => cleared = true,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find quick duration chips
      expect(find.text('30m'), findsOneWidget);
      expect(find.text('1h'), findsOneWidget);
      expect(find.text('2h'), findsOneWidget);

      await tester.tap(find.text('2h'));
      expect(updatedDuration, const Duration(hours: 2));

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cleared, isTrue);
    });

    testWidgets('GhostSlotBlock indicates conflict in warning style', (
      tester,
    ) async {
      final conflictSlot = CalendarSlotSelection(
        venueId: 1,
        venueName: 'Al Nakheel Hall',
        date: DateTime(2026, 11, 20),
        startTime: const TimeOfDay(hour: 14, minute: 0),
        duration: const Duration(hours: 1),
        hasConflict: true,
        conflictingEventTitle: 'VIP Reception',
      );

      await tester.pumpWidget(
        createTestWidget(
          Stack(
            children: [
              GhostSlotBlock(
                slot: conflictSlot,
                hourHeight: 60.0,
                laneWidth: 200.0,
                onDurationChanged: (_) {},
                onClear: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.textContaining('Conflict: VIP Reception'), findsOneWidget);
    });

    testWidgets('SlotActionBar displays slot details and fires proceed', (
      tester,
    ) async {
      final slot = CalendarSlotSelection(
        venueId: 2,
        venueName: 'Crystal Ballroom',
        date: DateTime(2026, 11, 20),
        startTime: const TimeOfDay(hour: 15, minute: 0),
        duration: const Duration(hours: 2),
      );

      CalendarSlotSelection? proceededSlot;

      await tester.pumpWidget(
        createTestWidget(
          SlotActionBar(
            slot: slot,
            onDurationChanged: (_) {},
            onProceed: (s) => proceededSlot = s,
            onDismiss: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Crystal Ballroom'), findsOneWidget);
      expect(find.text('Create Event'), findsOneWidget);

      await tester.tap(find.text('Create Event'));
      expect(proceededSlot, equals(slot));
    });
  });
}
