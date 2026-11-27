import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';
import 'package:events/src/features/events/calendar/domain/calendar_slot_math.dart';
import 'package:events/src/features/events/calendar/domain/workspace_timezone.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/event_slot_block.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/ghost_slot_block.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/time_axis.dart';
import 'package:events/src/features/events/calendar/presentation/widgets/day_view/venue_lane_header.dart';

class CalendarDayTimeline extends StatefulWidget {
  final bool isOwner;
  final int? singleVenueId;
  final double hourHeight;
  final int startHour;
  final int endHour;

  const CalendarDayTimeline({
    super.key,
    required this.isOwner,
    this.singleVenueId,
    this.hourHeight = 64.0,
    this.startHour = 0,
    this.endHour = 24,
  });

  @override
  State<CalendarDayTimeline> createState() => _CalendarDayTimelineState();
}

class _CalendarDayTimelineState extends State<CalendarDayTimeline> {
  late final ScrollController _verticalTimeController;
  late final ScrollController _verticalGridController;
  late final ScrollController _horizontalHeaderController;
  late final ScrollController _horizontalGridController;

  bool _isSyncingVertical = false;
  bool _isSyncingHorizontal = false;

  static const double _multiLaneWidth = 140.0;

  @override
  void initState() {
    super.initState();
    _verticalTimeController = ScrollController();
    _verticalGridController = ScrollController();
    _horizontalHeaderController = ScrollController();
    _horizontalGridController = ScrollController();

    _verticalTimeController.addListener(_syncVerticalFromTime);
    _verticalGridController.addListener(_syncVerticalFromGrid);
    _horizontalHeaderController.addListener(_syncHorizontalFromHeader);
    _horizontalGridController.addListener(_syncHorizontalFromGrid);

    // Initial scroll to 08:00 AM for convenience
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_verticalGridController.hasClients) {
        final initialOffset = (8 - widget.startHour) * widget.hourHeight;
        _verticalGridController.jumpTo(
          initialOffset.clamp(
            0.0,
            _verticalGridController.position.maxScrollExtent,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _verticalTimeController.removeListener(_syncVerticalFromTime);
    _verticalGridController.removeListener(_syncVerticalFromGrid);
    _horizontalHeaderController.removeListener(_syncHorizontalFromHeader);
    _horizontalGridController.removeListener(_syncHorizontalFromGrid);

    _verticalTimeController.dispose();
    _verticalGridController.dispose();
    _horizontalHeaderController.dispose();
    _horizontalGridController.dispose();
    super.dispose();
  }

  void _syncVerticalFromTime() {
    if (_isSyncingVertical) return;
    _isSyncingVertical = true;
    if (_verticalGridController.hasClients) {
      _verticalGridController.jumpTo(_verticalTimeController.offset);
    }
    _isSyncingVertical = false;
  }

  void _syncVerticalFromGrid() {
    if (_isSyncingVertical) return;
    _isSyncingVertical = true;
    if (_verticalTimeController.hasClients) {
      _verticalTimeController.jumpTo(_verticalGridController.offset);
    }
    _isSyncingVertical = false;
  }

  void _syncHorizontalFromHeader() {
    if (_isSyncingHorizontal) return;
    _isSyncingHorizontal = true;
    if (_horizontalGridController.hasClients) {
      _horizontalGridController.jumpTo(_horizontalHeaderController.offset);
    }
    _isSyncingHorizontal = false;
  }

  void _syncHorizontalFromGrid() {
    if (_isSyncingHorizontal) return;
    _isSyncingHorizontal = true;
    if (_horizontalHeaderController.hasClients) {
      _horizontalHeaderController.jumpTo(_horizontalGridController.offset);
    }
    _isSyncingHorizontal = false;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventsCalendarProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final dividerColor = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final totalHours = widget.endHour - widget.startHour;
    final gridHeight = totalHours * widget.hourHeight;

    // Filter venues
    List<LocalVenue> activeVenues = provider.venues;
    final effectiveVenueFilter =
        widget.singleVenueId ?? provider.selectedVenueId;
    if (effectiveVenueFilter != null) {
      activeVenues = activeVenues
          .where((v) => v.id == effectiveVenueFilter)
          .toList();
    }

    final isSingleVenue = activeVenues.length <= 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth =
            constraints.maxWidth - 52; // subtract time axis width
        final laneWidth = isSingleVenue
            ? availableWidth.clamp(140.0, double.infinity)
            : _multiLaneWidth;

        return Column(
          children: [
            // Top Row: Empty Corner (52px) + Sticky Venue Headers
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  Container(
                    width: 52,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF18191A)
                          : const Color(0xFFF0F2F5),
                      border: Border(
                        right: BorderSide(color: dividerColor, width: 1),
                        bottom: BorderSide(color: dividerColor, width: 1),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _horizontalHeaderController,
                      scrollDirection: Axis.horizontal,
                      physics: isSingleVenue
                          ? const NeverScrollableScrollPhysics()
                          : const ClampingScrollPhysics(),
                      child: VenueLaneHeader(
                        venues: activeVenues,
                        laneWidth: laneWidth,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body Row: Sticky Time Axis + Scrollable Lanes Grid
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sticky Vertical Time Axis
                  SizedBox(
                    width: 52,
                    child: SingleChildScrollView(
                      controller: _verticalTimeController,
                      physics: const ClampingScrollPhysics(),
                      child: TimeAxis(
                        hourHeight: widget.hourHeight,
                        startHour: widget.startHour,
                        endHour: widget.endHour,
                      ),
                    ),
                  ),

                  // 2D Scrollable Grid
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _horizontalGridController,
                      scrollDirection: Axis.horizontal,
                      physics: isSingleVenue
                          ? const NeverScrollableScrollPhysics()
                          : const ClampingScrollPhysics(),
                      child: SizedBox(
                        width: activeVenues.length * laneWidth,
                        height: constraints.maxHeight - 48,
                        child: SingleChildScrollView(
                          controller: _verticalGridController,
                          physics: const ClampingScrollPhysics(),
                          child: SizedBox(
                            width: activeVenues.length * laneWidth,
                            height: gridHeight,
                            child: Stack(
                              children: [
                                // Background Grid Lines (1-hour solids & 30-min subtle dashed)
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _TimelineGridPainter(
                                      hourHeight: widget.hourHeight,
                                      hoursCount: totalHours,
                                      dividerColor: dividerColor,
                                      venuesCount: activeVenues.length,
                                      laneWidth: laneWidth,
                                    ),
                                  ),
                                ),

                                // Venue Lanes
                                Row(
                                  children: activeVenues.map((venue) {
                                    return SizedBox(
                                      width: laneWidth,
                                      height: gridHeight,
                                      child: _buildVenueLane(
                                        context,
                                        provider,
                                        venue,
                                        laneWidth,
                                        gridHeight,
                                      ),
                                    );
                                  }).toList(),
                                ),

                                // Current Time Red Indicator Line (if today)
                                if (WorkspaceTimezone.isSameDay(
                                  provider.selectedDate,
                                  DateTime.now(),
                                ))
                                  _buildCurrentTimeLine(gridHeight),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildVenueLane(
    BuildContext context,
    EventsCalendarProvider provider,
    LocalVenue venue,
    double laneWidth,
    double gridHeight,
  ) {
    // Filter events for this venue on selected day
    final dayEvents = provider.eventsForSelectedDay
        .where((e) => e.effectiveVenueId == venue.id)
        .toList();

    // Generate slices
    final slices = <CalendarEventSlice>[];
    for (final ev in dayEvents) {
      final evSlices = WorkspaceTimezone.sliceEventByDays(ev);
      for (final s in evSlices) {
        if (WorkspaceTimezone.isSameDay(s.day, provider.selectedDate)) {
          slices.add(s);
        }
      }
    }

    // Calculate layout
    final layout = CalendarSlotMath.calculateLaneEventLayout(
      slices,
      hourHeight: widget.hourHeight,
      startHour: widget.startHour,
    );

    final activeSlot = provider.activeSlot;
    final hasGhostSlot = activeSlot != null && activeSlot.venueId == venue.id;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        if (!widget.isOwner) return;

        final localY = details.localPosition.dy;
        final snappedTime = CalendarSlotMath.offsetYToTime(
          localY,
          hourHeight: widget.hourHeight,
          startHour: widget.startHour,
          snapInterval: 15,
        );

        provider.selectSlot(
          venueId: venue.id,
          venueName: venue.name,
          date: provider.selectedDate,
          startTime: snappedTime,
          duration: const Duration(hours: 1),
        );
      },
      child: Stack(
        children: [
          // Event Blocks
          ...slices.map((slice) {
            final pos = layout[slice.event.id];
            if (pos == null) return const SizedBox.shrink();
            return EventSlotBlock(
              slice: slice,
              position: pos,
              laneWidth: laneWidth,
            );
          }),

          // Ghost Slot Block
          if (hasGhostSlot)
            GhostSlotBlock(
              slot: activeSlot,
              hourHeight: widget.hourHeight,
              startHour: widget.startHour,
              laneWidth: laneWidth,
              onDurationChanged: (dur) => provider.updateSlotDuration(dur),
              onClear: () => provider.clearSlot(),
            ),
        ],
      ),
    );
  }

  Widget _buildCurrentTimeLine(double gridHeight) {
    final now = DateTime.now();
    final nowTime = TimeOfDay(hour: now.hour, minute: now.minute);
    final top = CalendarSlotMath.timeToOffsetY(
      nowTime,
      hourHeight: widget.hourHeight,
      startHour: widget.startHour,
    );

    if (top < 0 || top > gridHeight) return const SizedBox.shrink();

    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
          ),
          Expanded(child: Container(height: 2, color: const Color(0xFFEF4444))),
        ],
      ),
    );
  }
}

class _TimelineGridPainter extends CustomPainter {
  final double hourHeight;
  final int hoursCount;
  final Color dividerColor;
  final int venuesCount;
  final double laneWidth;

  const _TimelineGridPainter({
    required this.hourHeight,
    required this.hoursCount,
    required this.dividerColor,
    required this.venuesCount,
    required this.laneWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintSolid = Paint()
      ..color = dividerColor
      ..strokeWidth = 1.0;

    final paintHalfHour = Paint()
      ..color = dividerColor.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;

    // Horizontal hour lines
    for (int i = 0; i <= hoursCount; i++) {
      final y = i * hourHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintSolid);

      // 30-min dashed/half-hour line
      if (i < hoursCount) {
        final halfY = y + (hourHeight / 2.0);
        canvas.drawLine(
          Offset(0, halfY),
          Offset(size.width, halfY),
          paintHalfHour,
        );
      }
    }

    // Vertical lane divider lines
    for (int j = 1; j <= venuesCount; j++) {
      final x = j * laneWidth;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paintSolid);
    }
  }

  @override
  bool shouldRepaint(covariant _TimelineGridPainter oldDelegate) {
    return oldDelegate.hourHeight != hourHeight ||
        oldDelegate.hoursCount != hoursCount ||
        oldDelegate.dividerColor != dividerColor ||
        oldDelegate.venuesCount != venuesCount ||
        oldDelegate.laneWidth != laneWidth;
  }
}
