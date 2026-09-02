class Validators {
  static String? validateUsername(String? value, String requiredMessage) {
    if (value == null || value.trim().isEmpty) {
      return requiredMessage;
    }
    if (value.trim().length < 3) {
      return requiredMessage;
    }
    return null;
  }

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
