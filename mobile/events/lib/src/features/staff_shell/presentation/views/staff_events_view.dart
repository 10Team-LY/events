import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../routing/app_router.dart';
import '../../../events/presentation/screens/event_details_screen.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../providers/staff_capabilities_provider.dart';

enum _StaffEventFilter { all, todayLive, upcoming, past }

class StaffEventsView extends StatefulWidget {
  final void Function(int tabIndex)? onNavigateTab;

  const StaffEventsView({super.key, this.onNavigateTab});

  @override
  State<StaffEventsView> createState() => _StaffEventsViewState();
}

class _StaffEventsViewState extends State<StaffEventsView> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  _StaffEventFilter _currentFilter = _StaffEventFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isTodayOrLive(LocalEvent e) {
    if (e.status.toLowerCase() == 'live') return true;
    final now = DateTime.now();
    return e.date.year == now.year &&
        e.date.month == now.month &&
        e.date.day == now.day;
  }

  bool _isUpcoming(LocalEvent e) {
    if (e.status.toLowerCase() == 'upcoming') {
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);
      return e.date.isAfter(startOfToday.add(const Duration(days: 1)));
    }
    return false;
  }

  bool _isPast(LocalEvent e) {
    final status = e.status.toLowerCase();
    if (status == 'finished' || status == 'cancelled') return true;
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);
    return e.date.isBefore(endOfToday) && status != 'live';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final db = context.watch<AppDatabase>();
    final capProvider = context.watch<StaffCapabilitiesProvider>();
    final isSupervisor = capProvider.isSupervisor();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(
          isRtl ? 'فعالياتي المسندة' : 'My Assigned Events',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        backgroundColor: colors.surface,
        elevation: 0,
        centerTitle: false,
        actions: [
          // Supervisor Add Event button
          if (capProvider.canCreateEvents)
            IconButton(
              icon: Icon(
                Icons.add_circle_outline_rounded,
                color: colors.accent,
                size: 24,
              ),
              tooltip: isRtl ? 'إنشاء فعالية جديدة' : 'Create New Event',
              onPressed: () {
                HapticFeedback.lightImpact();
                context.pushNewEvent();
              },
            ),
          // Notification Bell
          Consumer<NotificationsProvider>(
            builder: (context, notifProvider, _) {
              final unread = notifProvider.unreadCount;
              return IconButton(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.notifications_outlined,
                      size: 22,
                      color: colors.textPrimary,
                    ),
                    if (unread > 0)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFFE74C3C),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 15,
                            minHeight: 15,
                          ),
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                tooltip: isRtl ? 'الإشعارات' : 'Notifications',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  context.pushNotifications();
                },
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<LocalEvent>>(
        stream: db.watchEvents(),
        builder: (context, snapshot) {
          final allEvents = snapshot.data ?? [];
          final activeEventId = capProvider.getEffectiveActiveEventId(
            allEvents,
          );

          // Counts for filter chips
          final todayLiveCount = allEvents.where(_isTodayOrLive).length;
          final upcomingCount = allEvents.where(_isUpcoming).length;
          final pastCount = allEvents.where(_isPast).length;

          // Apply status filter
          var filtered = allEvents.where((e) {
            switch (_currentFilter) {
              case _StaffEventFilter.all:
                return true;
              case _StaffEventFilter.todayLive:
                return _isTodayOrLive(e);
              case _StaffEventFilter.upcoming:
                return _isUpcoming(e);
              case _StaffEventFilter.past:
                return _isPast(e);
            }
          }).toList();

          // Apply text search
          if (_searchQuery.trim().isNotEmpty) {
            final query = _searchQuery.trim().toLowerCase();
            filtered = filtered.where((e) {
              return e.title.toLowerCase().contains(query) ||
                  e.venueName.toLowerCase().contains(query) ||
                  e.venueAddress.toLowerCase().contains(query);
            }).toList();
          }

          return Column(
            children: [
              // Search & Filter header
              Container(
                color: colors.surface,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    AppTextField(
                      name: 'staff_event_search',
                      controller: _searchCtrl,
                      hintText: isRtl
                          ? 'ابحث باسم الفعالية أو الصالة أو الموقع...'
                          : 'Search by event, venue, or location...',
                      prefixIcon: Icons.search_rounded,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val ?? ''),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          AppFilterChip(
                            label:
                                '${isRtl ? "الكل" : "All"} (${allEvents.length})',
                            isSelected: _currentFilter == _StaffEventFilter.all,
                            onTap: () => setState(
                              () => _currentFilter = _StaffEventFilter.all,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label:
                                '${isRtl ? "اليوم ومباشر" : "Today & Live"} ($todayLiveCount)',
                            isSelected:
                                _currentFilter == _StaffEventFilter.todayLive,
                            onTap: () => setState(
                              () =>
                                  _currentFilter = _StaffEventFilter.todayLive,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label:
                                '${isRtl ? "القادمة" : "Upcoming"} ($upcomingCount)',
                            isSelected:
                                _currentFilter == _StaffEventFilter.upcoming,
                            onTap: () => setState(
                              () => _currentFilter = _StaffEventFilter.upcoming,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label:
                                '${isRtl ? "المنتهية" : "Past"} ($pastCount)',
                            isSelected:
                                _currentFilter == _StaffEventFilter.past,
                            onTap: () => setState(
                              () => _currentFilter = _StaffEventFilter.past,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Event List
              Expanded(
                child: AppPullToRefresh(
                  onRefresh: () async {
                    final sync = context.read<SyncService>();
                    await sync.syncDelta(source: 'staff_events_view');
                  },
                  child: filtered.isEmpty
                      ? AppEmptyState(
                          icon: Icons.event_busy_rounded,
                          title: isRtl
                              ? 'لا توجد فعاليات مطابقة'
                              : 'No matching events',
                          description: isRtl
                              ? 'لم يتم العثور على أي فعاليات مسندة تطابق بحثك الحالي.'
                              : 'No assigned events match your current search or filter.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final event = filtered[index];
                            final isActive = event.id == activeEventId;

                            return _buildEventCard(
                              context: context,
                              db: db,
                              event: event,
                              isActive: isActive,
                              isSupervisor: isSupervisor,
                              isRtl: isRtl,
                              colors: colors,
                              capProvider: capProvider,
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEventCard({
    required BuildContext context,
    required AppDatabase db,
    required LocalEvent event,
    required bool isActive,
    required bool isSupervisor,
    required bool isRtl,
    required AppColors colors,
    required StaffCapabilitiesProvider capProvider,
  }) {
    final status = event.status.toLowerCase();
    final isLive = status == 'live';
    final isFinished = status == 'finished';

    Color statusColor;
    String statusLabel;
    if (isLive) {
      statusColor = colors.statusLive;
      statusLabel = isRtl ? 'مباشر الآن' : 'Live Now';
    } else if (isFinished) {
      statusColor = colors.statusFinished;
      statusLabel = isRtl ? 'منتهية' : 'Finished';
    } else {
      statusColor = colors.statusUpcoming;
      statusLabel = isRtl ? 'قادمة' : 'Upcoming';
    }

    final locale = isRtl ? 'ar' : 'en';
    final dateStr = DateFormat('EEEE، d MMMM y', locale).format(event.date);
    final timeStr = DateFormat('hh:mm a', locale).format(event.date);

    final checkedIn = event.checkedInGuests;
    final total = event.totalGuests;
    final progress = total > 0 ? (checkedIn / total).clamp(0.0, 1.0) : 0.0;

    return ElevatedFieldCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Status badge & Active Event indicator
            Row(
              children: [
                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Active event badge
                if (isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 12,
                          color: colors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isRtl ? 'الفعالية النشطة' : 'Active Event',
                          style: TextStyle(
                            color: colors.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                const Spacer(),

                // Role badge for this event
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceSunken,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    capProvider.getRoleLabel(context, event.id),
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Row 2: Event Title
            Text(
              event.title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Row 3: Date & Time
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: colors.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$dateStr • $timeStr',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Row 4: Venue location
            if (event.venueName.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${event.venueName}${event.venueAddress.isNotEmpty ? " - ${event.venueAddress}" : ""}',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 12),

            // Row 5: Attendance Mini Progress Bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isRtl ? 'نسبة حضور الضيوف' : 'Guest Attendance',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '$checkedIn / $total ${isRtl ? "حاضر" : "Checked-in"}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: colors.surfaceSunken,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress > 0.8 ? colors.success : colors.accent,
                    ),
                    minHeight: 5,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(color: colors.divider, height: 1),
            const SizedBox(height: 12),

            // Row 6: Action Buttons
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                // Set as Active Button (if not already active)
                if (!isActive)
                  AppButton(
                    label: isRtl ? 'تفعيل كالفعالية الرئيسية' : 'Set Active',
                    variant: AppButtonVariant.secondary,
                    isFullWidth: false,
                    height: 38.0,
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      capProvider.setActiveEventId(event.id);
                      AppToast.success(
                        context,
                        isRtl
                            ? 'تم تحديد "${event.title}" كفعالية نشطة'
                            : 'Set "${event.title}" as active event',
                      );
                    },
                  ),

                // View Guests Button
                AppButton(
                  label: isRtl ? 'قائمة الضيوف' : 'Guests',
                  variant: AppButtonVariant.secondary,
                  isFullWidth: false,
                  height: 38.0,
                  icon: Icons.people_outline_rounded,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    capProvider.setActiveEventId(event.id);
                    widget.onNavigateTab?.call(3); // Navigate to Guests tab
                  },
                ),

                // Scan Tickets Button
                if (capProvider.can('scan_tickets', event.id))
                  AppButton(
                    label: isRtl ? 'المسح' : 'Scan',
                    variant: AppButtonVariant.primary,
                    isFullWidth: false,
                    height: 38.0,
                    icon: Icons.qr_code_scanner_rounded,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      capProvider.setActiveEventId(event.id);
                      widget.onNavigateTab?.call(2); // Navigate to Scan tab
                    },
                  ),

                // Supervisor Full Event Details
                if (isSupervisor)
                  AppButton(
                    label: isRtl ? 'التفاصيل' : 'Details',
                    variant: AppButtonVariant.secondary,
                    isFullWidth: false,
                    height: 38.0,
                    icon: Icons.settings_outlined,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      EventDetailsScreen.push(context, eventId: event.id);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
