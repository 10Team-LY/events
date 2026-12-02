import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/countdown_formatter.dart';
import '../../../../core/widgets/app_stacked_bar.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../home/data/models/event_summary_model.dart';

enum EventCardAction { edit, duplicate, addGuests, cancel, delete }

class EventCard extends StatelessWidget {
  final EventSummaryModel event;
  final bool isOwner;
  final VoidCallback? onTap;
  final void Function(EventCardAction action)? onAction;

  const EventCard({
    super.key,
    required this.event,
    this.isOwner = true,
    this.onTap,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final cardBg = colors.surface;
    final cardBorder = colors.border;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;

    final statusConfig = _getStatusConfig(event.status, l10n);
    final countdownText = EventCountdownFormatter.format(
      date: event.date,
      endsAt: event.endsAt,
      status: event.status,
      isArabic: isArabic,
    );

    final dateFormatted =
        '${event.date.year}-${event.date.month.toString().padLeft(2, '0')}-${event.date.day.toString().padLeft(2, '0')} · ${event.date.hour.toString().padLeft(2, '0')}:${event.date.minute.toString().padLeft(2, '0')}';

    final venueDisplay = event.venueName.isNotEmpty
        ? (event.venue?.city.isNotEmpty == true
              ? '${event.venueName} · ${event.venue!.city}'
              : event.venueName)
        : (isArabic ? 'الموقع غير محدد' : 'Venue TBD');

    final passEntered = event.passSummary?.enteredCount ?? 0;
    final passQuota = event.passSummary?.totalQuota;
    final guestsText = event.isEventPassMode
        ? '${l10n.checkedInKpi}: $passEntered / ${passQuota ?? '∞'}'
        : (event.expectedGuests > 0
              ? l10n.expectedGuestsFormat(
                  event.totalInvitedPeople,
                  event.expectedGuests,
                )
              : l10n.guestsSimpleCount(event.totalInvitedPeople));

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ElevatedFieldCard(
        backgroundColor: cardBg,
        borderRadius: 16,
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder, width: 1.0),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Title + Status Pill + Overflow Menu
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusConfig.color.withValues(
                          alpha: isDark ? 0.2 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusConfig.color.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        statusConfig.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusConfig.color,
                        ),
                      ),
                    ),
                  ),
                  if (isOwner && onAction != null) ...[
                    const SizedBox(width: 4),
                    _buildOverflowMenu(context, l10n, textSecondary),
                  ],
                ],
              ),

              const SizedBox(height: 8),

              // Countdown Line
              if (countdownText.isNotEmpty) ...[
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: statusConfig.color,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        countdownText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusConfig.color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              // Decline Alert Badge for Organizers
              Consumer<AppDatabase?>(
                builder: (context, db, _) {
                  if (db == null) return const SizedBox.shrink();
                  return StreamBuilder<int>(
                    stream: db.watchDeclinedStaffCount(event.id),
                    builder: (context, snapshot) {
                      final count = snapshot.data ?? 0;
                      if (count == 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFE74C3C,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(
                                0xFFE74C3C,
                              ).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.person_off_rounded,
                                size: 13,
                                color: Color(0xFFE74C3C),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isArabic
                                    ? '$count موظف اعتذر عن الحضور'
                                    : '$count staff declined',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE74C3C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

              // Date & Venue Wrap
              LayoutBuilder(
                builder: (context, constraints) => Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              dateFormatted,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              venueDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),

              // Guests / Pass Headcount Line
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          event.isEventPassMode
                              ? Icons.qr_code_2_rounded
                              : Icons.people_alt_outlined,
                          size: 15,
                          color: textPrimary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            guestsText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!event.isEventPassMode &&
                      event.detailsChangedAfterInvite)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.warning.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        l10n.guestsNeedUpdate,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: colors.warning,
                        ),
                      ),
                    ),
                ],
              ),

              if (event.isEventPassMode &&
                  passQuota != null &&
                  passQuota > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (passEntered / passQuota).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: colors.border.withValues(alpha: 0.4),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      passEntered > passQuota ? colors.danger : colors.accent,
                    ),
                  ),
                ),
              ] else if (!event.isEventPassMode &&
                  event.totalInvitedPeople > 0) ...[
                // Sent / Accepted / Declined / No reply summary row + stacked RSVP bar
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${l10n.statSent}: ${event.guestSummary.sent}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.info,
                      ),
                    ),
                    Text(
                      '${l10n.rsvpAcceptedLabel}: ${event.guestSummary.confirmed}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.success,
                      ),
                    ),
                    Text(
                      '${l10n.rsvpDeclinedLabel}: ${event.guestSummary.declined}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.danger,
                      ),
                    ),
                    Text(
                      '${l10n.rsvpNoReplyLabel}: ${event.guestSummary.pending}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AppStackedBar(
                  confirmed: event.guestSummary.confirmed,
                  declined: event.guestSummary.declined,
                  pending: event.guestSummary.pending,
                  height: 6,
                  showLegend: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverflowMenu(
    BuildContext context,
    AppLocalizations l10n,
    Color iconColor,
  ) {
    return PopupMenuButton<EventCardAction>(
      icon: Icon(Icons.more_vert_rounded, size: 20, color: iconColor),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 150),
      onSelected: onAction,
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: EventCardAction.edit,
          child: Row(
            children: [
              const Icon(Icons.edit_outlined, size: 18),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  l10n.editEventAction,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: EventCardAction.duplicate,
          child: Row(
            children: [
              const Icon(Icons.copy_rounded, size: 18),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  l10n.duplicateEventAction,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        if (!event.isEventPassMode)
          PopupMenuItem(
            value: EventCardAction.addGuests,
            child: Row(
              children: [
                const Icon(Icons.person_add_alt_1_outlined, size: 18),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    l10n.addGuestsAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        const PopupMenuDivider(),
        if (event.guestCount > 0 && !event.isCancelled)
          PopupMenuItem(
            value: EventCardAction.cancel,
            child: Row(
              children: [
                const Icon(
                  Icons.cancel_outlined,
                  size: 18,
                  color: Color(0xFFEF4444),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    l10n.cancelEventAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFEF4444)),
                  ),
                ),
              ],
            ),
          )
        else if (event.guestCount == 0)
          PopupMenuItem(
            value: EventCardAction.delete,
            child: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: Color(0xFFEF4444),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    l10n.deleteEventAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFEF4444)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  _StatusConfig _getStatusConfig(String status, AppLocalizations l10n) {
    switch (status.toLowerCase()) {
      case 'live':
        return _StatusConfig(const Color(0xFF10B981), l10n.statusLive);
      case 'upcoming':
        return _StatusConfig(const Color(0xFF8B6BF7), l10n.statusUpcoming);
      case 'draft':
        return _StatusConfig(
          const Color(0xFFF59E0B),
          'Draft · Step ${event.wizardStep} of 5',
        );
      case 'finished':
        return _StatusConfig(const Color(0xFF64748B), l10n.statusFinished);
      case 'cancelled':
        return _StatusConfig(const Color(0xFFEF4444), l10n.statusCancelled);
      default:
        return _StatusConfig(const Color(0xFF8B6BF7), status.toUpperCase());
    }
  }
}

class _StatusConfig {
  final Color color;
  final String label;
  const _StatusConfig(this.color, this.label);
}
