class GuestFacetCounts {
  final int all;
  final int confirmed;
  final int declined;
  final int pending;
  final int checkedIn;
  final int unassignedConfirmed;
  final int noReply3d;
  final int failedInvites;
  final int invalidPhone;

  const GuestFacetCounts({
    this.all = 0,
    this.confirmed = 0,
    this.declined = 0,
    this.pending = 0,
    this.checkedIn = 0,
    this.unassignedConfirmed = 0,
    this.noReply3d = 0,
    this.failedInvites = 0,
    this.invalidPhone = 0,
  });

  int get accepted => confirmed;
  int get needsFixing => invalidPhone;

  bool get hasAttentionItems =>
      unassignedConfirmed > 0 ||
      noReply3d > 0 ||
      failedInvites > 0 ||
      invalidPhone > 0;

  factory GuestFacetCounts.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const GuestFacetCounts();
    return GuestFacetCounts(
      all: json['all'] as int? ?? 0,
      confirmed: (json['accepted'] ?? json['confirmed']) as int? ?? 0,
      declined: json['declined'] as int? ?? 0,
      pending: json['pending'] as int? ?? 0,
      checkedIn: json['checked_in'] as int? ?? 0,
      unassignedConfirmed: json['unassigned_confirmed'] as int? ?? 0,
      noReply3d: json['no_reply_3d'] as int? ?? 0,
      failedInvites: json['failed_invites'] as int? ?? 0,
      invalidPhone: (json['needs_fixing'] ?? json['invalid_phone']) as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'all': all,
        'confirmed': confirmed,
        'declined': declined,
        'pending': pending,
        'checked_in': checkedIn,
        'unassigned_confirmed': unassignedConfirmed,
        'no_reply_3d': noReply3d,
        'failed_invites': failedInvites,
        'invalid_phone': invalidPhone,
      };
}

class GuestPeopleTotals {
  final int totalInvited;
  final int confirmedTotal;

  const GuestPeopleTotals({
    this.totalInvited = 0,
    this.confirmedTotal = 0,
  });

  factory GuestPeopleTotals.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const GuestPeopleTotals();
    return GuestPeopleTotals(
      totalInvited: (json['invited_people'] ?? json['total_invited']) as int? ?? 0,
      confirmedTotal: (json['confirmed_people'] ?? json['confirmed_total']) as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'total_invited': totalInvited,
        'confirmed_total': confirmedTotal,
      };
}
