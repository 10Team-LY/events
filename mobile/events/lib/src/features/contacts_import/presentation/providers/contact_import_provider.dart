import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../../../core/utils/phone_normalizer.dart';
import '../../domain/models/import_contact_model.dart';

enum ContactFilter {
  all,
  valid,
  duplicates,
  invalid,
}

class ContactImportProvider extends ChangeNotifier {
  final AppDatabase? _database;
  final ImportTarget _target;
  final int? _eventId;
  final List<String> _externalExistingPhones;

  List<ImportContactModel> _contacts = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  ContactFilter _currentFilter = ContactFilter.all;

  // Cached existing phones and emails from local database
  final Set<String> _knownPhones = {};
  final Set<String> _knownEmails = {};

  ContactImportProvider({
    AppDatabase? database,
    required ImportTarget target,
    int? eventId,
    List<String> existingPhones = const [],
  })  : _database = database,
        _target = target,
        _eventId = eventId,
        _externalExistingPhones = existingPhones;

  List<ImportContactModel> get allContacts => _contacts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  ContactFilter get currentFilter => _currentFilter;
  ImportTarget get target => _target;

  int get totalCount => _contacts.length;
  int get selectedCount => _contacts.where((c) => c.isSelected && c.isValid).length;
  int get validCount => _contacts.where((c) => c.isValid).length;
  int get duplicateCount => _contacts.where((c) => c.isDuplicate).length;
  int get invalidCount => _contacts.where((c) => c.validationError != null).length;

  bool get isAllSelected {
    final validList = _contacts.where((c) => c.isValid).toList();
    if (validList.isEmpty) return false;
    return validList.every((c) => c.isSelected);
  }

  /// Normalizes a phone number for consistent Libyan/international matching.
  static String normalizePhone(String raw) {
    return PhoneNormalizer.toE164(raw, fallbackCountryCode: '218') ?? raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
  }

  /// Normalizes email (lowercase & trimmed).
  static String normalizeEmail(String raw) {
    return raw.trim().toLowerCase();
  }

  /// Loads known existing phones & emails from local Drift SQLite.
  Future<void> initLocalRecords() async {
    _knownPhones.clear();
    _knownEmails.clear();

    for (final p in _externalExistingPhones) {
      if (p.trim().isNotEmpty) _knownPhones.add(normalizePhone(p));
    }

    if (_database == null) return;

    try {
      if (_target == ImportTarget.guests) {
        final localGuests = await _database.getDirectoryGuests();
        for (final g in localGuests) {
          if (g.phone.isNotEmpty) _knownPhones.add(normalizePhone(g.phone));
        }

        if (_eventId != null && _eventId > 0) {
          final eventGuests = await _database.getEventGuests(_eventId);
          for (final eg in eventGuests) {
            if (eg.phone.isNotEmpty) _knownPhones.add(normalizePhone(eg.phone));
            if (eg.snapshotPhone.isNotEmpty) _knownPhones.add(normalizePhone(eg.snapshotPhone));
          }
        }
      } else {
        // Staff target
        final localStaff = await _database.getStaffList();
        for (final s in localStaff) {
          if (s.phoneNumber.isNotEmpty) _knownPhones.add(normalizePhone(s.phoneNumber));
          if (s.email.isNotEmpty) _knownEmails.add(normalizeEmail(s.email));
        }
      }
    } catch (_) {}
  }

