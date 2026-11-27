import 'package:material_ui/material_ui.dart';
import '../../../../core/widgets/app_button.dart';
import 'package:events/l10n/app_localizations.dart';
import '../providers/guests_provider.dart';

class GuestFiltersSheet extends StatefulWidget {
  final GuestsProvider provider;

  const GuestFiltersSheet({super.key, required this.provider});

  static Future<void> show(
    BuildContext context, {
    required GuestsProvider provider,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GuestFiltersSheet(provider: provider),
    );
  }

  @override
  State<GuestFiltersSheet> createState() => _GuestFiltersSheetState();
}

class _GuestFiltersSheetState extends State<GuestFiltersSheet> {
  late String _rsvp;
  late String? _inviteStatus;
  late String? _table;
  late bool? _hasCompanions;
  late bool? _isCheckedIn;
  late bool? _needsFixing;
  late String? _ordering;

  @override
  void initState() {
    super.initState();
    final p = widget.provider;
    _rsvp = p.rsvpFilter;
    _inviteStatus = p.inviteStatusFilter;
    _table = p.tableFilter;
    _hasCompanions = p.hasCompanionsFilter;
    _isCheckedIn = p.isCheckedInFilter;
    _needsFixing = p.needsFixingFilter;
    _ordering = p.ordering;
  }

  void _reset() {
    setState(() {
      _rsvp = 'all';
      _inviteStatus = null;
      _table = null;
      _hasCompanions = null;
      _isCheckedIn = null;
      _needsFixing = null;
      _ordering = null;
    });
  }

  void _apply() {
    final p = widget.provider;
    p.setRsvpFilter(_rsvp);
    p.setInviteStatusFilter(_inviteStatus);
    p.setTableFilter(_table);
    p.setHasCompanionsFilter(_hasCompanions);
    p.setIsCheckedInFilter(_isCheckedIn);
    p.setNeedsFixingFilter(_needsFixing);
    p.setOrdering(_ordering);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final border = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Text(
                  l10n.filtersTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _reset,
                  child: Text(
                    l10n.resetFiltersBtn,
                    style: const TextStyle(
                      color: Color(0xFF8B6BF7),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  color: textSecondary,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // RSVP Status
                  _buildSectionTitle(l10n.rsvpStatusLabel, textPrimary),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        l10n.filterAll,
                        _rsvp == 'all',
                        () => setState(() => _rsvp = 'all'),
                      ),
                      _buildChip(
                        l10n.filterAccepted,
                        _rsvp == 'confirmed',
                        () => setState(() => _rsvp = 'confirmed'),
                      ),
                      _buildChip(
                        l10n.filterDeclined,
                        _rsvp == 'declined',
                        () => setState(() => _rsvp = 'declined'),
                      ),
                      _buildChip(
                        l10n.filterNoReply,
                        _rsvp == 'pending',
                        () => setState(() => _rsvp = 'pending'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Table Assignment
                  _buildSectionTitle(l10n.tableFilterLabel, textPrimary),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        l10n.allTables,
                        _table == null,
                        () => setState(() => _table = null),
                      ),
                      _buildChip(
                        l10n.assignedOnly,
                        _table == 'assigned',
                        () => setState(() => _table = 'assigned'),
                      ),
                      _buildChip(
                        l10n.unassignedOnly,
                        _table == 'unassigned',
                        () => setState(() => _table = 'unassigned'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Companions
                  _buildSectionTitle(l10n.companionsFilterLabel, textPrimary),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        l10n.filterAll,
                        _hasCompanions == null,
                        () => setState(() => _hasCompanions = null),
                      ),
                      _buildChip(
                        l10n.withCompanions,
                        _hasCompanions == true,
                        () => setState(() => _hasCompanions = true),
                      ),
                      _buildChip(
                        l10n.withoutCompanions,
                        _hasCompanions == false,
                        () => setState(() => _hasCompanions = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Check-in status
                  _buildSectionTitle(l10n.checkInStatusLabel, textPrimary),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        l10n.filterAll,
                        _isCheckedIn == null,
                        () => setState(() => _isCheckedIn = null),
                      ),
                      _buildChip(
                        l10n.checkedInOnly,
                        _isCheckedIn == true,
                        () => setState(() => _isCheckedIn = true),
                      ),
                      _buildChip(
                        l10n.notCheckedInOnly,
                        _isCheckedIn == false,
                        () => setState(() => _isCheckedIn = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Issues
                  _buildSectionTitle(l10n.issuesLabel, textPrimary),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        l10n.filterAll,
                        _needsFixing == null,
                        () => setState(() => _needsFixing = null),
                      ),
                      _buildChip(
                        l10n.invalidPhoneAlert(0).split(' ')[1],
                        _needsFixing == true,
                        () => setState(() => _needsFixing = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Sort Order
                  _buildSectionTitle(l10n.sortOrderLabel, textPrimary),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildChip(
                        l10n.sortNewest,
                        _ordering == null || _ordering == '-created_at',
                        () => setState(() => _ordering = '-created_at'),
                      ),
                      _buildChip(
                        l10n.sortOldest,
                        _ordering == 'created_at',
                        () => setState(() => _ordering = 'created_at'),
                      ),
                      _buildChip(
                        l10n.sortNameAsc,
                        _ordering == 'name',
                        () => setState(() => _ordering = 'name'),
                      ),
                      _buildChip(
                        l10n.sortNameDesc,
                        _ordering == '-name',
                        () => setState(() => _ordering = '-name'),
                      ),
                      _buildChip(
                        l10n.sortTableNumber,
                        _ordering == 'table__table_number',
                        () => setState(() => _ordering = 'table__table_number'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: AppButton(label: l10n.applyFiltersBtn, onPressed: _apply),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, Color textPrimary) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: textPrimary,
      ),
    );
  }

  Widget _buildChip(String label, bool isSelected, VoidCallback onTap) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFF8B6BF7).withValues(alpha: 0.2),
      checkmarkColor: const Color(0xFF8B6BF7),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? const Color(0xFF8B6BF7) : null,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected
              ? const Color(0xFF8B6BF7)
              : Colors.grey.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
