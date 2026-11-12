import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/role_gate.dart';
import '../../data/models/staff_member_model.dart';
import '../providers/staff_provider.dart';
import 'staff_details_screen.dart';
import 'staff_form_screen.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  static Future<void> push(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const StaffListScreen()),
    );
  }

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _isFabExtended = true;
  bool _isSearchOpen = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _searchCtrl.addListener(() {
      context.read<StaffProvider>().setSearchQuery(_searchCtrl.text);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StaffProvider>().loadStaff();
    });
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.userScrollDirection == ScrollDirection.reverse) {
      if (_isFabExtended) setState(() => _isFabExtended = false);
    } else if (_scrollCtrl.position.userScrollDirection == ScrollDirection.forward) {
      if (!_isFabExtended) setState(() => _isFabExtended = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final staffProv = context.watch<StaffProvider>();

    final scaffoldBg = colors.background;
    final cardBg = colors.surface;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;

    final fabBottom = MediaQuery.of(context).padding.bottom + 20.0;

    return RoleGate(
      requireOwner: true,
      fallback: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(l10n?.navStaff ?? 'Staff Management'),
          backgroundColor: cardBg,
        ),
        body: Center(
          child: Text(
            l10n?.staffAccessRestricted ?? 'Access restricted to organizers and workspace owners.',
            style: TextStyle(color: textSecondary),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(
            l10n?.navStaff ?? 'Staff Management',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          backgroundColor: cardBg,
          foregroundColor: textPrimary,
          elevation: 0,
          actions: [
            IconButton(
              icon: Icon(_isSearchOpen ? Icons.close_rounded : Icons.search_rounded),
              tooltip: l10n?.searchStaffHint ?? 'Search',
              onPressed: () {
                setState(() {
                  _isSearchOpen = !_isSearchOpen;
                  if (!_isSearchOpen) {
                    _searchCtrl.clear();
                    staffProv.setSearchQuery('');
                  }
                });
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(_isSearchOpen ? 104 : 52),
            child: Column(
              children: [
                // Collapsible Search Field
                if (_isSearchOpen)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      style: TextStyle(color: textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: l10n?.searchStaffHint ?? 'Search staff by name or phone...',
                        hintStyle: TextStyle(color: textSecondary, fontSize: 14),
                        prefixIcon: Icon(Icons.search_rounded, color: textSecondary, size: 20),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => _searchCtrl.clear(),
                              )
                            : null,
                        filled: true,
                        fillColor: colors.surfaceRaised,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.accent, width: 1.5),
                        ),
                      ),
                    ),
                  ),

                // YouTube-Style Filter Bar
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppFilterBar(
                    children: [
                      AppFilterChip(
                        label: l10n?.allFilter ?? 'All',
                        count: staffProv.totalCount,
                        isSelected: staffProv.currentFilter == StaffFilter.all,
                        onTap: () => staffProv.setFilter(StaffFilter.all),
                      ),
                      AppFilterChip(
                        label: l10n?.activeFilter ?? 'Active',
                        count: staffProv.activeCount,
                        isSelected: staffProv.currentFilter == StaffFilter.active,
                        onTap: () => staffProv.setFilter(StaffFilter.active),
                      ),
                      AppFilterChip(
                        label: l10n?.staffFilterInvited ?? 'Invited',
                        count: staffProv.invitedCount,
                        isSelected: staffProv.currentFilter == StaffFilter.invited,
                        onTap: () => staffProv.setFilter(StaffFilter.invited),
                      ),
                      AppFilterChip(
                        label: l10n?.staffFilterDisabled ?? 'Disabled',
                        count: staffProv.disabledCount,
                        isSelected: staffProv.currentFilter == StaffFilter.disabled,
                        onTap: () => staffProv.setFilter(StaffFilter.disabled),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: Stack(
          children: [
            AppPullToRefresh(
              onRefresh: () => staffProv.loadStaff(silent: true),
              child: staffProv.isLoading && staffProv.allStaff.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : staffProv.allStaff.isEmpty
                      ? AppEmptyState(
                          icon: Icons.people_outline_rounded,
                          title: l10n?.noStaffYet ?? 'No Staff Members Yet',
                          description: l10n?.noStaffDesc ??
                              'Add your first gate operator to verify and scan attendee tickets.',
                          actionLabel: '+ ${l10n?.addStaff ?? 'Add Staff'}',
                          onAction: () async {
                            final added = await StaffFormScreen.push(context);
                            if (added == true) staffProv.loadStaff();
                          },
                        )
                      : staffProv.filteredStaff.isEmpty
                          ? Center(
                              child: Text(
                                l10n?.noMatchingStaffFound ?? 'No matching staff members found',
                                style: TextStyle(color: textSecondary, fontSize: 14),
                              ),
                            )
                          : ListView.separated(
                              controller: _scrollCtrl,
                              padding: EdgeInsets.fromLTRB(16, 12, 16, fabBottom + 72),
                              itemCount: staffProv.filteredStaff.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final staff = staffProv.filteredStaff[index];
                                return _buildStaffCard(staff, colors, textPrimary, textSecondary, l10n, staffProv);
                              },
                            ),
            ),

            // Multi-Select Bottom Action Bar
            if (staffProv.isMultiSelectMode)
              Positioned(
                left: 16,
                right: 16,
                bottom: fabBottom,
                child: _buildMultiSelectBar(context, staffProv, colors, l10n),
              ),

            // Right-aligned Collapsing FAB (hidden during multi-select)
            if (!staffProv.isMultiSelectMode)
              PositionedDirectional(
                end: 16,
                bottom: fabBottom,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 52,
                  child: FloatingActionButton.extended(
                    heroTag: 'staff_fab',
                    backgroundColor: colors.accent,
                    foregroundColor: colors.textOnAccent,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    icon: const Icon(Icons.person_add_rounded, size: 22),
                    label: AnimatedCrossFade(
                      duration: const Duration(milliseconds: 180),
                      crossFadeState: _isFabExtended
                          ? CrossFadeState.showFirst
                          : CrossFadeState.showSecond,
                      firstChild: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 4),
                        child: Text(
                          l10n?.addStaff ?? 'Add Staff',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                      secondChild: const SizedBox.shrink(),
                    ),
                    isExtended: _isFabExtended,
                    onPressed: () async {
                      final added = await StaffFormScreen.push(context);
                      if (added == true && mounted) {
                        staffProv.loadStaff();
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiSelectBar(
    BuildContext context,
    StaffProvider staffProv,
    AppColors colors,
    AppLocalizations? l10n,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.scrim.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            l10n?.selectedCountLabel(staffProv.selectedCount) ??
                '${staffProv.selectedCount} Selected',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const Spacer(),
          TextButton(
            onPressed: staffProv.selectAll,
            child: Text(
              l10n?.selectAllBtn ?? 'Select All',
              style: TextStyle(color: colors.accent, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filledTonal(
            style: IconButton.styleFrom(
              backgroundColor: colors.danger.withValues(alpha: 0.14),
              foregroundColor: colors.danger,
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: l10n?.deleteBtn ?? 'Delete',
            onPressed: () => _confirmBulkDeleteStaff(context, staffProv),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: l10n?.cancelBtn ?? 'Cancel',
            color: colors.textSecondary,
            onPressed: staffProv.clearSelection,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmBulkDeleteStaff(
    BuildContext context,
    StaffProvider staffProv,
  ) async {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final count = staffProv.selectedCount;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.bulkDeleteStaffTitle ?? 'Delete Selected Staff?'),
        content: Text(
          l10n?.bulkDeleteStaffConfirm(count) ??
              'Are you sure you want to delete $count selected staff members?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n?.cancelBtn ?? 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n?.deleteBtn ?? 'Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      final success = await staffProv.deleteSelected();
      if (context.mounted && success) {
        AppToast.success(
          context,
          l10n?.staffDeletedSuccess ?? 'Selected staff deleted successfully',
        );
      } else if (context.mounted && staffProv.errorMessage != null) {
        AppToast.error(context, staffProv.errorMessage!);
      }
    }
  }

  Widget _buildStaffCard(
    StaffMemberModel staff,
    AppColors colors,
    Color textPrimary,
    Color textSecondary,
    AppLocalizations? l10n,
    StaffProvider staffProv,
  ) {
    final isSelected = staffProv.isStaffSelected(staff.id);
    final isMulti = staffProv.isMultiSelectMode;

    // Status colors
    final Color badgeColor;
    final String statusText;

    if (staff.isDisabled) {
      badgeColor = colors.textDisabled;
      statusText = l10n?.staffStatusDisabled ?? 'Disabled';
    } else if (staff.isInvited) {
      badgeColor = colors.warning;
      statusText = l10n?.staffStatusInvited ?? 'Invited';
    } else {
      badgeColor = colors.success;
      statusText = l10n?.staffStatusActive ?? 'Active';
    }

    return InkWell(
      onTap: () {
        if (staffProv.isMultiSelectMode) {
          staffProv.toggleSelection(staff.id);
        } else {
          StaffDetailsScreen.push(context, staff.id);
        }
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        if (staffProv.isMultiSelectMode) {
          staffProv.toggleSelection(staff.id);
        } else {
          staffProv.startSelection(staff.id);
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? colors.accent : colors.border,
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.scrim.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            if (isMulti)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Checkbox(
                  value: isSelected,
                  activeColor: colors.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  onChanged: (_) => staffProv.toggleSelection(staff.id),
                ),
              )
            else
              // Initials Avatar with Status Badge Dot
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: colors.surfaceRaised,
                    child: Text(
                      staff.initials,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colors.accent,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.surface,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(width: 14),

            // Name, Phone, and Event Assignment Count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    staff.fullName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    staff.phoneNumber,
                    style: TextStyle(fontSize: 13, color: textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.event_note_rounded, size: 14, color: textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        l10n?.assignedEventsCount(staff.assignedEventsCount) ??
                            '${staff.assignedEventsCount} events assigned',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Status Chip & Arrow
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: colors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

