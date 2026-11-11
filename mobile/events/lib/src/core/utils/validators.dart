/// Centralized form and data validators across the GuestFlow platform.
/// Keeps client-side validation logic strictly aligned with backend Django REST Framework serializers.
class Validators {
  Validators._();

  /// Regex pattern matching backend DRF `VenueSerializer.validate_contact_phone`:
  /// - International format: `+` followed by 1-9 and 6-14 digits (e.g. `+966512345678`)
  /// - Standard country code format: e.g. `966512345678`
  /// - Domestic format starting with 0: e.g. `0512345678`, `0927633995`
  static final RegExp phoneRegex = RegExp(r'^(\+?[1-9]\d{6,14}|0\d{8,14})$');

  /// Cleans a phone string by removing whitespace, hyphens, and parentheses.
  static String cleanPhone(String? phone) {
    if (phone == null) return '';
    return phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
  }

  /// Checks if [phone] is a valid phone number.
  /// If [isRequired] is false and [phone] is null/empty, returns true.
  static bool isValidPhone(String? phone, {bool isRequired = false}) {
    final cleaned = cleanPhone(phone);
    if (cleaned.isEmpty) {
      return !isRequired;
    }
    return phoneRegex.hasMatch(cleaned);
  }

  /// Validates [phone] and returns an error message or `null` if valid.
  static String? validatePhone(
    String? phone, {
    bool isRequired = false,
    required String invalidMessage,
    String? requiredMessage,
  }) {
    final cleaned = cleanPhone(phone);
    if (cleaned.isEmpty) {
      return isRequired ? (requiredMessage ?? invalidMessage) : null;
    }
    if (!phoneRegex.hasMatch(cleaned)) {
      return invalidMessage;
    }
    return null;
  }

  /// Validates guest capacity number (> 0).
  static bool isValidCapacity(String? capacity, {bool isRequired = false}) {
    if (capacity == null || capacity.trim().isEmpty) {
      return !isRequired;
    }
    final parsed = int.tryParse(capacity.trim());
    return parsed != null && parsed > 0;
  }

  /// Validates guest capacity input and returns an error message or `null`.
  static String? validateCapacity(
    String? capacity, {
    bool isRequired = false,
    required String invalidMessage,
    String? requiredMessage,
  }) {
    if (capacity == null || capacity.trim().isEmpty) {
      return isRequired ? (requiredMessage ?? invalidMessage) : null;
    }
    final parsed = int.tryParse(capacity.trim());
    if (parsed == null || parsed <= 0) {
      return invalidMessage;
    }
    return null;
  }

  /// Validates geographic coordinates for a venue or event.
  /// Rejects null, (0, 0), and out-of-range latitude/longitude.
  static String? validateCoordinates({
    required double? latitude,
    required double? longitude,
    required String missingMessage,
    required String invalidCoordinatesMessage,
  }) {
    if (latitude == null || longitude == null) {
      return missingMessage;
    }
    if (latitude == 0.0 && longitude == 0.0) {
      return invalidCoordinatesMessage;
    }
    if (latitude < -90.0 || latitude > 90.0 || longitude < -180.0 || longitude > 180.0) {
      return invalidCoordinatesMessage;
    }
    return null;
  }

  /// Validates text field is non-empty and meets a minimum character length.
  static String? validateName(
    String? name, {
    int minLength = 2,
    required String requiredMessage,
    String? tooShortMessage,
  }) {
    if (name == null || name.trim().isEmpty) {
      return requiredMessage;
    }
    if (name.trim().length < minLength) {
      return tooShortMessage ?? requiredMessage;
    }
    return null;
  }

  /// Validates address text field.
  static String? validateAddress(
    String? address, {
    int minLength = 3,
    required String requiredMessage,
    String? tooShortMessage,
  }) {
    if (address == null || address.trim().isEmpty) {
      return requiredMessage;
    }
    if (address.trim().length < minLength) {
      return tooShortMessage ?? requiredMessage;
    }
    return null;
  }

  /// Validates username input.
  static String? validateUsername(String? value, String requiredMessage) {
    if (value == null || value.trim().isEmpty) {
      return requiredMessage;
    }
    if (value.trim().length < 3) {
      return requiredMessage;
    }
    return null;
  }

  /// Validates password input.
  static String? validatePassword(String? value, String requiredMessage) {
    if (value == null || value.trim().isEmpty) {
      return requiredMessage;
    }
    if (value.trim().length < 6) {
      return requiredMessage;
    }
    return null;
  }
}
