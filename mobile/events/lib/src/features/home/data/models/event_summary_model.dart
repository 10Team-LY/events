import 'venue_model.dart';
import '../../../../core/database/app_database.dart';
import '../../../events/wizard/domain/event_draft_models.dart';

class GuestSummaryModel {
  final int totalPeople;
  final int invitedCount;
  final int confirmed;
  final int confirmedTotal;
  final int declined;
  final int pending;
  final int checkedIn;

  const GuestSummaryModel({
    this.totalPeople = 0,
    this.invitedCount = 0,
    this.confirmed = 0,
    this.confirmedTotal = 0,
    this.declined = 0,
    this.pending = 0,
    this.checkedIn = 0,
  });

  factory GuestSummaryModel.fromJson(Map<String, dynamic> json) {
    return GuestSummaryModel(
      totalPeople: json['total_people'] as int? ?? 0,
      invitedCount: json['invited_count'] as int? ?? 0,
      confirmed: json['confirmed'] as int? ?? 0,
      confirmedTotal: json['confirmed_total'] as int? ?? (json['confirmed'] as int? ?? 0),
      declined: json['declined'] as int? ?? 0,
      pending: json['pending'] as int? ?? 0,
      checkedIn: json['checked_in'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_people': totalPeople,
      'invited_count': invitedCount,
      'confirmed': confirmed,
      'confirmed_total': confirmedTotal,
      'declined': declined,
      'pending': pending,
      'checked_in': checkedIn,
    };
  }
}

class EventStaffAssignmentModel {
  final int id;
  final int staffId;
  final String username;
  final String fullName;
  final String phone;
  final String role;
  final List<String> capabilities;
  final String gateName;
  final String instructions;

  const EventStaffAssignmentModel({
    required this.id,
    required this.staffId,
    this.username = '',
    this.fullName = '',
    this.phone = '',
    this.role = 'gate_scanner',
    this.capabilities = const [],
    this.gateName = '',
    this.instructions = '',
  });

  String get displayName => fullName.isNotEmpty ? fullName : username;

