import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../routing/app_router.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../dialogs/venue_schedule_dialog.dart';
import '../providers/venues_provider.dart';
import 'venue_share_sheet.dart';

class VenueDetailsSheet extends StatefulWidget {
  final VenueModel venue;
  final VoidCallback onEdit;
  final VoidCallback onArchiveToggle;
  final VoidCallback onDelete;

  const VenueDetailsSheet({
    super.key,
    required this.venue,
    required this.onEdit,
    required this.onArchiveToggle,
    required this.onDelete,
  });

  static bool _isShowing = false;

  @visibleForTesting
  static void resetShowingState() {
    _isShowing = false;
  }

  static Future<void> show(
    BuildContext context, {
    required VenueModel venue,
    required VoidCallback onEdit,
    required VoidCallback onArchiveToggle,
    required VoidCallback onDelete,
  }) async {
    if (_isShowing) return;
    _isShowing = true;
    try {
      final venuesProvider = context.read<VenuesProvider>();
      await showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => ChangeNotifierProvider<VenuesProvider>.value(
          value: venuesProvider,
          child: VenueDetailsSheet(
            venue: venue,
            onEdit: onEdit,
            onArchiveToggle: onArchiveToggle,
            onDelete: onDelete,
          ),
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  State<VenueDetailsSheet> createState() => _VenueDetailsSheetState();
}

class _VenueDetailsSheetState extends State<VenueDetailsSheet> {
  bool _isPastEventsExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<VenuesProvider>().loadVenueEvents(widget.venue.id);
      }
    });
  }

  Future<void> _launchExternalMap(
    BuildContext context,
    String? urlString,
  ) async {
    final lat = widget.venue.latitude;
    final lng = widget.venue.longitude;
    await ExternalLauncher.openDirections(
      lat,
      lng,
      label: widget.venue.name,
      address: widget.venue.address,
      fallbackUrl: urlString ?? widget.venue.mapsUrl,
      onEditVenueLocation: widget.onEdit,
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    final venuesProvider = context.watch<VenuesProvider>();
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final cardBg = isDark ? const Color(0xFF1E2022) : const Color(0xFFF8FAFC);

    final googleUrl =
        widget.venue.directionsUrlGoogle ??
        (widget.venue.hasLocation
            ? 'https://www.google.com/maps/dir/?api=1&destination=${widget.venue.latitude},${widget.venue.longitude}'
            : null);
    final appleUrl =
        widget.venue.directionsUrlApple ??
        (widget.venue.hasLocation
            ? 'https://maps.apple.com/?daddr=${widget.venue.latitude},${widget.venue.longitude}'
            : null);
    final wazeUrl =
        widget.venue.directionsUrlWaze ??
        (widget.venue.hasLocation
            ? 'https://waze.com/ul?ll=${widget.venue.latitude},${widget.venue.longitude}&navigate=yes'
            : null);

    final events = venuesProvider.getEventsForVenue(widget.venue.id);
    final isLoading = venuesProvider.isVenueEventsLoading(widget.venue.id);
    final error = venuesProvider.getVenueEventsError(widget.venue.id);
    final hasMore = venuesProvider.hasMoreVenueEvents(widget.venue.id);

    final totalCount = widget.venue.eventsSummary.totalCount > 0
        ? widget.venue.eventsSummary.totalCount
        : widget.venue.eventsCount;
    final upcomingCount = widget.venue.eventsSummary.upcomingCount;
    final liveCount = widget.venue.eventsSummary.liveCount;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderCol)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 12),
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Venue Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.accentVenue.withValues(
                            alpha: isDark ? 0.20 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.location_city_rounded,
                          color: AppColors.accentVenue,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    widget.venue.name,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                                if (widget.venue.isLive) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      l10n?.legendLive ?? 'LIVE',
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF10B981),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (widget.venue.city.isNotEmpty)
                              Text(
                                widget.venue.city,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Address info
                  if (widget.venue.address.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          size: 16,
                          color: textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.venue.address,
                            style: TextStyle(fontSize: 13, color: textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],

                  // Coordinates info
                  if (widget.venue.hasLocation) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.gps_fixed_rounded,
                          size: 16,
                          color: textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${widget.venue.latitude!.toStringAsFixed(6)}, ${widget.venue.longitude!.toStringAsFixed(6)}',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Direct Navigation Launcher Card
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderCol),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.directions_rounded,
                                size: 18,
                                color: AppColors.accentVenue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n?.directionsBtn ?? 'Directions',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                              // Copy coordinates shortcut
                              InkWell(
                                onTap: () {
                                  final latLngText =
                                      '${widget.venue.latitude!.toStringAsFixed(6)}, ${widget.venue.longitude!.toStringAsFixed(6)}';
                                  Clipboard.setData(
                                    ClipboardData(text: latLngText),
                                  );
                                  AppToast.success(
                                    context,
                                    l10n?.directionsCopiedToast ??
                                        'Coordinates copied!',
                                  );
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.copy_rounded,
                                        size: 13,
                                        color: textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'GPS',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              // Google Maps Primary Launcher
                              Expanded(
                                flex: 2,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF4285F4),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(Icons.map_rounded, size: 16),
                                  label: const Text(
                                    'Google Maps',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _launchExternalMap(context, googleUrl),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Apple Maps
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    side: BorderSide(color: borderCol),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.navigation_rounded,
                                    size: 15,
                                    color: Color(0xFF8B6BF7),
                                  ),
                                  label: Text(
                                    'Apple',
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _launchExternalMap(context, appleUrl),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Waze
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    side: BorderSide(color: borderCol),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.near_me_rounded,
                                    size: 15,
                                    color: Color(0xFF33CCFF),
                                  ),
                                  label: Text(
                                    'Waze',
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _launchExternalMap(context, wazeUrl),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // KPI Cards Row
                  Row(
                    children: [
                      // Upcoming KPI
                      Expanded(
                        child: _buildKpiCard(
                          label: l10n?.upcomingLabel ?? 'Upcoming',
                          value: '$upcomingCount',
                          icon: Icons.event_available_rounded,
                          color: const Color(0xFF10B981),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Live KPI (if > 0, else Total)
                      if (liveCount > 0) ...[
                        Expanded(
                          child: _buildKpiCard(
                            label: l10n?.liveNowLabel ?? 'Live Now',
                            value: '$liveCount',
                            icon: Icons.radio_button_checked,
                            color: const Color(0xFF10B981),
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],

                      // Total KPI
                      Expanded(
                        child: _buildKpiCard(
                          label: l10n?.totalEventsLabel ?? 'Total Events',
                          value: '$totalCount',
                          icon: Icons.event_note_rounded,
                          color: const Color(0xFF7C3AED),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Capacity KPI
                      Expanded(
                        child: _buildKpiCard(
                          label: l10n?.capacityMetricLabel ?? 'Capacity',
                          value:
                              widget.venue.capacity != null &&
                                  widget.venue.capacity! > 0
                              ? '${widget.venue.capacity}'
                              : '-',
                          icon: Icons.groups_rounded,
                          color: AppColors.accentEvent,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  Divider(color: borderCol, height: 1),
                  const SizedBox(height: 14),

                  // Section Title: Events at this venue
                  Row(
                    children: [
                      Text(
                        l10n?.eventsAtVenue ?? 'Events at this venue',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (events != null && events.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: borderCol,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${events.length}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      const Spacer(),
                      TextButton.icon(
                        icon: const Icon(
                          Icons.view_timeline_outlined,
                          size: 16,
                        ),
                        label: Text(
                          l10n?.openDayTimeline ?? 'Timeline',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () =>
                            VenueScheduleDialog.show(context, widget.venue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Events Content
                  _buildEventsSection(
                    context,
                    l10n: l10n,
                    events: events,
                    isLoading: isLoading,
                    error: error,
                    hasMore: hasMore,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action Buttons
          Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 10,
              bottom: MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: sheetBg,
              border: Border(top: BorderSide(color: borderCol)),
            ),
            child: Row(
              children: [
                // 1. Direct Directions Button
                if (widget.venue.hasLocation) ...[
                  Expanded(
                    flex: 3,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4285F4),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(
                        Icons.directions_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: Text(
                        l10n?.directionsBtn ?? 'Directions',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      onPressed: () => _launchExternalMap(context, googleUrl),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // 2. Share Button
                Expanded(
                  flex: widget.venue.hasLocation ? 2 : 1,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      side: BorderSide(color: borderCol),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(
                      Icons.share_rounded,
                      size: 16,
                      color: AppColors.accentVenue,
                    ),
                    label: Text(
                      l10n?.shareBtn ?? 'Share',
                      style: TextStyle(color: textPrimary, fontSize: 13),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      VenueShareSheet.show(context, widget.venue);
                    },
                  ),
                ),
                const SizedBox(width: 8),

                // 3. Edit Button
                Expanded(
                  flex: widget.venue.hasLocation ? 2 : 1,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      side: BorderSide(color: borderCol),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: textSecondary,
                    ),
                    label: Text(
                      l10n?.editBtn ?? 'Edit',
                      style: TextStyle(color: textPrimary, fontSize: 13),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onEdit();
                    },
                  ),
                ),
                const SizedBox(width: 8),

                // 4. Archive Button
                IconButton.outlined(
                  style: IconButton.styleFrom(
                    padding: const EdgeInsets.all(11),
                    side: BorderSide(color: borderCol),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    widget.venue.isActive
                        ? Icons.archive_outlined
                        : Icons.unarchive_outlined,
                    size: 18,
                    color: textSecondary,
                  ),
                  tooltip: widget.venue.isActive
                      ? (l10n?.archiveVenue ?? 'Archive')
                      : (l10n?.restoreVenue ?? 'Restore'),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onArchiveToggle();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: isDark ? 0.25 : 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildEventsSection(
    BuildContext context, {
    AppLocalizations? l10n,
    required List<EventSummaryModel>? events,
    required bool isLoading,
    required String? error,
    required bool hasMore,
    required bool isDark,
    required Color cardBg,
    required Color borderCol,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    // 1. Loading Skeleton
    if (isLoading && events == null) {
      return Column(
        children: List.generate(
          3,
          (_) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            height: 64,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderCol),
            ),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 2. Error State
    if (error != null && events == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              error,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => context.read<VenuesProvider>().loadVenueEvents(
                widget.venue.id,
                refresh: true,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(l10n?.retryBtn ?? 'Retry'),
            ),
          ],
        ),
      );
    }

    // 3. Empty State
    if (events == null || events.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderCol),
        ),
        child: Column(
          children: [
            Icon(
              Icons.event_busy_rounded,
              size: 36,
              color: textSecondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 8),
            Text(
              l10n?.noEventsScheduled ?? 'No events at this venue yet',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n?.scheduleNextEventHere ??
                  'Schedule your next event here with one tap.',
              style: TextStyle(fontSize: 11.5, color: textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentVenue,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(context);
                context.pushNewEvent(initialVenueId: widget.venue.id);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                l10n?.createEventHere ?? 'Create Event Here',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 4. Partitioned Events: Live first, Upcoming next, Past collapsed
    final liveEvents = events.where((e) => e.isLive).toList();
    final upcomingEvents = events.where((e) => e.isUpcoming).toList();
    final pastEvents = events
        .where((e) => e.isFinished || (!e.isLive && !e.isUpcoming))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Events Group
        if (liveEvents.isNotEmpty) ...[
          _buildGroupHeader(
            l10n?.legendLive ?? 'Live Now',
            const Color(0xFF10B981),
            Icons.radio_button_checked,
          ),
          const SizedBox(height: 6),
          ...liveEvents.map(
            (e) => _buildEventItem(
              e,
              l10n,
              isDark,
              cardBg,
              borderCol,
              textPrimary,
              textSecondary,
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Upcoming Events Group
        if (upcomingEvents.isNotEmpty) ...[
          if (liveEvents.isNotEmpty)
            _buildGroupHeader(
              l10n?.legendUpcoming ?? 'Upcoming',
              const Color(0xFF7C3AED),
              Icons.event_available_rounded,
            ),
          const SizedBox(height: 6),
          ...upcomingEvents.map(
            (e) => _buildEventItem(
              e,
              l10n,
              isDark,
              cardBg,
              borderCol,
              textPrimary,
              textSecondary,
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Past Events Collapsible Group
        if (pastEvents.isNotEmpty) ...[
          InkWell(
            onTap: () {
              setState(() {
                _isPastEventsExpanded = !_isPastEventsExpanded;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Row(
                children: [
                  Icon(
                    _isPastEventsExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${l10n?.pastEventsSection ?? 'Past Events'} (${pastEvents.length})',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isPastEventsExpanded) ...[
            const SizedBox(height: 6),
            ...pastEvents.map(
              (e) => _buildEventItem(
                e,
                l10n,
                isDark,
                cardBg,
                borderCol,
                textPrimary,
                textSecondary,
              ),
            ),
          ],
        ],

        // Show More Button for pagination
        if (hasMore) ...[
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: isLoading
                  ? null
                  : () => context.read<VenuesProvider>().loadMoreVenueEvents(
                      widget.venue.id,
                    ),
              icon: isLoading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded, size: 18),
              label: Text(
                isLoading
                    ? (l10n?.loading ?? 'Loading...')
                    : (l10n?.showMoreBtn ?? 'Show more events'),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGroupHeader(String title, Color color, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildEventItem(
    EventSummaryModel event,
    AppLocalizations? l10n,
    bool isDark,
    Color cardBg,
    Color borderCol,
    Color textPrimary,
    Color textSecondary,
  ) {
    Color statusColor;
    String statusLabel;

    if (event.isLive) {
      statusColor = const Color(0xFF10B981); // Emerald
      statusLabel = l10n?.legendLive ?? 'LIVE';
    } else if (event.isUpcoming) {
      statusColor = const Color(0xFF7C3AED); // Violet
      statusLabel = l10n?.legendUpcoming ?? 'UPCOMING';
    } else {
      statusColor = const Color(0xFF64748B); // Slate
      statusLabel = l10n?.finishedLabel ?? 'FINISHED';
    }

    final dateStr =
        '${event.date.year}-${event.date.month.toString().padLeft(2, '0')}-${event.date.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${event.date.hour.toString().padLeft(2, '0')}:${event.date.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderCol),
      ),
      child: Row(
        children: [
          // Event Leading Icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.event_rounded, size: 18, color: statusColor),
          ),
          const SizedBox(width: 10),

          // Title & Date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$dateStr • $timeStr',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.people_outline_rounded,
                      size: 12,
                      color: textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${event.confirmedCount}/${event.guestCount}',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
