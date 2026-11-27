import 'package:material_ui/material_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import '../providers/guests_provider.dart';

class GuestFilterBar extends StatelessWidget {
  final GuestsProvider provider;
  final VoidCallback? onOpenFilterSheet;

  const GuestFilterBar({
    super.key,
    required this.provider,
    this.onOpenFilterSheet,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final facets = provider.facets;
    final peopleTotals = provider.peopleTotals;

    return Container(
      color: cardBg,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // People Totals Strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Row(
              children: [
                Icon(Icons.groups_rounded, size: 16, color: textSecondary),
                const SizedBox(width: 6),
                Text(
                  l10n.peopleTotalsSummary(
                    peopleTotals.totalInvited,
                    peopleTotals.confirmedTotal,
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const Spacer(),
                if (onOpenFilterSheet != null)
                  InkWell(
                    onTap: onOpenFilterSheet,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 16,
                            color: provider.hasActiveCustomFilters
                                ? const Color(0xFF8B6BF7)
                                : textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.filtersTitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: provider.hasActiveCustomFilters
                                  ? const Color(0xFF8B6BF7)
                                  : textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Horizontal Status Chips with Counts
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildStatusChip(
                  key: 'all',
                  label: l10n.filterAll,
                  count: facets.all,
                  activeFilter: provider.rsvpFilter,
                  cardBorder: cardBorder,
                  textSecondary: textSecondary,
                  onTap: () => provider.setRsvpFilter('all'),
                ),
                const SizedBox(width: 8),
                _buildStatusChip(
                  key: 'confirmed',
                  label: l10n.filterAccepted,
                  count: facets.accepted,
                  activeFilter: provider.rsvpFilter,
                  cardBorder: cardBorder,
                  textSecondary: textSecondary,
                  onTap: () => provider.setRsvpFilter('confirmed'),
                ),
                const SizedBox(width: 8),
                _buildStatusChip(
                  key: 'declined',
                  label: l10n.filterDeclined,
                  count: facets.declined,
                  activeFilter: provider.rsvpFilter,
                  cardBorder: cardBorder,
                  textSecondary: textSecondary,
                  onTap: () => provider.setRsvpFilter('declined'),
                ),
                const SizedBox(width: 8),
                _buildStatusChip(
                  key: 'pending',
                  label: l10n.filterNoReply,
                  count: facets.pending,
                  activeFilter: provider.rsvpFilter,
                  cardBorder: cardBorder,
                  textSecondary: textSecondary,
                  onTap: () => provider.setRsvpFilter('pending'),
                ),
                const SizedBox(width: 8),
                _buildStatusChip(
                  key: 'checked_in',
                  label: l10n.filterCheckedIn,
                  count: facets.checkedIn,
                  activeFilter: provider.isCheckedInFilter == true
                      ? 'checked_in'
                      : '',
                  cardBorder: cardBorder,
                  textSecondary: textSecondary,
                  onTap: () {
                    if (provider.isCheckedInFilter == true) {
                      provider.setIsCheckedInFilter(null);
                    } else {
                      provider.setIsCheckedInFilter(true);
                    }
                  },
                ),
              ],
            ),
          ),

          // Active Filters Tags Strip (if any custom filter is active)
          if (provider.hasActiveCustomFilters) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  InkWell(
                    onTap: provider.clearAllFilters,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.close_rounded,
                            size: 12,
                            color: Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.resetFiltersBtn,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (provider.tableFilter != null) ...[
                    const SizedBox(width: 6),
                    _buildActiveFilterTag(
                      label: provider.tableFilter == 'unassigned'
                          ? l10n.unassignedOnly
                          : '${l10n.tableFilterLabel}: ${provider.tableFilter}',
                      onRemove: () => provider.setTableFilter(null),
                    ),
                  ],
                  if (provider.inviteStatusFilter != null) ...[
                    const SizedBox(width: 6),
                    _buildActiveFilterTag(
                      label:
                          '${l10n.inviteStatusLabel}: ${provider.inviteStatusFilter}',
                      onRemove: () => provider.setInviteStatusFilter(null),
                    ),
                  ],
                  if (provider.needsFixingFilter == true) ...[
                    const SizedBox(width: 6),
                    _buildActiveFilterTag(
                      label: l10n.issuesLabel,
                      onRemove: () => provider.setNeedsFixingFilter(null),
                    ),
                  ],
                  if (provider.hasCompanionsFilter != null) ...[
                    const SizedBox(width: 6),
                    _buildActiveFilterTag(
                      label: provider.hasCompanionsFilter == true
                          ? l10n.withCompanions
                          : l10n.withoutCompanions,
                      onRemove: () => provider.setHasCompanionsFilter(null),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusChip({
    required String key,
    required String label,
    required int count,
    required String activeFilter,
    required Color cardBorder,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    final isSelected = activeFilter == key;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF8B6BF7)
              : cardBorder.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF8B6BF7) : cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : textSecondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilterTag({
    required String label,
    required VoidCallback onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF8B6BF7).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF8B6BF7).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF8B6BF7),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 12,
              color: Color(0xFF8B6BF7),
            ),
          ),
        ],
      ),
    );
  }
}