  String get initials {
    final name = displayName.trim();
    if (name.isEmpty) return 'S';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  factory EventStaffAssignmentModel.fromJson(Map<String, dynamic> json) {
    return EventStaffAssignmentModel(
      id: json['id'] as int? ?? 0,
      staffId: json['staff'] as int? ?? (json['staff_id'] as int? ?? 0),
      username: json['staff_username'] as String? ?? (json['username'] as String? ?? ''),
      fullName: json['staff_full_name'] as String? ?? (json['full_name'] as String? ?? ''),
      phone: json['staff_phone'] as String? ?? (json['phone'] as String? ?? ''),
      role: json['role'] as String? ?? 'gate_scanner',
      capabilities: (json['capabilities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      gateName: json['gate_name'] as String? ?? '',
      instructions: json['instructions'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'staff': staffId,
      'staff_username': username,
      'staff_full_name': fullName,
      'staff_phone': phone,
      'role': role,
      'capabilities': capabilities,
      'gate_name': gateName,
      'instructions': instructions,
    };
  }
}

class EventSummaryModel {
  final int id;
  final String title;
  final String description;
  final DateTime date;
  final DateTime? endsAt;
  final String status;
  final String venueName;
  final String venueAddress;
  final VenueModel? venue;
  final int? venueId;
  final int expectedGuests;
  final bool detailsChangedAfterInvite;
  final DateTime? cancelledAt;
  final String cancelReason;
  final int wizardStep;
  final DateTime? publishedAt;
  final int guestCount;
  final int confirmedCount;
  final int checkedInCount;
  final GuestSummaryModel guestSummary;
  final List<EventStaffAssignmentModel> assignedStaffMembers;
  final String? draftId;

  const EventSummaryModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.date,
    this.endsAt,
    this.status = 'upcoming',
    this.venueName = '',
    this.venueAddress = '',
    this.venue,
    this.venueId,
    this.expectedGuests = 0,
    this.detailsChangedAfterInvite = false,
    this.cancelledAt,
    this.cancelReason = '',
    this.wizardStep = 1,
    this.publishedAt,
    this.guestCount = 0,
    this.confirmedCount = 0,
    this.checkedInCount = 0,
    this.guestSummary = const GuestSummaryModel(),
    this.assignedStaffMembers = const [],
    this.draftId,
  });

  factory EventSummaryModel.fromLocalDraft(LocalEventDraft draft) {
    EventDraftPayload payload = const EventDraftPayload();
    try {
      payload = EventDraft.deserializePayload(draft.payloadJson);
    } catch (_) {}

    final date = payload.date ?? draft.createdAt;
    return EventSummaryModel(
      id: -draft.draftId.hashCode.abs(),
      title: payload.title.isNotEmpty ? payload.title : 'مسودة بدون عنوان',
      description: payload.description,
      date: date,
      endsAt: payload.endsAt,
      status: 'draft',
      venueName: payload.venueName,
      venueAddress: payload.venueAddress,
      venueId: payload.venueId,
      expectedGuests: payload.expectedGuests,
      wizardStep: draft.currentStep + 1,
      draftId: draft.draftId,
    );
  }

  bool get isDraft => status.toLowerCase() == 'draft';
  bool get isLive => status.toLowerCase() == 'live';
  bool get isUpcoming => status.toLowerCase() == 'upcoming';
  bool get isFinished => status.toLowerCase() == 'finished';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  /// Whether the event is within its active check-in/scanning window:
  /// true if live now, or starts within 6 hours, or started recently without being finished.
  bool get isScanWindowActive {
    if (isCancelled || isFinished) return false;
    if (isLive) return true;
    final now = DateTime.now();
    final difference = date.difference(now);
    return difference.inHours <= 6 && !date.isBefore(now.subtract(const Duration(hours: 12)));
  }

  int get totalInvitedPeople =>
      guestSummary.totalPeople > 0 ? guestSummary.totalPeople : guestCount;

  int get confirmedPeople =>
      guestSummary.confirmedTotal > 0 ? guestSummary.confirmedTotal : confirmedCount;

  int? get effectiveVenueId => venueId ?? venue?.id;

  String get effectiveVenueName {
    if (venue != null && venue!.name.isNotEmpty) return venue!.name;
    if (venueName.isNotEmpty) return venueName;
    return '';
  }

  String get effectiveVenueAddress {
    if (venue != null && venue!.address.isNotEmpty) return venue!.address;
    if (venueAddress.isNotEmpty) return venueAddress;
    return '';
  }

  factory EventSummaryModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      return DateTime.tryParse(val.toString()) ?? DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      return DateTime.tryParse(val.toString());
    }

    return EventSummaryModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      date: parseDate(json['date']),
      endsAt: parseNullableDate(json['ends_at']),
      status: json['status'] as String? ?? 'upcoming',
      venueName: json['venue_name'] as String? ?? '',
      venueAddress: json['venue_address'] as String? ?? '',
      venue: json['venue'] != null && json['venue'] is Map<String, dynamic>
          ? VenueModel.fromJson(json['venue'] as Map<String, dynamic>)
          : null,
      venueId: json['venue_id'] as int? ??
          (json['venue'] is int
              ? json['venue'] as int
              : (json['venue'] is Map ? json['venue']['id'] as int? : null)),
      expectedGuests: json['expected_guests'] as int? ?? 0,
      detailsChangedAfterInvite: json['details_changed_after_invite'] as bool? ?? false,
      cancelledAt: parseNullableDate(json['cancelled_at']),
      cancelReason: json['cancel_reason'] as String? ?? '',
      wizardStep: json['wizard_step'] as int? ?? 1,
      publishedAt: parseNullableDate(json['published_at']),
      guestCount: json['guest_count'] as int? ?? 0,
      confirmedCount: json['confirmed_count'] as int? ?? 0,
      checkedInCount: json['checked_in_count'] as int? ?? 0,
      guestSummary: json['guest_summary'] != null && json['guest_summary'] is Map<String, dynamic>
          ? GuestSummaryModel.fromJson(json['guest_summary'] as Map<String, dynamic>)
          : const GuestSummaryModel(),
      assignedStaffMembers: (json['assigned_staff_members'] as List<dynamic>?)
              ?.map((e) => EventStaffAssignmentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  factory EventSummaryModel.fromLocal(LocalEvent local, [VenueModel? venue]) {
    final summary = GuestSummaryModel(
      totalPeople: local.totalGuests,
      invitedCount: local.totalGuests,
      confirmed: local.confirmedGuests,
      confirmedTotal: local.confirmedPeople,
      declined: local.declinedGuests,
      pending: local.pendingGuests,
      checkedIn: local.checkedInGuests,
    );

    return EventSummaryModel(
      id: local.id,
      title: local.title,
      description: local.description,
      date: local.date,
      endsAt: local.endsAt,
      status: local.status,
      venueName: local.venueName,
      venueAddress: local.venueAddress,
      venue: venue,
      venueId: local.venueId,
      expectedGuests: local.expectedGuests,
      detailsChangedAfterInvite: local.detailsChangedAfterInvite,
      cancelledAt: local.cancelledAt,
      cancelReason: local.cancelReason,
      wizardStep: 1,
      guestCount: local.totalGuests,
      confirmedCount: local.confirmedGuests,
      checkedInCount: local.checkedInGuests,
      guestSummary: summary,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'date': date.toIso8601String(),
      if (endsAt != null) 'ends_at': endsAt!.toIso8601String(),
      'status': status,
      'wizard_step': wizardStep,
      if (publishedAt != null) 'published_at': publishedAt!.toIso8601String(),
      'venue_name': venueName,
      'venue_address': venueAddress,
      'venue_id': venueId ?? venue?.id,
      if (venue != null) 'venue': venue!.toJson(),
      'expected_guests': expectedGuests,
      'details_changed_after_invite': detailsChangedAfterInvite,
      if (cancelledAt != null) 'cancelled_at': cancelledAt!.toIso8601String(),
      'cancel_reason': cancelReason,
      'guest_count': guestCount,
      'confirmed_count': confirmedCount,
      'checked_in_count': checkedInCount,
      'guest_summary': guestSummary.toJson(),
      'assigned_staff_members': assignedStaffMembers.map((e) => e.toJson()).toList(),
    };
  }
}

typedef EventModel = EventSummaryModel;
