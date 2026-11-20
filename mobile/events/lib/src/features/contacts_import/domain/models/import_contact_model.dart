enum ImportTarget {
  guests,
  staff,
}

enum ImportSource {
  phoneContacts,
  vcfFile,
}

class ImportContactModel {
  final String id;
  final String name;
  final List<String> phoneNumbers;
  String selectedPhone;
  final List<String> emails;
  String? selectedEmail;
  final ImportSource source;
  bool isSelected;
  bool isDuplicate;
  String? duplicateReason;
  String? validationError;

  ImportContactModel({
    required this.id,
    required this.name,
    required this.phoneNumbers,
    required this.selectedPhone,
    this.emails = const [],
    this.selectedEmail,
    required this.source,
    this.isSelected = true,
    this.isDuplicate = false,
    this.duplicateReason,
    this.validationError,
  });

  bool get hasMultiplePhones => phoneNumbers.length > 1;
  bool get hasMultipleEmails => emails.length > 1;

  bool get isValid => validationError == null && !isDuplicate && name.trim().isNotEmpty && selectedPhone.trim().isNotEmpty;

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed[0].toUpperCase();
  }

  ImportContactModel copyWith({
    String? id,
    String? name,
    List<String>? phoneNumbers,
    String? selectedPhone,
    List<String>? emails,
    String? selectedEmail,
    ImportSource? source,
    bool? isSelected,
    bool? isDuplicate,
    String? duplicateReason,
    String? validationError,
  }) {
    return ImportContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumbers: phoneNumbers ?? this.phoneNumbers,
      selectedPhone: selectedPhone ?? this.selectedPhone,
      emails: emails ?? this.emails,
      selectedEmail: selectedEmail ?? this.selectedEmail,
      source: source ?? this.source,
      isSelected: isSelected ?? this.isSelected,
      isDuplicate: isDuplicate ?? this.isDuplicate,
      duplicateReason: duplicateReason ?? this.duplicateReason,
      validationError: validationError ?? this.validationError,
    );
  }
}
