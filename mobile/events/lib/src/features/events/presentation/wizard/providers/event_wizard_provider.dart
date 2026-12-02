import 'dart:async';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:material_ui/material_ui.dart';

import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/network/connectivity/action_policy.dart';
import 'package:events/src/core/network/connectivity/connectivity_gate.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/events/wizard/domain/seating_engine.dart';
import 'package:events/src/features/events/wizard/domain/staff_suggestions_engine.dart';
import 'package:events/src/features/events/wizard/domain/venue_conflict_engine.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';

class EventWizardProvider extends ChangeNotifier {
  final AppDatabase _db;
  final EventsRepository _repository;

  EventDraft _draft;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isSubmitting = false;
  bool _isDisposed = false;
  bool _isVenuePreselectedFromHistory = false;
  bool _hasUserTouchedVenue = false;
  String? _errorMessage;
  int? _errorStep;
  List<AvailableSlot> _conflictSuggestedSlots = const [];
  Timer? _debounceTimer;

  EventWizardProvider({
    required AppDatabase db,
    required EventsRepository repository,
    String? initialDraftId,
    String tenantSlug = '',
    Map<String, dynamic>? sourceContext,
    EventDraftPayload? initialPayload,
  }) : _db = db,
       _repository = repository,
       _draft = EventDraft.create(
         draftId: initialDraftId,
         tenantSlug: tenantSlug,
         sourceContext: sourceContext,
         initialPayload: initialPayload,
       ) {
    if (initialDraftId != null) {
      _loadDraftFromDb(initialDraftId);
    } else if (initialPayload?.venueId == null) {
      _applyDefaultPreviousVenueIfNeeded();
    }
  }

  // Getters
  EventDraft get draft => _draft;
  EventDraftPayload get payload => _draft.payload;
  int get currentStep => _draft.currentStep;
  List<WizardStepKey> get steps =>
      WizardStepMapper.stepsForMode(_draft.payload.accessMode);
  int get totalSteps => steps.length;
  WizardStepKey get activeStepKey =>
      steps[_draft.currentStep.clamp(0, steps.length - 1)];
  bool get isEventPassMode => _draft.payload.accessMode == 'event_pass';
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isSubmitting => _isSubmitting;
  bool get isVenuePreselectedFromHistory => _isVenuePreselectedFromHistory;
  String? get errorMessage => _errorMessage;
  int? get errorStep => _errorStep;
  List<AvailableSlot> get conflictSuggestedSlots => _conflictSuggestedSlots;

  Future<void> _applyDefaultPreviousVenueIfNeeded() async {
    try {
      final venue = await _db.getDefaultPreviousActiveVenue();
      if (_isDisposed ||
          _hasUserTouchedVenue ||
          _draft.payload.venueId != null ||
          venue == null) {
        return;
      }
      final resolvedAddress =
          venue.address.isNotEmpty ? venue.address : venue.city;
      _draft = _draft.copyWith(
        payload: _draft.payload.copyWith(
          venueId: venue.id,
          venueName: venue.name,
          venueAddress: resolvedAddress,
        ),
      );
      _isVenuePreselectedFromHistory = true;
      notifyListeners();
    } catch (_) {
      // Non-critical default lookup; fail silently without blocking wizard.
    }
  }

