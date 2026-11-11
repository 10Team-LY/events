import 'event_summary_model.dart';
import 'task_model.dart';
import 'staff_shift_model.dart';
import 'attention_item_model.dart';

class DashboardCounts {
  final int totalInvited;
  final int confirmed;
  final int awaiting;
  final int declined;
  final int checkedIn;

  const DashboardCounts({
    this.totalInvited = 0,
    this.confirmed = 0,
    this.awaiting = 0,
    this.declined = 0,
    this.checkedIn = 0,
  });

  /// Convenience aliases for UI consistency
  int get totalGuests => totalInvited;
  int get confirmedGuests => confirmed;

  factory DashboardCounts.fromJson(Map<String, dynamic> json) {
    return DashboardCounts(
      totalInvited: json['total_invited'] as int? ?? json['invited'] as int? ?? 0,
      confirmed: json['confirmed'] as int? ?? 0,
      awaiting: json['awaiting'] as int? ?? 0,
      declined: json['declined'] as int? ?? 0,
      checkedIn: json['checked_in'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_invited': totalInvited,
      'confirmed': confirmed,
      'awaiting': awaiting,
      'declined': declined,
      'checked_in': checkedIn,
    };
  }
}

class DashboardPercentages {
  final double confirmedPct;
  final double checkedInPct;

  const DashboardPercentages({
    this.confirmedPct = 0.0,
    this.checkedInPct = 0.0,
  });

  factory DashboardPercentages.fromJson(Map<String, dynamic> json) {
    double parsePct(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }

    return DashboardPercentages(
      confirmedPct: parsePct(json['confirmed_pct']),
      checkedInPct: parsePct(json['checked_in_pct']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'confirmed_pct': confirmedPct,
      'checked_in_pct': checkedInPct,
    };
  }
}

class NextEventSummaryModel {
  final int id;
  final String title;
  final DateTime date;
  final String status;
  final int daysRemaining;
  final bool isLive;

  const NextEventSummaryModel({
    required this.id,
    required this.title,
    required this.date,
    required this.status,
    required this.daysRemaining,
    required this.isLive,
  });

  factory NextEventSummaryModel.fromJson(Map<String, dynamic> json) {
    return NextEventSummaryModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      date: json['date'] != null
          ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: json['status'] as String? ?? 'upcoming',
      daysRemaining: json['days_remaining'] as int? ?? 0,
      isLive: json['is_live'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'date': date.toIso8601String(),
      'status': status,
      'days_remaining': daysRemaining,
      'is_live': isLive,
    };
  }
}

class EventHubSummaryModel {
  final int upcomingCount;
  final int totalCount;
  final NextEventSummaryModel? nextEvent;

  const EventHubSummaryModel({
    this.upcomingCount = 0,
    this.totalCount = 0,
    this.nextEvent,
  });

  factory EventHubSummaryModel.fromJson(Map<String, dynamic> json) {
    return EventHubSummaryModel(
      upcomingCount: json['upcoming_count'] as int? ?? 0,
      totalCount: json['total_count'] as int? ?? 0,
      nextEvent: json['next_event'] != null && json['next_event'] is Map<String, dynamic>
          ? NextEventSummaryModel.fromJson(json['next_event'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'upcoming_count': upcomingCount,
      'total_count': totalCount,
      if (nextEvent != null) 'next_event': nextEvent!.toJson(),
    };
  }
}

class VenueHubSummaryModel {
  final int totalActive;
  final int withoutLocation;

  const VenueHubSummaryModel({
    this.totalActive = 0,
    this.withoutLocation = 0,
  });

  factory VenueHubSummaryModel.fromJson(Map<String, dynamic> json) {
    return VenueHubSummaryModel(
      totalActive: json['total_active'] as int? ?? 0,
      withoutLocation: json['without_location'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_active': totalActive,
      'without_location': withoutLocation,
    };
  }
}

class HubSummaryModel {
  final EventHubSummaryModel events;
  final VenueHubSummaryModel? venues;

  const HubSummaryModel({
    this.events = const EventHubSummaryModel(),
    this.venues,
  });

  factory HubSummaryModel.fromJson(Map<String, dynamic> json) {
    return HubSummaryModel(
      events: json['events'] != null && json['events'] is Map<String, dynamic>
          ? EventHubSummaryModel.fromJson(json['events'] as Map<String, dynamic>)
          : const EventHubSummaryModel(),
      venues: json['venues'] != null && json['venues'] is Map<String, dynamic>
          ? VenueHubSummaryModel.fromJson(json['venues'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'events': events.toJson(),
      if (venues != null) 'venues': venues!.toJson(),
    };
  }
}

class DashboardModel {
  final EventSummaryModel? event;
  final DashboardCounts counts;
  final DashboardPercentages percentages;
  final List<AttentionItemModel> needsAttention;
  final List<TaskModel> myTasks;
  final StaffShiftModel? myShift;
  final List<String> quickActions;
  final HubSummaryModel? hubSummary;

  const DashboardModel({
    this.event,
    this.counts = const DashboardCounts(),
    this.percentages = const DashboardPercentages(),
    this.needsAttention = const [],
    this.myTasks = const [],
    this.myShift,
    this.quickActions = const [],
    this.hubSummary,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    List<AttentionItemModel> parseAttention(dynamic val) {
      if (val == null || val is! List) return [];
      return val.map((e) => AttentionItemModel.fromJson(e as Map<String, dynamic>)).toList();
    }

    List<TaskModel> parseTasks(dynamic val) {
      if (val == null || val is! List) return [];
      return val.map((e) => TaskModel.fromJson(e as Map<String, dynamic>)).toList();
    }

    List<String> parseActions(dynamic val) {
      if (val == null || val is! List) return [];
      return val.map((e) => e.toString()).toList();
    }

    return DashboardModel(
      event: json['event'] != null && json['event'] is Map<String, dynamic>
          ? EventSummaryModel.fromJson(json['event'] as Map<String, dynamic>)
          : null,
      counts: json['counts'] != null && json['counts'] is Map<String, dynamic>
          ? DashboardCounts.fromJson(json['counts'] as Map<String, dynamic>)
          : const DashboardCounts(),
      percentages: json['percentages'] != null && json['percentages'] is Map<String, dynamic>
          ? DashboardPercentages.fromJson(json['percentages'] as Map<String, dynamic>)
          : const DashboardPercentages(),
      needsAttention: parseAttention(json['needs_attention']),
      myTasks: parseTasks(json['my_tasks']),
      myShift: json['my_shift'] != null && json['my_shift'] is Map<String, dynamic>
          ? StaffShiftModel.fromJson(json['my_shift'] as Map<String, dynamic>)
          : null,
      quickActions: parseActions(json['quick_actions']),
      hubSummary: json['hub_summary'] != null && json['hub_summary'] is Map<String, dynamic>
          ? HubSummaryModel.fromJson(json['hub_summary'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (event != null) 'event': event!.toJson(),
      'counts': counts.toJson(),
      'percentages': percentages.toJson(),
      'needs_attention': needsAttention.map((e) => e.toJson()).toList(),
      'my_tasks': myTasks.map((e) => e.toJson()).toList(),
      if (myShift != null) 'my_shift': myShift!.toJson(),
      'quick_actions': quickActions,
      if (hubSummary != null) 'hub_summary': hubSummary!.toJson(),
    };
  }
}