  /// Sets raw imported contacts and executes validation and duplicate detection.
  void setContacts(List<ImportContactModel> rawContacts) {
    _contacts = [];
    final Set<String> seenInBatchPhones = {};
    final Set<String> seenInBatchEmails = {};

    for (final raw in rawContacts) {
      final name = raw.name.trim();
      final phone = normalizePhone(raw.selectedPhone);
      final email = raw.selectedEmail != null ? normalizeEmail(raw.selectedEmail!) : null;

      String? validationError;
      if (name.isEmpty) {
        validationError = 'Missing name';
      } else if (phone.isEmpty || phone.length < 8) {
        validationError = 'Missing or invalid phone';
      }

      bool isDuplicate = false;
      String? dupReason;

      if (phone.isNotEmpty) {
        if (_knownPhones.contains(phone)) {
          isDuplicate = true;
          dupReason = _target == ImportTarget.guests ? 'Already exists in guests' : 'Already exists in staff';
        } else if (seenInBatchPhones.contains(phone)) {
          isDuplicate = true;
          dupReason = 'Duplicate phone in this import';
        } else {
          seenInBatchPhones.add(phone);
        }
      }

      if (!isDuplicate && email != null && email.isNotEmpty) {
        if (_knownEmails.contains(email)) {
          isDuplicate = true;
          dupReason = 'Email already exists in staff';
        } else if (seenInBatchEmails.contains(email)) {
          isDuplicate = true;
          dupReason = 'Duplicate email in this import';
        } else {
          seenInBatchEmails.add(email);
        }
      }

      final contact = raw.copyWith(
        selectedPhone: phone,
        selectedEmail: email,
        validationError: validationError,
        isDuplicate: isDuplicate,
        duplicateReason: dupReason,
        isSelected: validationError == null && !isDuplicate,
      );

      _contacts.add(contact);
    }

    notifyListeners();
  }

  /// Returns filtered and search-matching contacts.
  List<ImportContactModel> get filteredContacts {
    return _contacts.where((contact) {
      // 1. Filter Tab
      switch (_currentFilter) {
        case ContactFilter.all:
          break;
        case ContactFilter.valid:
          if (!contact.isValid) return false;
          break;
        case ContactFilter.duplicates:
          if (!contact.isDuplicate) return false;
          break;
        case ContactFilter.invalid:
          if (contact.validationError == null) return false;
          break;
      }

      // 2. Search Query with Arabic normalization
      if (_searchQuery.trim().isNotEmpty) {
        final normQuery = normalizeArabicText(_searchQuery);
        final normName = normalizeArabicText(contact.name);
        final cleanQueryDigits = _searchQuery.replaceAll(RegExp(r'[^\d]'), '');
        final cleanPhoneDigits = contact.selectedPhone.replaceAll(RegExp(r'[^\d]'), '');

        final nameMatches = normName.contains(normQuery);
        final phoneMatches = cleanQueryDigits.isNotEmpty && cleanPhoneDigits.contains(cleanQueryDigits);
        final emailMatches = contact.emails.any((e) => e.toLowerCase().contains(_searchQuery.toLowerCase()));

        if (!nameMatches && !phoneMatches && !emailMatches) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  void setFilter(ContactFilter filter) {
    if (_currentFilter != filter) {
      _currentFilter = filter;
      notifyListeners();
    }
  }

  void toggleSelection(ImportContactModel contact) {
    contact.isSelected = !contact.isSelected;
    notifyListeners();
  }

  void selectAll() {
    for (final c in _contacts) {
      if (c.isValid) {
        c.isSelected = true;
      }
    }
    notifyListeners();
  }

  void deselectAll() {
    for (final c in _contacts) {
      c.isSelected = false;
    }
    notifyListeners();
  }

  /// Updates which phone number is selected for a contact with multiple numbers,
  /// and re-evaluates duplicate status.
  void selectPhoneNumber(ImportContactModel contact, String newPhone) {
    final normalized = normalizePhone(newPhone);
    contact.selectedPhone = normalized;

    // Recheck duplicate status
    if (_knownPhones.contains(normalized)) {
      contact.isDuplicate = true;
      contact.duplicateReason = _target == ImportTarget.guests ? 'Already exists in guests' : 'Already exists in staff';
      contact.isSelected = false;
    } else {
      contact.isDuplicate = false;
      contact.duplicateReason = null;
      if (contact.validationError == null) {
        contact.isSelected = true;
      }
    }

    notifyListeners();
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String? error) {
    _errorMessage = error;
    _isLoading = false;
    notifyListeners();
  }

  /// Returns selected contacts that are valid.
  List<ImportContactModel> getSelectedValidContacts() {
    return _contacts.where((c) => c.isSelected && c.isValid).toList();
  }
}
