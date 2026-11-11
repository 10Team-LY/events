import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_error_parser.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../../data/models/onboarding_models.dart';
import '../../data/repositories/onboarding_repository.dart';

class OrganizerOnboardingProvider extends ChangeNotifier {
  final OnboardingRepository _repository;

  int _currentStepIndex = 0;
  bool _step2EventCreated = false;
  bool _isLoading = false;
  String? _errorMessage;

  VenueModel? _createdVenue;
  EventSummaryModel? _createdEvent;
  int _addedGuestsCount = 0;
  int _addedStaffCount = 0;

  OrganizerOnboardingProvider(this._repository);

  int get currentStepIndex => _currentStepIndex;
  bool get step2EventCreated => _step2EventCreated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  VenueModel? get createdVenue => _createdVenue;
  EventSummaryModel? get createdEvent => _createdEvent;
  int get addedGuestsCount => _addedGuestsCount;
  int get addedStaffCount => _addedStaffCount;

  /// Dynamic total steps: 4 active steps (Venue, Event, [Guests], Staff)
  int get totalSteps => _step2EventCreated ? 4 : 3;

  /// Load persisted step position
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentStepIndex = prefs.getInt('organizer_onboarding_step') ?? 0;
      _step2EventCreated = prefs.getBool('organizer_step2_created') ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('organizer_onboarding_step', _currentStepIndex);
      await prefs.setBool('organizer_step2_created', _step2EventCreated);
    } catch (_) {}
  }

  Future<void> completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('organizer_onboarding_completed', true);
      await prefs.remove('organizer_onboarding_step');
      await prefs.remove('organizer_step2_created');
    } catch (_) {}
  }

  void previousStep() {
    if (_currentStepIndex > 0) {
      if (_currentStepIndex == 3 && !_step2EventCreated) {
        // Jump back over skipped guests step to step 1 (Event)
        _currentStepIndex = 1;
      } else {
        _currentStepIndex--;
      }
      _persistState();
      notifyListeners();
    }
  }

  void skipCurrentStep() {
    if (_currentStepIndex == 1) {
      // Skipped event step -> guests step cannot exist without event -> jump to staff
      _step2EventCreated = false;
      _currentStepIndex = 3; // Staff step
    } else if (_currentStepIndex == 2) {
      // Skipped guests step -> move to staff
      _currentStepIndex = 3;
    } else if (_currentStepIndex == 3) {
      // Skipped staff -> move to done
      _currentStepIndex = 4;
    }
    _persistState();
    notifyListeners();
  }

  // --- Step 1: Create Venue ---
  Future<VenueModel> submitVenue({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    String? city,
    int? capacity,
    String? contactPhone,
    String? placeId,
    String? mapsSourceUrl,
    String locationSource = 'pin',
    String? description,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final venue = await _repository.createVenue(
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
        city: city,
        capacity: capacity,
        contactPhone: contactPhone,
        placeId: placeId,
        mapsSourceUrl: mapsSourceUrl,
        locationSource: locationSource,
        description: description,
      );

      _createdVenue = venue;
      _currentStepIndex = 1; // Move to Event step
      await _persistState();
      return venue;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e, defaultMessage: 'Failed to create venue');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Step 2: Create First Event ---
  Future<EventSummaryModel> submitEvent({
    required String title,
    required DateTime date,
    required int venueId,
    String? description,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final event = await _repository.createEvent(
        title: title,
        date: date,
        venueId: venueId,
        description: description,
      );

      _createdEvent = event;
      _step2EventCreated = true;
      _currentStepIndex = 2; // Move to Guests step
      await _persistState();
      return event;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e, defaultMessage: 'Failed to create event');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Step 3: Bulk Create Guests ---
  Future<BulkGuestResult> submitGuests(List<BulkGuestInput> guests) async {
    if (_createdEvent == null) {
      throw Exception('Cannot add guests without an active event.');
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.bulkCreateGuests(
        eventId: _createdEvent!.id,
        guests: guests,
      );

      _addedGuestsCount += result.createdCount;
      _currentStepIndex = 3; // Move to Staff step
      await _persistState();
      return result;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e, defaultMessage: 'Failed to add guests');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Step 4: Add Staff ---
  Future<String?> submitStaff({
    required String emailOrPhone,
    required String firstName,
    required String lastName,
    String? password,
    bool assignToCurrentEvent = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final eventIds = (assignToCurrentEvent && _createdEvent != null)
          ? [_createdEvent!.id]
          : <int>[];

      final staffUser = await _repository.createStaff(
        emailOrPhone: emailOrPhone,
        firstName: firstName,
        lastName: lastName,
        password: password,
        eventIds: eventIds,
      );

      final tempPassword = staffUser['temporary_password'] as String?;

      _addedStaffCount++;
      _currentStepIndex = 4; // Move to Done screen
      await _persistState();
      return tempPassword;
    } catch (e) {
      _errorMessage = ApiErrorParser.extractMessage(e, defaultMessage: 'Failed to create staff account');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Resolve Google Maps link helper
  Future<Map<String, dynamic>> resolveMapLink(String url) {
    return _repository.resolveMapLink(url);
  }
}
