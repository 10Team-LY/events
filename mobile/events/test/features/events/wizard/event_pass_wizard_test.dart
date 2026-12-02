import 'package:drift/native.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_1_details.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_3_host_pass.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _RecordingEventsRepository implements EventsRepository {
  int submitCount = 0;
  Map<String, dynamic>? lastPayload;

  @override
  Future<EventSummaryModel> submitWizardAtomic(
    Map<String, dynamic> payload, {
    required String draftId,
  }) async {
    submitCount++;
    lastPayload = payload;
    return EventSummaryModel(
      id: 777,
      title: payload['event']?['title'] ?? 'Created',
      date: DateTime.now(),
      accessMode: payload['event']?['access_mode'] ?? 'event_pass',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubVenuesProvider extends ChangeNotifier implements VenuesProvider {
  @override
  bool get isLoading => false;

  @override
  List<VenueModel> get allVenues => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Event Pass Wizard Provider & Step Mapping', () {
    late AppDatabase db;
    late _RecordingEventsRepository repo;
    late EventWizardProvider provider;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = _RecordingEventsRepository();
      provider = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 'tenant-ep',
      );
    });

    tearDown(() async {
      provider.dispose();
      await db.close();
    });

    test('Defaults to event_pass 4-step flow and preserves guests on mode toggle', () async {
      expect(provider.isEventPassMode, isTrue);
      expect(provider.totalSteps, 4);
      expect(
        provider.steps,
        const [
          WizardStepKey.details,
          WizardStepKey.team,
          WizardStepKey.hostPassOrGuests,
          WizardStepKey.review,
        ],
      );

      // Switch to personal_invites, add guest, switch back to event_pass
      provider.setAccessMode('personal_invites');
      expect(provider.totalSteps, 5);
      provider.addGuests(const [
        DraftGuest(snapshotName: 'Guest A', snapshotPhone: '+218911111111'),
      ]);
      expect(provider.draft.payload.guests.length, 1);

      provider.setAccessMode('event_pass');
      expect(provider.totalSteps, 4);
      // Guests remain preserved inside local draft payload
      expect(provider.draft.payload.guests.length, 1);

      // Step mapping round-trip via SQLite persistence
      provider.jumpToStep(2); // Host & Pass (logical step 3)
      expect(provider.activeStepKey, WizardStepKey.hostPassOrGuests);
      expect(provider.draft.payload.wizardStep, 3);
      await provider.saveDraftNow();

      final saved = await db.getDraft(provider.draft.draftId);
      expect(saved, isNotNull);
      expect(saved!.currentStep, 3);

      // Reopen draft in a fresh provider and confirm display index resumes at 2
      final reopened = EventWizardProvider(
        db: db,
        repository: repo,
        initialDraftId: provider.draft.draftId,
        tenantSlug: 'tenant-ep',
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(reopened.activeStepKey, WizardStepKey.hostPassOrGuests);
      expect(reopened.currentStep, 2);
      reopened.dispose();
    });

    test('Host CRUD, pass config, and single atomic event_pass submission', () async {
      provider.updateDetails(
        title: 'Wedding Pass Event',
        venueId: 4,
        venueName: 'Al-Mahary Hall',
        date: DateTime.utc(2026, 12, 20, 19, 0),
        endsAt: DateTime.utc(2026, 12, 20, 23, 0),
        expectedGuests: 300,
      );

      provider.addHost(const DraftHost(
        clientKey: 'h1',
        name: 'Groom Family',
        phone: '+218912345678',
        notes: 'VIP side',
      ));
      provider.addHost(const DraftHost(
        clientKey: 'h2',
        name: 'Bride Family',
        phone: '+218923456789',
      ));
      expect(provider.draft.payload.hosts.length, 2);

      provider.updateHost(const DraftHost(
        clientKey: 'h2',
        name: 'Bride Side Updated',
        phone: '+218923456789',
      ));
      expect(provider.draft.payload.hosts[1].name, 'Bride Side Updated');

      provider.updatePassConfig(
        const DraftPassConfig(quota: 280, separatePerHost: true),
      );
      provider.updateInvitationConfig({'template_id': 'wedding_royal_arch'});

      expect(repo.submitCount, 0);
      final created = await provider.submitFinalAtomic(
        null,
        publish: true,
        onSuccess: () {},
      );
      expect(created, isNotNull);
      expect(repo.submitCount, 1);
      expect(repo.lastPayload?['event']?['access_mode'], 'event_pass');
      expect((repo.lastPayload?['hosts'] as List).length, 2);
      expect(repo.lastPayload?['pass_config']?['quota'], 280);
      expect(repo.lastPayload?['pass_config']?['separate_per_host'], isTrue);
      expect((repo.lastPayload?['guests'] as List? ?? const []).isEmpty, isTrue);
    });
  });

  group('Event Pass Wizard Responsive & Mode Dialog Layout', () {
    testWidgets('Step1Details confirms switch when guests exist & has zero overflow at 320px/200%',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = _RecordingEventsRepository();
      final wizard = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 't',
      );
      wizard.setAccessMode('personal_invites');
      wizard.addGuests(const [
        DraftGuest(snapshotName: 'Existing Guest', snapshotPhone: '+218911000111'),
      ]);

      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<EventWizardProvider>.value(value: wizard),
            ChangeNotifierProvider<VenuesProvider>.value(
              value: _StubVenuesProvider(),
            ),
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
      expect(find.text('How will you invite guests?'), findsOneWidget);
      expect(
        find.text('Great for weddings and family occasions'),
        findsOneWidget,
      );
      expect(
        find.text('Great for conferences, corporate and formal events'),
        findsOneWidget,
      );
      await tester.tap(find.text('Shared Entry Pass').first);
      await tester.pumpAndSettle();
      expect(find.text('Switch to Shared Entry Pass?'), findsOneWidget);

      await tester.ensureVisible(find.text('Switch method'));
      await tester.tap(find.text('Switch method'));
      await tester.pumpAndSettle();
      expect(wizard.isEventPassMode, isTrue);
      expect(wizard.draft.payload.guests.length, 1);

      wizard.dispose();
      await db.close();
    });

    testWidgets('Step3HostPass renders cleanly at 320px width and 2.0x text scale',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = _RecordingEventsRepository();
      final wizard = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 't',
      );
      wizard.addHost(const DraftHost(
        clientKey: 'h1',
        name: 'Host Long Name Family Representative',
        phone: '+218912345678',
      ));

      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<EventWizardProvider>.value(value: wizard),
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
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
                child: Step3HostPassView(onSaveDraftAndExit: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final err = tester.takeException();
      if (err is FlutterError) {
        debugPrint('STEP1_ERR: ${err.diagnostics.take(6).join('\n')}');
      }
      expect(err, isNull);
      expect(find.text('Host Long Name Family Representative'), findsOneWidget);

      wizard.dispose();
      await db.close();
    });
  });
}
