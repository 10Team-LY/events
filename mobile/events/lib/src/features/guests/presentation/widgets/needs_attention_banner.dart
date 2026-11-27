import 'package:material_ui/material_ui.dart';
import 'package:events/l10n/app_localizations.dart';
import '../providers/guests_provider.dart';

class NeedsAttentionBanner extends StatefulWidget {
  final GuestsProvider provider;

  const NeedsAttentionBanner({super.key, required this.provider});

  @override
  State<NeedsAttentionBanner> createState() => _NeedsAttentionBannerState();
}

class _NeedsAttentionBannerState extends State<NeedsAttentionBanner> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final facets = widget.provider.facets;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final unassignedConfirmed = facets.unassignedConfirmed;
    final noReply3d = facets.noReply3d;
    final failedInvites = facets.failedInvites;
    final invalidPhone = facets.needsFixing;

    final totalIssues =
        unassignedConfirmed + noReply3d + failedInvites + invalidPhone;
    if (totalIssues == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C241B) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.needsAttentionTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD97706),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$totalIssues',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: const Color(0xFFD97706),
                  ),
                ],
              ),
            ),
          ),

          // Collapsible issues list
          if (_isExpanded) ...[
            const Divider(height: 1, color: Color(0xFFFDE68A)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  if (unassignedConfirmed > 0)
                    _buildIssueItem(
                      icon: Icons.table_restaurant_outlined,
                      text: l10n.unassignedConfirmedAlert(unassignedConfirmed),
                      onTap: () {
                        widget.provider.setTableFilter('unassigned');
                        widget.provider.setRsvpFilter('confirmed');
                      },
                    ),
                  if (noReply3d > 0)
                    _buildIssueItem(
                      icon: Icons.timer_outlined,
                      text: l10n.noReply3dAlert(noReply3d),
                      onTap: () {
                        widget.provider.setRsvpFilter('pending');
                      },
                    ),
                  if (failedInvites > 0)
                    _buildIssueItem(
                      icon: Icons.sms_failed_outlined,
                      text: l10n.failedInvitesAlert(failedInvites),
                      onTap: () {
                        widget.provider.setInviteStatusFilter('failed');
                      },
                    ),
                  if (invalidPhone > 0)
                    _buildIssueItem(
                      icon: Icons.phone_disabled_outlined,
                      text: l10n.invalidPhoneAlert(invalidPhone),
                      onTap: () {
                        widget.provider.setNeedsFixingFilter(true);
                      },
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIssueItem({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFFB45309)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: Color(0xFFB45309),
            ),
          ],
        ),
      ),
    );
  }
}
