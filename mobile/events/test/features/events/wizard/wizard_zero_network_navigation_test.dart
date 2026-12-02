import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';

class CountingEventsRepository implements EventsRepository {
  int submitCount = 0;
  String? lastDraftId;
  Map<String, dynamic>? lastPayload;

  @override
  Future<EventSummaryModel> submitWizardAtomic(
    Map<String, dynamic> payload, {
    required String draftId,
  }) async {
    submitCount++;
    lastDraftId = draftId;
    lastPayload = payload;
    return EventSummaryModel(
      id: 999,
      title: payload['event']?['title'] ?? 'Created Event',
      date: DateTime.now(),
      guestCount: 1,
      confirmedCount: 0,
    );
  }

  // Any other call would throw UnimplementedError ensuring 0 other HTTP calls
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('EventWizard Zero-Network Navigation & Single Atomic Submission', () {
    late AppDatabase db;
    late CountingEventsRepository repo;
    late EventWizardProvider provider;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = CountingEventsRepository();
      provider = EventWizardProvider(
        db: db,
        repository: repo,
        tenantSlug: 'test-tenant',
      );
    });

    tearDown(() async {
      provider.dispose();
      await db.close();
    });

    test('Navigating steps 0-4 performs ZERO HTTP requests, and final submit sends exactly ONE', () async {
      // 1. Initial Step (0-indexed: Step 0 is Details)
      expect(provider.currentStep, 0);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] No network calls on init');
      provider.setAccessMode('personal_invites');

      provider.updateDetails(
        title: 'Zero Network Gala',
        venueId: 10,
        venueName: 'Palace Hall',
        date: DateTime.utc(2026, 12, 1, 18, 0),
        endsAt: DateTime.utc(2026, 12, 1, 22, 0),
        expectedGuests: 50,
      );
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 0 edit makes 0 HTTP calls');

      // Transition to Step 1 (Team)
      provider.nextStep();
      expect(provider.currentStep, 1);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 0 -> 1 transition makes 0 HTTP calls');

      // 2. Step 1 Team
      provider.toggleStaffIncluded(5);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 1 edit makes 0 HTTP calls');

      // Transition to Step 2 (Guests)
      provider.nextStep();
      expect(provider.currentStep, 2);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 1 -> 2 transition makes 0 HTTP calls');

      // 3. Step 2 Guests
      provider.addGuests([
        const DraftGuest(
          guestId: 1,
          snapshotName: 'VIP Guest',
          snapshotPhone: '+970599111222',
          allowedCompanions: 1,
        ),
      ]);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 2 guest add makes 0 HTTP calls');

      // Transition to Step 3 (Seating)
      provider.nextStep();
      expect(provider.currentStep, 3);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 2 -> 3 transition makes 0 HTTP calls');

      // 4. Step 3 Seating
      provider.generateTablesLocal(count: 2, capacity: 6);
      provider.autoSeatGuestsLocal(mode: 'balanced');
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 3 local seating makes 0 HTTP calls');

      // Transition to Step 4 (Review)
      provider.nextStep();
      expect(provider.currentStep, 4);
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Step 3 -> 4 review makes 0 HTTP calls');

      // Verify draft state exists in local Drift database before final submit
      await provider.saveDraftNow();
      final savedDraft = await db.getDraft(provider.draft.draftId);
      expect(savedDraft, isNotNull);
      expect(savedDraft!.draftId, provider.draft.draftId);

      // Total HTTP requests during entire wizard steps 0-4 navigation: ZERO
      expect(repo.submitCount, 0, reason: '[AUDIT_ZERO_NETWORK] Total HTTP calls across steps must be 0');

      // 5. Final Step 4 Atomic Submit
      var onSuccessCalled = false;
      final createdEvent = await provider.submitFinalAtomic(
        null,
        publish: false,
        onSuccess: () => onSuccessCalled = true,
      );
      expect(createdEvent, isNotNull);
      expect(onSuccessCalled, isTrue);
      expect(repo.submitCount, 1, reason: '[AUDIT_SINGLE_TRIP] Exactly ONE request sent for complete creation');
      expect(repo.lastDraftId, provider.draft.draftId);
      expect(repo.lastPayload!['draft_id'], provider.draft.draftId);
      expect(repo.lastPayload!['event']['title'], 'Zero Network Gala');
      expect((repo.lastPayload!['guests'] as List).length, 1);
      expect((repo.lastPayload!['tables'] as List).length, 2);

      // Verify draft is deleted from local Drift SQLite after successful atomic submission
      final draftAfterSubmit = await db.getDraft(provider.draft.draftId);
      expect(draftAfterSubmit, isNull, reason: 'Draft must be cleared from SQLite upon successful atomic creation');
    });
  });
}
