import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/event_summary_model.dart';
import 'hub_tile.dart';

/// Top 2-Column Grid of Hub Tiles for the Home Dashboard.
/// Displays:
/// 1. Events Hub Tile: Live countdown/status badge and upcoming events count.
/// 2. Venues Hub Tile: Active venues count and location-completeness alert (Organizers/Owners only).
class HubTilesGrid extends StatelessWidget {
  final HubSummaryModel? hubSummary;
  final EventSummaryModel? selectedEvent;
  final bool isOwner;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenVenues;

  const HubTilesGrid({
    super.key,
    required this.hubSummary,
    this.selectedEvent,
    required this.isOwner,
    required this.onOpenEvents,
    required this.onOpenVenues,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final eventsSummary = hubSummary?.events;
    final venuesSummary = hubSummary?.venues;

    // 1. Events Tile Data
    final upcomingCount =
        eventsSummary?.upcomingCount ??
        (selectedEvent != null ? (selectedEvent!.isUpcoming ? 1 : 0) : 0);
    final nextEvent = eventsSummary?.nextEvent;

    Widget eventsBadge;
    if (nextEvent != null) {
      if (nextEvent.isLive) {
        eventsBadge = _buildStatusBadge(
          text: isRtl ? 'مباشر الآن' : 'Live Now',
          icon: Icons.fiber_manual_record_rounded,
          color: const Color(0xFF00B894),
        );
      } else if (nextEvent.daysRemaining == 0) {
        eventsBadge = _buildStatusBadge(
          text: isRtl ? 'يبدأ اليوم' : 'Starts Today',
          icon: Icons.alarm_rounded,
          color: const Color(0xFFF39C12),
        );
      } else if (nextEvent.daysRemaining == 1) {
        eventsBadge = _buildStatusBadge(
          text: isRtl ? 'غداً' : 'Tomorrow',
          icon: Icons.event_available_rounded,
          color: AppColors.accentEvent,
        );
      } else if (nextEvent.daysRemaining == 2) {
        eventsBadge = _buildStatusBadge(
          text: isRtl ? 'بعد يومين' : 'In 2 days',
          icon: Icons.event_note_rounded,
          color: AppColors.accentEvent,
        );
      } else if (nextEvent.daysRemaining >= 3 &&
          nextEvent.daysRemaining <= 10) {
        eventsBadge = _buildStatusBadge(
          text: isRtl
              ? 'خلال ${nextEvent.daysRemaining} أيام'
              : 'In ${nextEvent.daysRemaining} days',
          icon: Icons.event_note_rounded,
          color: AppColors.accentEvent,
        );
      } else if (nextEvent.daysRemaining > 10) {
        eventsBadge = _buildStatusBadge(
          text: isRtl
              ? 'خلال ${nextEvent.daysRemaining} يوماً'
              : 'In ${nextEvent.daysRemaining} days',
          icon: Icons.event_note_rounded,
          color: AppColors.accentEvent,
        );
      } else {
        eventsBadge = _buildStatusBadge(
          text: isRtl ? 'قادمة' : 'Upcoming',
          icon: Icons.event_available_rounded,
          color: AppColors.accentEvent,
        );
      }
    } else if (selectedEvent != null && selectedEvent!.isLive) {
      eventsBadge = _buildStatusBadge(
        text: isRtl ? 'مباشر الآن' : 'Live Now',
        icon: Icons.fiber_manual_record_rounded,
        color: const Color(0xFF00B894),
      );
    } else {
      eventsBadge = _buildStatusBadge(
        text: isRtl ? 'لا توجد فعاليات' : 'No events',
        icon: Icons.event_busy_rounded,
        color: Colors.grey,
      );
    }

    final String eventsKpiLabel;
    if (isRtl) {
      if (upcomingCount == 1) {
        eventsKpiLabel = 'فعالية قادمة';
      } else if (upcomingCount == 2) {
        eventsKpiLabel = 'فعاليتان قادمتان';
      } else if (upcomingCount >= 3 && upcomingCount <= 10) {
        eventsKpiLabel = 'فعاليات قادمة';
      } else {
        eventsKpiLabel = 'فعالية قادمة';
      }
    } else {
      eventsKpiLabel = 'Upcoming';
    }

    final eventsTile = HubTile(
      title: isRtl ? 'الفعاليات' : 'Events',
      icon: Icons.event_available_rounded,
      accentColor: AppColors.accentEvent,
      kpiValue: '$upcomingCount',
      kpiLabel: eventsKpiLabel,
      statusBadge: eventsBadge,
      wavePhase: 0.0,
      onTap: onOpenEvents,
    );

    // If staff (not owner/organizer), only show the Events Tile
    if (!isOwner) {
      return eventsTile;
    }

    // 2. Venues Tile Data
    final totalVenues = venuesSummary?.totalActive ?? 0;
    final withoutLoc = venuesSummary?.withoutLocation ?? 0;

    Widget venuesBadge;
    if (withoutLoc > 0) {
      final withoutLocBadgeText = isRtl
          ? (withoutLoc == 1
                ? 'موقع بدون إحداثيات'
                : (withoutLoc == 2
                      ? 'موقعان بدون إحداثيات'
                      : (withoutLoc <= 10
                            ? '$withoutLoc مواقع بدون إحداثيات'
                            : '$withoutLoc موقعاً بدون إحداثيات')))
          : (withoutLoc == 1 ? '1 needs pin' : '$withoutLoc need pin');

      venuesBadge = _buildStatusBadge(
        text: withoutLocBadgeText,
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFE67E22),
      );
    } else if (totalVenues > 0) {
      venuesBadge = _buildStatusBadge(
        text: isRtl ? 'المواقع محددة' : 'Locations set',
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF00B894),
      );
    } else {
      venuesBadge = _buildStatusBadge(
        text: isRtl ? 'أضف موقع' : 'Add venue',
        icon: Icons.add_location_alt_rounded,
        color: AppColors.accentVenue,
      );
    }

    final String venuesKpiLabel;
    if (isRtl) {
      if (totalVenues == 1) {
        venuesKpiLabel = 'موقع واحد';
      } else if (totalVenues == 2) {
        venuesKpiLabel = 'موقعان';
      } else if (totalVenues >= 3 && totalVenues <= 10) {
        venuesKpiLabel = 'مواقع نشطة';
      } else {
        venuesKpiLabel = 'موقعاً نشطاً';
      }
    } else {
      venuesKpiLabel = 'Active';
    }

    final venuesTile = HubTile(
      title: isRtl ? 'القاعات' : 'Venues',
      icon: Icons.location_city_rounded,
      accentColor: AppColors.accentVenue,
      kpiValue: '$totalVenues',
      kpiLabel: venuesKpiLabel,
      statusBadge: venuesBadge,
      wavePhase: 0.09,
      onTap: onOpenVenues,
    );

    return Row(
      children: [
        Expanded(child: eventsTile),
        const SizedBox(width: 12),
        Expanded(child: venuesTile),
      ],
    );
  }

  Widget _buildStatusBadge({
    required String text,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
