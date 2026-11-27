import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../data/models/staff_member_model.dart';
import '../providers/staff_provider.dart';
import 'staff_form_sheet.dart';

/// A reusable modal sheet for selecting one or multiple gate staff members.
/// Designed for use in Event Details, Task assignments, and shifts.
class StaffPickerSheet extends StatefulWidget {
  final bool isMultiSelect;
  final Set<int> initialSelectedIds;
  final int? eventId;
  final String? title;
  final String? confirmLabel;

  const StaffPickerSheet({
    super.key,
    this.isMultiSelect = true,
    this.initialSelectedIds = const {},
    this.eventId,
    this.title,
    this.confirmLabel,
  });

  /// Displays the picker in single-select mode and returns the selected staff member.
  static Future<StaffMemberModel?> showSingle(
    BuildContext context, {
    int? initialSelectedId,
    int? eventId,
    String? title,
  }) async {
    final result = await showModalBottomSheet<List<StaffMemberModel>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StaffPickerSheet(
        isMultiSelect: false,
        initialSelectedIds: initialSelectedId != null
            ? {initialSelectedId}
            : const {},
        eventId: eventId,
        title: title,
      ),
    );
    return result != null && result.isNotEmpty ? result.first : null;
  }

  /// Displays the picker in multi-select mode and returns the list of selected staff members.
  static Future<List<StaffMemberModel>?> showMulti(
    BuildContext context, {
    Set<int> initialSelectedIds = const {},
    int? eventId,
    String? title,
    String? confirmLabel,
  }) {
    return showModalBottomSheet<List<StaffMemberModel>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StaffPickerSheet(
        isMultiSelect: true,
        initialSelectedIds: initialSelectedIds,
        eventId: eventId,
        title: title,
        confirmLabel: confirmLabel,
      ),
    );
  }

  @override
  State<StaffPickerSheet> createState() => _StaffPickerSheetState();
}

class _StaffPickerSheetState extends State<StaffPickerSheet> {
  late final Set<int> _selectedIds;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = Set<int>.from(widget.initialSelectedIds);
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.trim());
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<StaffProvider>();
      if (prov.allStaff.isEmpty) {
        prov.loadStaff(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSelection(StaffMemberModel staff) {
    setState(() {
      if (widget.isMultiSelect) {
        if (_selectedIds.contains(staff.id)) {
          _selectedIds.remove(staff.id);
        } else {
          _selectedIds.add(staff.id);
        }
      } else {
        _selectedIds.clear();
        _selectedIds.add(staff.id);
      }
    });
  }

  void _onConfirm(List<StaffMemberModel> allStaff) {
    final selectedStaff = allStaff
        .where((s) => _selectedIds.contains(s.id))
        .toList();
    Navigator.of(context).pop(selectedStaff);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final staffProv = context.watch<StaffProvider>();

    final sheetBg = colors.surface;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;
    final dividerColor = colors.border;

    // Active staff only (invited or active, not disabled)
    final activeStaff = staffProv.allStaff
        .where((s) => s.isActive && !s.isDisabled)
        .toList();

    // Filter by search query
    final displayStaff = activeStaff.where((staff) {
      if (_searchQuery.isEmpty) return true;
      final normQuery = normalizeArabicText(_searchQuery);
      final normName = normalizeArabicText(staff.fullName);
      final cleanQuery = _searchQuery.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
      final normPhone = staff.phoneNumber.replaceAll(
        RegExp(r'[\s\-\(\)\+]'),
        '',
      );

      return normName.contains(normQuery) ||
          normPhone.contains(cleanQuery) ||
          staff.email.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final defaultTitle = widget.isMultiSelect
        ? (l10n?.assignStaff ?? 'Assign Staff')
        : (l10n?.selectStaff ?? 'Select Staff');

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          bottom: keyboardInset == 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            widget.title ?? defaultTitle,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          if (widget.isMultiSelect &&
                              _selectedIds.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accentContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_selectedIds.length}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: colors.accent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: TextField(
                  controller: _searchCtrl,
                  style: TextStyle(color: textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText:
                        l10n?.searchStaffHint ??
                        'Search staff by name or phone...',
                    hintStyle: TextStyle(color: textSecondary, fontSize: 14),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: textSecondary,
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () => _searchCtrl.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: colors.surfaceSunken,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 6),
              Divider(height: 1, color: dividerColor),

              // Staff List or Empty State
              Expanded(
                child: staffProv.isLoading && activeStaff.isEmpty
                    ? Center(
                        child: CircularProgressIndicator(color: colors.accent),
                      )
                    : activeStaff.isEmpty
                    ? AppEmptyState(
                        icon: Icons.people_outline_rounded,
                        title: l10n?.noStaffYet ?? 'No Staff Members Yet',
                        description:
                            l10n?.noActiveStaffToAssign ??
                            'Add your first gate staff member to assign them to events.',
                        actionLabel: '+ ${l10n?.addStaff ?? 'Add Staff'}',
                        onAction: () async {
                          await StaffFormSheet.show(context);
                          staffProv.loadStaff();
                        },
                      )
                    : displayStaff.isEmpty
                    ? Center(
                        child: Text(
                          l10n?.staffPickerEmpty ?? 'No matching staff found',
                          style: TextStyle(color: textSecondary, fontSize: 14),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        itemCount: displayStaff.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final staff = displayStaff[index];
                          final isSelected = _selectedIds.contains(staff.id);

                          return InkWell(
                            onTap: () => _toggleSelection(staff),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colors.accentContainer
                                    : colors.surfaceRaised,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? colors.accent
                                      : colors.border,
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Initials Avatar
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: isSelected
                                        ? colors.accent
                                        : colors.surfaceSunken,
                                    child: Text(
                                      staff.initials,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? colors.textOnAccent
                                            : textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Name & Phone
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          staff.fullName,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          staff.phoneNumber,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Selection Indicator
                                  if (widget.isMultiSelect)
                                    Checkbox(
                                      value: isSelected,
                                      activeColor: colors.accent,
                                      checkColor: colors.textOnAccent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      onChanged: (_) => _toggleSelection(staff),
                                    )
                                  else
                                    Icon(
                                      isSelected
                                          ? Icons.check_circle_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
                                      color: isSelected
                                          ? colors.accent
                                          : colors.textDisabled,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Confirm Bottom Action
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: AppButton(
                  label:
                      widget.confirmLabel ??
                      (widget.isMultiSelect
                          ? (l10n?.confirmSelectionCount(_selectedIds.length) ??
                                'Confirm (${_selectedIds.length})')
                          : (l10n?.selectStaff ?? 'Select Staff')),
                  onPressed: () => _onConfirm(staffProv.allStaff),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
