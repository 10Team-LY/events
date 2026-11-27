import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/data/models/venue_model.dart';
import 'venue_share_sheet.dart';

/// Compact, modern venue list item card optimized for bottom-sheet lists.
/// - Short vertical footprint (~72px)
/// - Information-dense: Name, address, capacity, event count, status
/// - Clean trailing 3-dots popup menu for actions (Share, Edit, Archive, Delete)
/// - Highlighted border on map pin selection
class VenueListItem extends StatelessWidget {
  final VenueModel venue;
  final bool isSelected;
  final bool isMultiSelectMode;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onEdit;
  final VoidCallback onArchiveToggle;
  final VoidCallback onDelete;

  const VenueListItem({
    super.key,
    required this.venue,
    this.isSelected = false,
    this.isMultiSelectMode = false,
    required this.onTap,
    this.onLongPress,
    required this.onEdit,
    required this.onArchiveToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final cardBg = colors.surface;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;
    final borderCol = colors.border;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? colors.venueAccent : borderCol,
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.scrim.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Leading Venue Icon or Checkbox
                if (isMultiSelectMode)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Checkbox(
                      value: isSelected,
                      activeColor: colors.venueAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (_) => onTap(),
                    ),
                  )
                else
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color:
                          (venue.hasLocation
                                  ? colors.venueAccent
                                  : colors.textDisabled)
                              .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.apartment_rounded,
                      color: venue.hasLocation
                          ? colors.venueAccent
                          : colors.textDisabled,
                      size: 20,
                    ),
                  ),
                const SizedBox(width: 10),

                // Center Content Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Name & Status Chip
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              venue.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (venue.hasEvents) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: venue.isLive
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFF34D399),
                                shape: BoxShape.circle,
                                boxShadow: venue.isLive
                                    ? [
                                        BoxShadow(
                                          color: const Color(
                                            0xFF10B981,
                                          ).withValues(alpha: 0.6),
                                          blurRadius: 4,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ],
                          if (!venue.isActive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                l10n.legendArchived.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),

                      // City • Address
                      Text(
                        [
                          if (venue.city.isNotEmpty) venue.city,
                          if (venue.address.isNotEmpty) venue.address,
                        ].join(' • '),
                        style: TextStyle(fontSize: 11.5, color: textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),

                      // Metric Pills Row
                      Row(
                        children: [
                          if (venue.capacity != null &&
                              venue.capacity! > 0) ...[
                            _buildMiniPill(
                              icon: Icons.groups_rounded,
                              label: '${venue.capacity}',
                              color: colors.accent,
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (venue.isLive) ...[
                            _buildMiniPill(
                              icon: Icons.radio_button_checked,
                              label: l10n.legendLive,
                              color: colors.statusLive,
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (venue.eventsSummary.upcomingCount > 0) ...[
                            _buildMiniPill(
                              icon: Icons.event_available_rounded,
                              label:
                                  '${venue.eventsSummary.upcomingCount} ${l10n.legendUpcoming}',
                              color: colors.statusUpcoming,
                            ),
                          ] else if (venue.eventsCount > 0 &&
                              !venue.isLive) ...[
                            _buildMiniPill(
                              icon: Icons.event_rounded,
                              label:
                                  '${venue.eventsCount} ${l10n.eventsCountLabel}',
                              color: textSecondary,
                            ),
                          ],
                          if (!venue.hasLocation) ...[
                            const SizedBox(width: 6),
                            _buildMiniPill(
                              icon: Icons.warning_amber_rounded,
                              label: l10n.noPinLabel,
                              color: colors.warning,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Trailing 3-Dots Popup Menu (hidden during multi-select)
                if (!isMultiSelectMode)
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: textSecondary,
                    ),
                    tooltip: l10n.optionsTooltip,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (val) {
                      switch (val) {
                        case 'share':
                          VenueShareSheet.show(context, venue);
                          break;
                        case 'edit':
                          onEdit();
                          break;
                        case 'archive':
                          onArchiveToggle();
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'share',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.share_rounded,
                              size: 18,
                              color: AppColors.accentVenue,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              l10n.shareDirections,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18),
                            const SizedBox(width: 10),
                            Text(
                              l10n.editVenue,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'archive',
                        child: Row(
                          children: [
                            Icon(
                              venue.isActive
                                  ? Icons.archive_outlined
                                  : Icons.unarchive_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              venue.isActive
                                  ? l10n.archiveVenue
                                  : l10n.restoreVenue,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: Colors.redAccent,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              l10n.deleteBtn,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
