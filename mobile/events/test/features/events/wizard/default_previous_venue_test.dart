import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_1_details.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _RecordingEventsRepository implements EventsRepository {
  int submitCount = 0;

  @override
  Future<EventSummaryModel> submitWizardAtomic(
    Map<String, dynamic> payload, {
    required String draftId,
  }) async {
    submitCount++;
    return EventSummaryModel(
      id: 888,
      title: payload['event']?['title'] ?? 'Created',
      date: DateTime.now(),
      accessMode: payload['event']?['access_mode'] ?? 'event_pass',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubVenuesProvider extends ChangeNotifier implements VenuesProvider {
  final List<VenueModel> _venues;

  _StubVenuesProvider(this._venues);

  @override
  bool get isLoading => false;

  @override
  List<VenueModel> get allVenues => _venues;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Default Previous Venue Persistence & Resolution', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('returns null on empty database', () async {
      expect(await db.getDefaultPreviousActiveVenue(), isNull);
    });

    test('prefers explicit last selected active venue and clears on wipeAllData', () async {
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(10),
          name: 'Royal Tent',
          city: const drift.Value('Tripoli'),
          address: const drift.Value('Corniche Rd'),
        ),
      );
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(20),
          name: 'Garden Lounge',
          city: const drift.Value('Benghazi'),
          address: const drift.Value('Park Ave'),
        ),
      );
      // Latest event points to venue 10, while explicit metadata points to 20.
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const drift.Value(101),
          title: 'Earlier Gala',
          date: DateTime.utc(2026, 12, 1),
          venueId: const drift.Value(10),
          updatedAt: drift.Value(DateTime.utc(2026, 12, 2)),
        ),
      );
      await db.setLastSelectedVenueId(20);

      final resolved = await db.getDefaultPreviousActiveVenue();
      expect(resolved, isNotNull);
      expect(resolved!.id, 20);
      expect(resolved.name, 'Garden Lounge');

      await db.wipeAllData();
      expect(await db.getDefaultPreviousActiveVenue(), isNull);
    });

    test('falls back to latest active event venue when no metadata exists or saved venue is inactive', () async {
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(1),
          name: 'Archived Hall',
          isActive: const drift.Value(false),
        ),
      );
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(2),
          name: 'Active Ballroom',
          city: const drift.Value('Misrata'),
        ),
      );
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const drift.Value(201),
          title: 'Archived Venue Event',
          date: DateTime.utc(2026, 11, 5),
          venueId: const drift.Value(1),
          updatedAt: drift.Value(DateTime.utc(2026, 12, 5)),
        ),
      );
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const drift.Value(202),
          title: 'Active Venue Event',
          date: DateTime.utc(2026, 11, 1),
          venueId: const drift.Value(2),
          updatedAt: drift.Value(DateTime.utc(2026, 12, 1)),
        ),
      );
      await db.setLastSelectedVenueId(1);

      final resolved = await db.getDefaultPreviousActiveVenue();
      expect(resolved, isNotNull);
      expect(resolved!.id, 2);
      expect(resolved.name, 'Active Ballroom');
    });
  });

  group('EventWizardProvider Previous Venue Behavior', () {
    late AppDatabase db;
    late _RecordingEventsRepository repo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = _RecordingEventsRepository();
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(5),
          name: 'Pearl Pavilion',
          city: const drift.Value('Tripoli'),
          address: const drift.Value('Marina Way'),
        ),
      );
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(6),
          name: 'Summit Center',
          city: const drift.Value('Tripoli'),
          address: const drift.Value('Tech Park'),
        ),
      );
      await db.setLastSelectedVenueId(5);
    });

    tearDown(() async {
      await db.close();
    });

    test('auto-selects previous venue on fresh wizard with zero network calls', () async {
      final provider = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 'tenant-1',
      );
      addTearDown(provider.dispose);

      // Allow the lightweight async local lookup to finish.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repo.submitCount, 0);
      expect(provider.payload.venueId, 5);
      expect(provider.payload.venueName, 'Pearl Pavilion');
      expect(provider.payload.venueAddress, 'Marina Way');
      expect(provider.isVenuePreselectedFromHistory, isTrue);

      // Manually switching clears history badge flag and persists new choice.
      provider.updateDetails(
        venueId: 6,
        venueName: 'Summit Center',
        venueAddress: 'Tech Park',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(provider.isVenuePreselectedFromHistory, isFalse);
      expect((await db.getDefaultPreviousActiveVenue())?.id, 6);
    });

    test('does not override explicit initialVenueId or resumed draft', () async {
      final explicitProvider = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 'tenant-1',
        initialPayload: EventDraftPayload(
          venueId: 6,
          venueName: 'Summit Center',
          venueAddress: 'Tech Park',
        ),
      );
      addTearDown(explicitProvider.dispose);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(explicitProvider.payload.venueId, 6);
      expect(explicitProvider.isVenuePreselectedFromHistory, isFalse);
    });

    test('persists default venue upon submitFinalAtomic even when fallback came from events', () async {
      // Clear metadata and rely on event fallback -> venue 6
      await db.wipeAllData();
      await db.into(db.venuesTable).insert(
        VenuesTableCompanion.insert(
          id: const drift.Value(6),
          name: 'Summit Center',
          city: const drift.Value('Tripoli'),
          address: const drift.Value('Tech Park'),
        ),
      );
      await db.into(db.eventsTable).insert(
        EventsTableCompanion.insert(
          id: const drift.Value(90),
          title: 'Prior Summit',
          date: DateTime.utc(2026, 10, 1),
          venueId: const drift.Value(6),
          updatedAt: drift.Value(DateTime.utc(2026, 10, 2)),
        ),
      );

      final provider = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 'tenant-1',
      );
      addTearDown(provider.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(provider.payload.venueId, 6);
      provider.updateDetails(title: 'Next Summit');

      var succeeded = false;
      await provider.submitFinalAtomic(
        null,
        publish: true,
        onSuccess: () => succeeded = true,
      );
      expect(succeeded, isTrue);
      expect((await db.getDefaultPreviousActiveVenue())?.id, 6);
    });
  });

  group('Step1DetailsView Pre-selected Venue UI', () {
    testWidgets(
      'displays pre-selected venue badge in AR/EN at 320px/2.0x scale and clears cleanly',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final repo = _RecordingEventsRepository();
        await db.into(db.venuesTable).insert(
          VenuesTableCompanion.insert(
            id: const drift.Value(12),
            name: 'Oasis Grand Hall',
            city: const drift.Value('Tripoli'),
            address: const drift.Value('Palm Blvd'),
            capacity: const drift.Value(350),
          ),
        );
        await db.setLastSelectedVenueId(12);

        final wizard = EventWizardProvider(
          db: db,
          repository: repo,
          tenantSlug: 't1',
        );
        final venuesProv = _StubVenuesProvider(const [
          VenueModel(
            id: 12,
            name: 'Oasis Grand Hall',
            city: 'Tripoli',
            address: 'Palm Blvd',
            capacity: 350,
          ),
        ]);

        tester.view.physicalSize = const Size(320, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppDatabase>.value(value: db),
              ChangeNotifierProvider<EventWizardProvider>.value(value: wizard),
              ChangeNotifierProvider<VenuesProvider>.value(value: venuesProv),
              ChangeNotifierProvider<ConnectivityMonitor>(
                create: (_) => ConnectivityMonitor(),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Step1DetailsView(onSaveDraftAndExit: () {}),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Oasis Grand Hall'), findsOneWidget);
        expect(find.text('From previous event'), findsOneWidget);
        expect(find.text('Change on Map'), findsOneWidget);

        // Tap Clear and verify venue is cleared cleanly so organizer can pick another.
        await tester.ensureVisible(find.text('Clear'));
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();

        expect(find.text('Oasis Grand Hall'), findsNothing);
        expect(find.text('From previous event'), findsNothing);
        expect(wizard.payload.venueId, isNull);
        expect(wizard.isVenuePreselectedFromHistory, isFalse);

        wizard.dispose();
        venuesProv.dispose();
        await db.close();
      },
    );
  });
}