  Future<void> _loadDraftFromDb(String draftId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final savedDraft = await _db.getDraft(draftId);
      if (savedDraft != null) {
        final deserializedPayload = EventDraft.deserializePayload(
          savedDraft.payloadJson,
        );
        final logicalKey = deserializedPayload.wizardStep >= 1 &&
                deserializedPayload.wizardStep <= 5
            ? deserializedPayload.wizardStep
            : (savedDraft.currentStep >= 1 && savedDraft.currentStep <= 5
                ? savedDraft.currentStep
                : 1);
        final displayIdx = WizardStepMapper.displayIndexForLogical(
          deserializedPayload.accessMode,
          logicalKey,
        );
        _draft = _draft.copyWith(
          payload: deserializedPayload.copyWith(wizardStep: logicalKey),
          currentStep: displayIdx,
          createdAt: savedDraft.createdAt,
          updatedAt: savedDraft.updatedAt,
          tenantSlug: savedDraft.tenantSlug,
        );
      }
    } catch (_) {
      // Fallback to in-memory initial draft
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------- STEP NAVIGATION ----------

  void setStep(int step) {
    final maxIdx = (totalSteps - 1).clamp(0, 10);
    final clamped = step.clamp(0, maxIdx);
    final logical = WizardStepMapper.logicalForDisplayIndex(
      _draft.payload.accessMode,
      clamped,
    );
    if (_draft.currentStep != clamped || _draft.payload.wizardStep != logical) {
      _draft = _draft.copyWith(
        currentStep: clamped,
        payload: _draft.payload.copyWith(wizardStep: logical),
        updatedAt: DateTime.now(),
      );
      saveDraftNow();
      notifyListeners();
    }
  }

  void nextStep() {
    if (_draft.currentStep < totalSteps - 1) {
      setStep(_draft.currentStep + 1);
    }
  }

  void prevStep() {
    if (_draft.currentStep > 0) {
      setStep(_draft.currentStep - 1);
    }
  }

  void jumpToStep(int step) {
    setStep(step);
  }

  void jumpToLogicalStep(WizardStepKey key) {
    final idx = WizardStepMapper.displayIndexForLogical(
      _draft.payload.accessMode,
      key.logicalValue,
    );
    setStep(idx);
  }

  Future<void> saveDraftNow() async {
    _debounceTimer?.cancel();
    _isSaving = true;
    try {
      final now = DateTime.now();
      _draft = _draft.copyWith(updatedAt: now);
      await _db.saveDraft(
        EventDraftsTableCompanion(
          draftId: drift.Value(_draft.draftId),
          payloadJson: drift.Value(_draft.serializePayload()),
          // Persist logical key (1..5) so resume maps accurately across modes
          currentStep: drift.Value(_draft.payload.wizardStep),
          createdAt: drift.Value(_draft.createdAt),
          updatedAt: drift.Value(_draft.updatedAt),
          tenantSlug: drift.Value(_draft.tenantSlug),
          sourceContext: drift.Value(_draft.sourceContext?.toString()),
        ),
      );
    } catch (_) {
      // Local save resilience
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ---------- ACCESS MODE, HOSTS & PASS CONFIG ----------

  void _scheduleDebouncedSave() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      saveDraftNow();
    });
  }

