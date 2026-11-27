import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../core/constants/app_navigation_constants.dart';
import '../../../../core/layout/shell_insets.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/always_right_fab_location.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_dropdown_search_bar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/sync_freshness_subtitle.dart';
import '../../../guests/data/models/directory_guest_model.dart';
import '../../../guests/presentation/providers/directory_guests_provider.dart';
import '../../../guests/presentation/screens/groups_screen.dart';
import '../../../guests/presentation/widgets/add_guests_sheet.dart';
import '../../../guests/presentation/widgets/directory_guest_details_sheet.dart';
import '../../../../core/utils/external_launcher.dart';

class GuestsView extends StatefulWidget {
  const GuestsView({super.key});

  @override
  State<GuestsView> createState() => _GuestsViewState();
}

class _GuestsViewState extends State<GuestsView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  bool _isFabExpanded = true;
  double _lastScrollOffset = 0;
  bool _isSearchOpen = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectoryGuestsProvider>().loadInitialData();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    final currentOffset = _scrollController.offset;

    // Expand/collapse FAB on scroll
    if ((currentOffset - _lastScrollOffset).abs() > 10) {
      final scrollingDown = currentOffset > _lastScrollOffset;
      if (scrollingDown && _isFabExpanded) {
        setState(() => _isFabExpanded = false);
      } else if (!scrollingDown && !_isFabExpanded) {
        setState(() => _isFabExpanded = true);
      }
      _lastScrollOffset = currentOffset;
    }

    // Pagination trigger
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<DirectoryGuestsProvider>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final dirProv = context.watch<DirectoryGuestsProvider>();

    // Staff accounts are completely restricted from global directory
    if (authProvider.isStaff) {
      return const Scaffold(body: Center(child: Text('Access Denied')));
    }

    final scaffoldBg = context.colors.background;
    final cardBg = context.colors.surface;
    final textPrimary = context.colors.textPrimary;

    final hasFab = !dirProv.isMultiSelectMode && dirProv.guests.isNotEmpty;
    final baseInsets = ShellInsets.of(context);
    final insets = baseInsets.copyWith(fabVisible: hasFab);

    return ShellInsets(
      data: insets,
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n?.guestsTitle ?? 'قائمة الضيوف',
                style: TextStyle(
                  color: textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SyncFreshnessSubtitle(),
            ],
          ),
          backgroundColor: cardBg,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: false,
          actions: [
            IconButton(
              icon: Icon(
                _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
                color: _isSearchOpen ? const Color(0xFF8B6BF7) : textPrimary,
                size: 24,
              ),
              tooltip: l10n?.searchGuestsHint ?? 'بحث في الضيوف',
              onPressed: () {
                setState(() {
                  _isSearchOpen = !_isSearchOpen;
                  if (_isSearchOpen) {
                    _searchFocusNode.requestFocus();
                  } else {
                    _searchController.clear();
                    dirProv.setSearchQuery('');
                  }
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.folder_shared_outlined),
              tooltip: l10n?.groupsTitle ?? 'المجموعات',
              onPressed: () {
                Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const GroupsScreen()));
              },
            ),
            IconButton(
              icon: const Icon(Icons.file_download_outlined),
              tooltip: l10n?.exportCsvAction ?? 'تصدير CSV',
              onPressed: () async {
                try {
                  await dirProv.exportCsv();
                  if (context.mounted) {
                    AppToast.success(
                      context,
                      l10n?.exportCsvSuccess ?? 'تم تصدير ملف الضيوف بنجاح',
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    AppToast.error(context, ApiErrorParser.parse(e));
                  }
                }
              },
            ),
          ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
                // 1. Group Filter Pills
                _buildGroupPills(context, dirProv),

                // 2. Contact List
                Expanded(
                  child: AppPullToRefresh(
                    onRefresh: dirProv.refresh,
                    child: _buildBody(context, dirProv, isDark),
                  ),
                ),
              ],
            ),

            // 3. Animated Search Bar (identical to Venues page)
            AppDropdownSearchBar(
              controller: _searchController,
              focusNode: _searchFocusNode,
              isOpen: _isSearchOpen,
              hintText:
                  l10n?.searchGuestsHint ?? 'البحث بالاسم أو رقم الجوال...',
              onChanged: (val) {
                dirProv.setSearchQuery(val);
              },
              onClear: () {
                _searchController.clear();
                dirProv.setSearchQuery('');
              },
              onCollapse: () {
                setState(() {
                  _isSearchOpen = false;
                  _searchFocusNode.unfocus();
                });
              },
            ),

            // 5. Multi-Select Bottom Action Bar
            if (dirProv.isMultiSelectMode)
              Positioned(
                left: 16,
                right: 16,
                bottom: AppNavigationConstants.getFloatingBottomOffset(
                  context,
                  hasBottomNav: true,
                ),
                child: _buildMultiSelectBar(context, dirProv),
              ),
          ],
        ),
        floatingActionButton:
            (!dirProv.isMultiSelectMode && dirProv.guests.isNotEmpty)
            ? AppFloatingActionButton.extended(
                heroTag: 'guests_view_fab',
                label: l10n?.addGuestsBtn ?? 'إضافة ضيوف',
                icon: const Icon(Icons.person_add_rounded),
                isExtended: _isFabExpanded,
                onPressed: () {
                  AddGuestsSheet.show(
                    context,
                    onGuestsAdded: () =>
                        context.read<DirectoryGuestsProvider>().refresh(),
                  );
                },
              )
            : null,
        floatingActionButtonLocation: AlwaysRightFloatFabLocation.of(context),
      ),
    );
  }

  Widget _buildGroupPills(
    BuildContext context,
    DirectoryGuestsProvider dirProv,
  ) {
    final l10n = AppLocalizations.of(context);

    final chips = <Widget>[
      // 1. "All" filter chip
      AppFilterChip(
        label: l10n?.filterAll ?? 'الكل',
        count: dirProv.totalCount,
        isSelected: dirProv.selectedGroupId == null,
        onTap: () => dirProv.setSelectedGroup(null),
      ),

      // 2. Groups chips with color indicator
      for (final group in dirProv.groups)
        AppFilterChip(
          label: group.name,
          count: group.memberCount,
          avatar: CircleAvatar(radius: 4, backgroundColor: group.displayColor),
          isSelected: dirProv.selectedGroupId == group.id,
          onTap: () => dirProv.setSelectedGroup(
            dirProv.selectedGroupId == group.id ? null : group.id,
          ),
        ),

      // 3. "+ New Group" action chip
      AppFilterChip.action(
        label: l10n?.addGroup ?? 'مجموعة جديدة',
        icon: Icons.add_rounded,
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const GroupsScreen()));
        },
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: AppFilterBar(children: chips),
    );
  }

  Widget _buildBody(
    BuildContext context,
    DirectoryGuestsProvider dirProv,
    bool isDark,
  ) {
    final l10n = AppLocalizations.of(context);

    if (dirProv.isLoading && dirProv.guests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (dirProv.guests.isEmpty) {
      final isFiltered =
          dirProv.searchQuery.isNotEmpty || dirProv.selectedGroupId != null;
      return AppEmptyState(
        icon: isFiltered
            ? Icons.filter_alt_off_rounded
            : Icons.contacts_outlined,
        title: isFiltered
            ? (l10n?.clearFilter ?? 'لا توجد نتائج بحث')
            : (l10n?.noGuestsYet ?? 'لا يوجد ضيوف في الدليل'),
        description: isFiltered
            ? (l10n?.clearFilter ?? 'إعادة تعيين الفلتر والبحث')
            : (l10n?.addGuestsToDirectoryHint ??
                  'أضف جهات الاتصال للدليل العام لتتمكن من دعوتهم لأي فعالية بسهولة'),
        actionLabel: isFiltered
            ? (l10n?.clearFilter ?? 'مسح الفلتر')
            : (l10n?.addGuestsSheetTitle ?? 'إضافة ضيف جديد'),
        actionIcon: isFiltered ? Icons.clear_rounded : Icons.person_add_rounded,
        onAction: () {
          if (isFiltered) {
            _searchController.clear();
            dirProv.setSearchQuery('');
            dirProv.setSelectedGroup(null);
          } else {
            AddGuestsSheet.show(
              context,
              onGuestsAdded: () => dirProv.refresh(),
            );
          }
        },
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(16, 8, 16, context.shellInsets.bottomInset),
      itemCount: dirProv.guests.length + (dirProv.hasNext ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == dirProv.guests.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final guest = dirProv.guests[index];
        final isSelected = dirProv.selectedIds.contains(guest.id);

        return _buildGuestCard(context, guest, isSelected, dirProv, isDark);
      },
    );
  }

  Widget _buildGuestCard(
    BuildContext context,
    DirectoryGuestModel guest,
    bool isSelected,
    DirectoryGuestsProvider dirProv,
    bool isDark,
  ) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final mutedColor = colors.textSecondary;
    final borderColor = isSelected ? colors.accent : colors.border;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: isSelected ? 2 : 1),
      ),
      color: isSelected
          ? colors.accent.withValues(alpha: 0.08)
          : colors.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (dirProv.isMultiSelectMode) {
            dirProv.toggleSelection(guest.id);
          } else {
            DirectoryGuestDetailsSheet.show(context, guest);
          }
        },
        onLongPress: () {
          dirProv.toggleSelection(guest.id);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar or Checkbox
              if (dirProv.isMultiSelectMode)
                Checkbox(
                  value: isSelected,
                  activeColor: colors.accent,
                  onChanged: (_) => dirProv.toggleSelection(guest.id),
                )
              else
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colors.accentContainer,
                  child: Text(
                    guest.initials,
                    style: TextStyle(
                      color: colors.accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(width: 14),

              // Name, phone, and metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            guest.name,
                            style: AppTypography.bodyMd.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (guest.defaultCompanions > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceRaised,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '+${guest.defaultCompanions} ${l10n?.companionsCountLabel ?? "مرافق"}',
                              style: AppTypography.labelSm.copyWith(
                                color: mutedColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      guest.phone,
                      style: AppTypography.bodySm.copyWith(color: mutedColor),
                    ),
                    if (guest.groups.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: guest.groups.map((grp) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: grp.displayColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 3,
                                  backgroundColor: grp.displayColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  grp.name,
                                  style: AppTypography.labelSm.copyWith(
                                    color: grp.displayColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Event attendance count chip & Quick Actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accentContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${guest.eventsCount} ${l10n?.eventsCountShort ?? "فعاليات"}',
                      style: AppTypography.labelSm.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (!dirProv.isMultiSelectMode && guest.phone.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
                          message: l10n?.whatsAppGuestTooltip ?? 'WhatsApp',
                          child: InkWell(
                            onTap: () => ExternalLauncher.openWhatsAppChat(
                              guest.phone,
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
                          message:
                              l10n?.whatsAppCallGuestTooltip ?? 'WhatsApp Call',
                          child: InkWell(
                            onTap: () => ExternalLauncher.openWhatsAppCall(
                              guest.phone,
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
                          message: l10n?.callGuestTooltip ?? 'Call',
                          child: InkWell(
                            onTap: () => ExternalLauncher.openPhone(
                              guest.phone,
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
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultiSelectBar(
    BuildContext context,
    DirectoryGuestsProvider dirProv,
  ) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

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
            l10n?.selectedCountLabel(dirProv.selectedCount) ??
                '${dirProv.selectedCount} selected',
            style: AppTypography.bodyMd.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: dirProv.selectAll,
            child: Text(
              l10n?.selectAllBtn ?? 'تحديد الكل',
              style: TextStyle(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.group_add_outlined),
            tooltip: l10n?.addGroup ?? 'إضافة لمجموعة',
            onPressed: () => _showAddToGroupDialog(context, dirProv),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            style: IconButton.styleFrom(
              backgroundColor: colors.danger.withValues(alpha: 0.14),
              foregroundColor: colors.danger,
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: l10n?.deleteBtn ?? 'حذف',
            onPressed: () => _confirmBulkDelete(context, dirProv),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: l10n?.cancelBtn ?? 'إلغاء',
            color: colors.textSecondary,
            onPressed: dirProv.clearSelection,
          ),
        ],
      ),
    );
  }

  void _showAddToGroupDialog(
    BuildContext context,
    DirectoryGuestsProvider dirProv,
  ) {
    final l10n = AppLocalizations.of(context);
    if (dirProv.groups.isEmpty) {
      AppToast.info(context, l10n?.noGroupsYet ?? 'يرجى إنشاء مجموعة أولاً');
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.addGroup ?? 'إضافة لمجموعة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: dirProv.groups.map((group) {
              return ListTile(
                leading: CircleAvatar(
                  radius: 8,
                  backgroundColor: group.displayColor,
                ),
                title: Text(group.name),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final success = await dirProv.addSelectedToGroup(group.id);
                  if (context.mounted && success) {
                    AppToast.success(
                      context,
                      l10n?.addedToGroupSuccess ??
                          'تمت إضافة الضيوف للمجموعة بنجاح',
                    );
                  }
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmBulkDelete(
    BuildContext context,
    DirectoryGuestsProvider dirProv,
  ) async {
    final l10n = AppLocalizations.of(context);
    final count = dirProv.selectedCount;

    final confirm = await AppConfirmationDialog.show(
      context,
      title: l10n?.bulkDeleteTitle ?? 'Delete Selected Guests?',
      message:
          l10n?.bulkDeleteConfirm(count) ??
          'Are you sure you want to delete $count selected guests? This action cannot be undone.',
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

      final success = await dirProv.deleteSelected();
      if (context.mounted && success) {
        AppToast.success(
          context,
          l10n?.guestsDeletedSuccess ?? 'تم حذف الضيوف المحددين بنجاح',
        );
      } else if (context.mounted && dirProv.errorMessage != null) {
        AppToast.error(context, dirProv.errorMessage!);
      }
    }
  }
}
