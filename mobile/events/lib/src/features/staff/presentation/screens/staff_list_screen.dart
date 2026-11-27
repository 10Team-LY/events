import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/constants/app_navigation_constants.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/always_right_fab_location.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/role_gate.dart';
import '../../../../core/widgets/sync_freshness_subtitle.dart';
import '../../data/models/staff_member_model.dart';
import '../providers/staff_provider.dart';
import '../widgets/staff_form_sheet.dart';
import 'staff_details_screen.dart';
import '../../../contacts_import/domain/models/import_contact_model.dart';
import '../../../contacts_import/presentation/widgets/contact_import_sheet.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  static Future<void> push(BuildContext context) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const StaffListScreen()));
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
    } else if (_scrollCtrl.position.userScrollDirection ==
        ScrollDirection.forward) {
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

    final fabBottom = AppNavigationConstants.getFloatingBottomOffset(
      context,
      hasBottomNav: false,
    );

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
            l10n?.staffAccessRestricted ??
                'Access restricted to organizers and workspace owners.',
            style: TextStyle(color: textSecondary),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n?.navStaff ?? 'Staff Management',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SyncFreshnessSubtitle(),
            ],
          ),
          backgroundColor: cardBg,
          foregroundColor: textPrimary,
          elevation: 0,
          actions: [
            IconButton(
              icon: Icon(
                _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
              ),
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
                        hintText:
                            l10n?.searchStaffHint ??
                            'Search staff by name or phone...',
                        hintStyle: TextStyle(
                          color: textSecondary,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: textSecondary,
                          size: 20,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => _searchCtrl.clear(),
                              )
                            : null,
                        filled: true,
                        fillColor: colors.surfaceRaised,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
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
                          borderSide: BorderSide(
                            color: colors.accent,
                            width: 1.5,
                          ),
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
                        isSelected:
                            staffProv.currentFilter == StaffFilter.active,
                        onTap: () => staffProv.setFilter(StaffFilter.active),
                      ),
                      AppFilterChip(
                        label: l10n?.staffFilterInvited ?? 'Invited',
                        count: staffProv.invitedCount,
                        isSelected:
                            staffProv.currentFilter == StaffFilter.invited,
                        onTap: () => staffProv.setFilter(StaffFilter.invited),
                      ),
                      AppFilterChip(
                        label: l10n?.staffFilterDisabled ?? 'Disabled',
                        count: staffProv.disabledCount,
                        isSelected:
                            staffProv.currentFilter == StaffFilter.disabled,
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
              onRefresh: () => staffProv.refreshStaff(),
              child: staffProv.isLoading && staffProv.allStaff.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : staffProv.allStaff.isEmpty
                  ? AppEmptyState(
                      icon: Icons.people_outline_rounded,
                      title: l10n?.noStaffYet ?? 'No Staff Members Yet',
                      description:
                          l10n?.noStaffDesc ??
                          'Add your first gate operator to verify and scan attendee tickets.',
                      actionLabel: '+ ${l10n?.addStaff ?? 'Add Staff'}',
                      onAction: () => _openAddStaffOptions(
                        context,
                        staffProv,
                        l10n,
                        colors,
                      ),
                    )
                  : staffProv.filteredStaff.isEmpty
                  ? AppEmptyState(
                      icon: Icons.filter_alt_off_rounded,
                      title:
                          l10n?.noMatchingStaffFound ??
                          'No matching staff members found',
                      description:
                          l10n?.clearFilter ??
                          'Clear filter to see all staff members',
                      actionLabel: l10n?.clearFilter ?? 'Clear Filter',
                      actionIcon: Icons.clear_rounded,
                      onAction: () {
                        _searchCtrl.clear();
                        staffProv.setSearchQuery('');
                        staffProv.setFilter(StaffFilter.all);
                      },
                    )
                  : ListView.separated(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: staffProv.filteredStaff.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final staff = staffProv.filteredStaff[index];
                        return _buildStaffCard(
                          staff,
                          colors,
                          textPrimary,
                          textSecondary,
                          l10n,
                          staffProv,
                        );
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
          ],
        ),
        floatingActionButton:
            (!staffProv.isMultiSelectMode && staffProv.filteredStaff.isNotEmpty)
            ? AppFloatingActionButton.extended(
                heroTag: 'staff_fab',
                isExtended: _isFabExtended,
                icon: const Icon(Icons.person_add_rounded, size: 22),
                label: l10n?.addStaff ?? 'Add Staff',
                onPressed: () =>
                    _openAddStaffOptions(context, staffProv, l10n, colors),
              )
            : null,
        floatingActionButtonLocation: AlwaysRightFloatFabLocation.of(
          context,
          respectBottomNav: false,
        ),
      ),
    );
  }

  void _openAddStaffOptions(
    BuildContext context,
    StaffProvider staffProv,
    AppLocalizations? l10n,
    AppColors colors,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n?.addStaff ?? 'Add Staff Member',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_add_rounded,
                    color: colors.accent,
                    size: 22,
                  ),
                ),
                title: Text(
                  l10n?.addStaff ?? 'Add Staff Member',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Enter staff details manually',
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: colors.textSecondary,
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final added = await StaffFormSheet.show(context);
                  if (added == true && mounted) staffProv.loadStaff();
                },
              ),
              Divider(height: 1, color: colors.border),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.contacts_rounded,
                    color: colors.accent,
                    size: 22,
                  ),
                ),
                title: Text(
                  l10n?.importFromContacts ?? 'Import from Contacts',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n?.phoneContactsDesc ?? 'Select from device address book',
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: colors.textSecondary,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ContactImportSheet.showPhoneContacts(
                    context,
                    target: ImportTarget.staff,
                    onImportCompleted: () => staffProv.loadStaff(),
                  );
                },
              ),
              Divider(height: 1, color: colors.border),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    color: Color(0xFF10B981),
                    size: 22,
                  ),
                ),
                title: Text(
                  l10n?.importFromVcf ?? 'Import from VCF File',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n?.vcfFileDesc ?? 'Select a .vcf file to import',
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: colors.textSecondary,
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ContactImportSheet.showVcf(
                    context,
                    target: ImportTarget.staff,
                    onImportCompleted: () => staffProv.loadStaff(),
                  );
                },
              ),
            ],
          ),
        );
      },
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
              style: TextStyle(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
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
    final count = staffProv.selectedCount;

    final confirm = await AppConfirmationDialog.show(
      context,
      title: l10n?.bulkDeleteStaffTitle ?? 'Delete Selected Staff?',
      message:
          l10n?.bulkDeleteStaffConfirm(count) ??
          'Are you sure you want to delete $count selected staff members?',
      confirmLabel: l10n?.deleteBtn ?? 'Delete',
      cancelLabel: l10n?.cancelBtn ?? 'Cancel',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirm == true && context.mounted) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.deleteItem,
      );
      if (!allowed || !context.mounted) return;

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
        padding: const EdgeInsets.all(16),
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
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
                        border: Border.all(color: colors.surface, width: 2),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    staff.phoneNumber,
                    style: TextStyle(fontSize: 13, color: textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.event_note_rounded,
                        size: 14,
                        color: textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l10n?.assignedEventsCount(
                                staff.assignedEventsCount,
                              ) ??
                              '${staff.assignedEventsCount} events assigned',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Status Chip, Actions & Arrow
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (staff.phoneNumber.isNotEmpty) ...[
                      Tooltip(
                        message: l10n?.whatsAppAction ?? 'WhatsApp',
                        child: InkWell(
                          onTap: () => ExternalLauncher.openWhatsAppChat(
                            staff.phoneNumber,
                            '',
                            context: context,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                              color: Color(0xFF25D366),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: l10n?.whatsAppCallAction ?? 'WhatsApp Call',
                        child: InkWell(
                          onTap: () => ExternalLauncher.openWhatsAppCall(
                            staff.phoneNumber,
                            context: context,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.phone_in_talk_rounded,
                              size: 18,
                              color: Color(0xFF25D366),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: l10n?.callAction ?? 'Call',
                        child: InkWell(
                          onTap: () => ExternalLauncher.openPhone(
                            staff.phoneNumber,
                            context: context,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.call_outlined,
                              size: 18,
                              color: colors.accent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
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
          ],
        ),
      ),
    );
  }
}