  void setAccessMode(String mode) {
    if (_draft.payload.accessMode == mode) return;
    final nextDisplay = WizardStepMapper.displayIndexForLogical(
      mode,
      _draft.payload.wizardStep,
    );
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(accessMode: mode),
      currentStep: nextDisplay,
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void addHost(DraftHost host) {
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(
        hosts: [..._draft.payload.hosts, host],
      ),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void updateHost(DraftHost updated) {
    final next = _draft.payload.hosts
        .map((h) => h.clientKey == updated.clientKey ? updated : h)
        .toList();
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(hosts: next),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  void removeHost(String clientKey) {
    final filtered = _draft.payload.hosts
        .where((h) => h.clientKey != clientKey)
        .toList();
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(hosts: filtered),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void updatePassConfig(DraftPassConfig passConfig) {
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(passConfig: passConfig),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  void updateInvitationConfig(Map<String, dynamic> config) {
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(invitationConfig: config),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  // ---------- STEP 1: DETAILS & SCHEDULE ----------

  void updateDetails({
    String? title,
    String? description,
    int? venueId,
    bool clearVenueId = false,
    String? venueName,
    String? venueAddress,
    DateTime? date,
    DateTime? endsAt,
    int? expectedGuests,
    bool? publish,
  }) {
    final venueChanged = venueId != null || clearVenueId;
    if (venueChanged) {
      _hasUserTouchedVenue = true;
      _isVenuePreselectedFromHistory = false;
      if (venueId != null && !clearVenueId) {
        unawaited(_db.setLastSelectedVenueId(venueId));
      }
    }
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(
        title: title,
        description: description,
        venueId: venueId,
        clearVenueId: clearVenueId,
        venueName: venueName,
        venueAddress: venueAddress,
        date: date,
        endsAt: endsAt,
        expectedGuests: expectedGuests,
        publish: publish,
      ),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  List<LocalEvent> checkVenueConflictLocal(List<LocalEvent> allEvents) {
    final venueId = _draft.payload.venueId;
    final start = _draft.payload.date;
    final end = _draft.payload.endsAt;
    if (venueId == null || start == null || end == null) return const [];

    return VenueConflictEngine.findConflicts(
      venueId: venueId,
      start: start,
      end: end,
      events: allEvents,
    );
  }

  List<AvailableSlot> findNextAvailableSlotsLocal(List<LocalEvent> allEvents) {
    final venueId = _draft.payload.venueId;
    final start = _draft.payload.date;
    final end = _draft.payload.endsAt;
    if (venueId == null || start == null || end == null) return const [];

    final duration = end.difference(start);
    return VenueConflictEngine.findNextAvailableSlots(
      venueId: venueId,
      duration: duration,
      preferredStart: start,
      events: allEvents,
    );
  }

  // ---------- STEP 2: TEAM & CAPABILITIES ----------

  void computeStaffSuggestionsLocal({
    required List<LocalStaff> staffList,
    required List<LocalEvent> allEvents,
    required List<LocalEventAssignment> existingAssignments,
    List<String> venueGates = const [],
  }) {
    final start =
        _draft.payload.date ?? DateTime.now().add(const Duration(days: 1));
    final end = _draft.payload.endsAt ?? start.add(const Duration(hours: 4));

    final suggestions = StaffSuggestionsEngine.computeSuggestions(
      staffList: staffList,
      allEvents: allEvents,
      existingAssignments: existingAssignments,
      eventStart: start,
      eventEnd: end,
      venueGates: venueGates,
    );

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(staff: suggestions),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void toggleStaffIncluded(int staffId) {
    final updatedStaff = _draft.payload.staff.map((s) {
      if (s.staffId == staffId) {
        return s.copyWith(included: !s.included);
      }
      return s;
    }).toList();

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(staff: updatedStaff),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  void updateStaffAssignment(DraftStaffAssignment assignment) {
    final updatedStaff = _draft.payload.staff.map((s) {
      if (s.staffId == assignment.staffId) {
        return assignment;
      }
      return s;
    }).toList();

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(staff: updatedStaff),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  // ---------- STEP 3: GUESTS & COMPANIONS ----------

  void addGuests(List<DraftGuest> newGuests) {
    // Avoid phone duplicates in draft
    final existingPhones = _draft.payload.guests
        .map((g) => g.snapshotPhone)
        .toSet();
    final deduplicated = newGuests
        .where((g) => !existingPhones.contains(g.snapshotPhone))
        .toList();

    final merged = [..._draft.payload.guests, ...deduplicated];
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(guests: merged),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void removeGuest(String clientKey) {
    final filtered = _draft.payload.guests
        .where((g) => g.clientKey != clientKey)
        .toList();
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(guests: filtered),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void updateGuest(DraftGuest updated) {
    final updatedList = _draft.payload.guests.map((g) {
      if (g.clientKey == updated.clientKey) {
        return updated;
      }
      return g;
    }).toList();

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(guests: updatedList),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  // ---------- STEP 4: TABLES & SEATING ----------

  void generateTablesLocal({
    required int count,
    required int capacity,
    int startNumber = 1,
    String shape = 'round',
    String zone = '',
  }) {
    final generated = SeatingEngine.generateTables(
      count: count,
      capacity: capacity,
      startNumber: startNumber,
      shape: shape,
      zone: zone,
      existingTables: _draft.payload.tables,
    );

    final mergedTables = [..._draft.payload.tables, ...generated];
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(tables: mergedTables),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void clearTables() {
    // Unassign guests
    final unseated = _draft.payload.guests
        .map((g) => g.copyWith(clearTableNumber: true))
        .toList();
    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(tables: const [], guests: unseated),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void removeTable(String tableNumber) {
    final filteredTables = _draft.payload.tables
        .where((t) => t.tableNumber != tableNumber)
        .toList();
    // Unseat guests from this table
    final unseated = _draft.payload.guests.map((g) {
      if (g.tableNumber == tableNumber) {
        return g.copyWith(clearTableNumber: true);
      }
      return g;
    }).toList();

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(
        tables: filteredTables,
        guests: unseated,
      ),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
  }

  void assignGuestToTable(String clientKey, String? tableNumber) {
    final updatedGuests = _draft.payload.guests.map((g) {
      if (g.clientKey == clientKey) {
        return g.copyWith(
          tableNumber: tableNumber,
          clearTableNumber: tableNumber == null || tableNumber.isEmpty,
        );
      }
      return g;
    }).toList();

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(guests: updatedGuests),
      updatedAt: DateTime.now(),
    );
    _scheduleDebouncedSave();
    notifyListeners();
  }

  AutoSeatResult autoSeatGuestsLocal({
    String mode = 'balanced',
    bool keepGroups = true,
    int spareSeats = 0,
    bool onlyUnseated = true,
  }) {
    final result = SeatingEngine.autoSeatGuests(
      tables: _draft.payload.tables,
      guests: _draft.payload.guests,
      mode: mode,
      keepGroups: keepGroups,
      spareSeats: spareSeats,
      onlyUnseated: onlyUnseated,
    );

    _draft = _draft.copyWith(
      payload: _draft.payload.copyWith(guests: result.updatedGuests),
      updatedAt: DateTime.now(),
    );
    saveDraftNow();
    notifyListeners();
    return result;
  }

  // ---------- STEP 5: FINAL ATOMIC SUBMISSION ----------

  Future<EventSummaryModel?> submitFinalAtomic(
    BuildContext? context, {
    required bool publish,
    required VoidCallback onSuccess,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _errorStep = null;
    _conflictSuggestedSlots = const [];
    notifyListeners();

    try {
      Future<EventSummaryModel?> runSubmission() async {
        final payloadData = _draft.payload
            .copyWith(publish: publish)
            .toRequestPayload(draftId: _draft.draftId);

        final createdEvent = await _repository.submitWizardAtomic(
          payloadData,
          draftId: _draft.draftId,
        );

        final finalVenueId = _draft.payload.venueId;
        if (finalVenueId != null && finalVenueId > 0) {
          await _db.setLastSelectedVenueId(finalVenueId);
        }

        // Clean up local draft upon successful submission
        await _db.deleteDraft(_draft.draftId);
        onSuccess();
        return createdEvent;
      }

      if (context != null) {
        return await ConnectivityGate.runAction<EventSummaryModel?>(
          context,
          action: AppAction.createEvent,
          onRequest: runSubmission,
        );
      } else {
        return await runSubmission();
      }
    } on VenueConflictException catch (e) {
      _errorMessage = e.message;
      _conflictSuggestedSlots = e.nextAvailableSlots.map((s) {
        return AvailableSlot(
          startsAt: DateTime.parse(s['starts_at'] as String),
          endsAt: DateTime.parse(s['ends_at'] as String),
        );
      }).toList();
      _errorStep = 0;
      setStep(0); // Jump to Step 1 Details
      return null;
    } on DioException catch (e) {
      _errorMessage = ApiErrorParser.parse(e);
      // Map error to step
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('event') || data.containsKey('venue')) {
          _errorStep = 0;
        } else if (data.containsKey('staff')) {
          _errorStep = 1;
        } else if (data.containsKey('guests')) {
          _errorStep = 2;
        } else if (data.containsKey('tables')) {
          _errorStep = 3;
        }
      }
      if (_errorStep != null) {
        setStep(_errorStep!);
      }
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _debounceTimer?.cancel();
    super.dispose();
  }
}
