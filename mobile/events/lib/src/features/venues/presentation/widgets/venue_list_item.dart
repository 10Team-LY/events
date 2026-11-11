import 'package:events/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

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
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onArchiveToggle;
  final VoidCallback onDelete;

  const VenueListItem({
    super.key,
    required this.venue,
    this.isSelected = false,
    required this.onTap,
    required this.onEdit,
    required this.onArchiveToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.accentVenue : borderCol,
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Leading Venue Icon
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (venue.hasLocation ? AppColors.accentVenue : Colors.grey)
                        .withValues(alpha: isDark ? 0.22 : 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.apartment_rounded,
                    color: venue.hasLocation ? AppColors.accentVenue : Colors.grey,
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
                                color: venue.isLive ? const Color(0xFF10B981) : const Color(0xFF34D399),
                                shape: BoxShape.circle,
                                boxShadow: venue.isLive
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF10B981).withValues(alpha: 0.6),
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
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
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
                          if (venue.capacity != null && venue.capacity! > 0) ...[
                            _buildMiniPill(
                              icon: Icons.groups_rounded,
                              label: '${venue.capacity}',
                              color: AppColors.accentEvent,
                              isDark: isDark,
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (venue.isLive) ...[
                            _buildMiniPill(
                              icon: Icons.radio_button_checked,
                              label: l10n.legendLive,
                              color: const Color(0xFF10B981),
                              isDark: isDark,
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (venue.eventsSummary.upcomingCount > 0) ...[
                            _buildMiniPill(
                              icon: Icons.event_available_rounded,
                              label: '${venue.eventsSummary.upcomingCount} ${l10n.legendUpcoming}',
                              color: const Color(0xFF10B981),
                              isDark: isDark,
                            ),
                          ] else if (venue.eventsCount > 0 && !venue.isLive) ...[
                            _buildMiniPill(
                              icon: Icons.event_rounded,
                              label: '${venue.eventsCount} ${l10n.eventsCountLabel}',
                              color: textSecondary,
                              isDark: isDark,
                            ),
                          ],
                          if (!venue.hasLocation) ...[
                            const SizedBox(width: 6),
                            _buildMiniPill(
                              icon: Icons.warning_amber_rounded,
                              label: l10n.noPinLabel,
                              color: const Color(0xFFE67E22),
                              isDark: isDark,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Trailing 3-Dots Popup Menu
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, size: 20, color: textSecondary),
                  tooltip: l10n.optionsTooltip,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                          const Icon(Icons.share_rounded, size: 18, color: AppColors.accentVenue),
                          const SizedBox(width: 10),
                          Text(l10n.shareDirections, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(l10n.editVenue, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'archive',
                      child: Row(
                        children: [
                          Icon(
                            venue.isActive ? Icons.archive_outlined : Icons.unarchive_outlined,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(venue.isActive ? l10n.archiveVenue : l10n.restoreVenue, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                          const SizedBox(width: 10),
                          Text(l10n.deleteBtn, style: const TextStyle(fontSize: 13, color: Colors.redAccent)),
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
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.10),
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
