class OnboardingStatusModel {
  final bool needsOnboarding;
  final int venuesCount;
  final int eventsCount;
  final int guestsCount;
  final int staffCount;
  final String nextStep;

  const OnboardingStatusModel({
    required this.needsOnboarding,
    required this.venuesCount,
    required this.eventsCount,
    required this.guestsCount,
    required this.staffCount,
    required this.nextStep,
  });

  factory OnboardingStatusModel.fromJson(Map<String, dynamic> json) {
    return OnboardingStatusModel(
      needsOnboarding: json['needs_onboarding'] as bool? ?? false,
      venuesCount: json['venues_count'] as int? ?? 0,
      eventsCount: json['events_count'] as int? ?? 0,
      guestsCount: json['guests_count'] as int? ?? 0,
      staffCount: json['staff_count'] as int? ?? 0,
      nextStep: json['next_step'] as String? ?? 'venue',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'needs_onboarding': needsOnboarding,
      'venues_count': venuesCount,
      'events_count': eventsCount,
      'guests_count': guestsCount,
      'staff_count': staffCount,
      'next_step': nextStep,
    };
  }
}

class BulkGuestInput {
  final String name;
  final String phone;
  final int allowedCompanions;

  const BulkGuestInput({
    required this.name,
    required this.phone,
    this.allowedCompanions = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'allowed_companions': allowedCompanions,
    };
  }
}

class BulkGuestResult {
  final int createdCount;
  final int duplicatesCount;
  final List<dynamic> duplicates;
  final List<dynamic> errors;

  const BulkGuestResult({
    required this.createdCount,
    required this.duplicatesCount,
    this.duplicates = const [],
    this.errors = const [],
  });

  factory BulkGuestResult.fromJson(Map<String, dynamic> json) {
    return BulkGuestResult(
      createdCount: json['created_count'] as int? ?? 0,
      duplicatesCount: json['duplicates_count'] as int? ?? 0,
      duplicates: json['duplicates'] as List? ?? [],
      errors: json['errors'] as List? ?? [],
    );
  }
}
