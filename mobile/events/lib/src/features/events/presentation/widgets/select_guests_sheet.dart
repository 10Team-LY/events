import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../guests/data/repositories/guest_repository.dart';
import '../../../guests/presentation/providers/directory_guests_provider.dart';
import '../../../guests/presentation/widgets/add_guests_sheet.dart';
import '../providers/events_provider.dart';

class SelectGuestsSheet extends StatefulWidget {
  final int eventId;
  final Set<String> existingPhones;
  final VoidCallback? onGuestsAdded;

  const SelectGuestsSheet({
    super.key,
    required this.eventId,
    this.existingPhones = const {},
    this.onGuestsAdded,
  });

  static Future<void> show(
    BuildContext context, {
    required int eventId,
    Set<String> existingPhones = const {},
    VoidCallback? onGuestsAdded,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SelectGuestsSheet(
        eventId: eventId,
        existingPhones: existingPhones,
        onGuestsAdded: onGuestsAdded,
      ),
    );
  }

  @override
  State<SelectGuestsSheet> createState() => _SelectGuestsSheetState();
}

class _SelectGuestsSheetState extends State<SelectGuestsSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  final Set<int> _selectedGuestIds = {};
  final Set<int> _selectedGroupIds = {};
  int? _selectedSourceEventId;
  bool _onlyConfirmedFromSource = false;
  int? _filterGroupId;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DirectoryGuestsProvider>().loadInitialData();
      final evProv = context.read<EventsProvider>();
      if (evProv.events.isEmpty && !evProv.isLoading) {
        evProv.loadEvents();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final dirProv = context.watch<DirectoryGuestsProvider>();
    final evProv = context.watch<EventsProvider>();

    final totalSelected = _selectedGuestIds.length + _selectedGroupIds.length + (_selectedSourceEventId != null ? 1 : 0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),

            // Sheet Title & Inline Quick Add
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.selectGuestsTitle ?? 'إضافة ضيوف للفعالية',
                          style: AppTypography.headlineSm.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n?.selectGuestsSubtitle ?? 'اختر من الدليل أو المجموعات أو فعالية سابقة',
                          style: AppTypography.bodySm.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.person_add_outlined, size: 18),
                    label: Text(l10n?.newContact ?? 'جهة جديدة'),
                    onPressed: () {
                      AddGuestsSheet.show(
                        context,
                        eventId: widget.eventId,
                        onGuestsAdded: () {
                          dirProv.refresh();
                          widget.onGuestsAdded?.call();
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Tab Bar
            TabBar(
              controller: _tabController,
              tabs: [
                Tab(
                  icon: const Icon(Icons.contacts_outlined, size: 20),
                  text: l10n?.directoryGuestsTab ?? 'من الدليل',
                ),
                Tab(
                  icon: const Icon(Icons.groups_outlined, size: 20),
                  text: l10n?.groupsTab ?? 'المجموعات',
                ),
                Tab(
                  icon: const Icon(Icons.history_outlined, size: 20),
                  text: l10n?.previousEventTab ?? 'فعالية سابقة',
                ),
              ],
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Directory Guests
                  _buildDirectoryGuestsTab(context, dirProv, isDark),

                  // Tab 2: Groups
                  _buildGroupsTab(context, dirProv, isDark),

                  // Tab 3: Previous Events
                  _buildPreviousEventsTab(context, evProv, isDark),
                ],
              ),
            ),

            // Bottom Submission Bar
            _buildBottomActionBar(context, totalSelected, isDark),
          ],
        ),
      ),
    );
  }

  // ----------------- TAB 1: DIRECTORY GUESTS -----------------
  Widget _buildDirectoryGuestsTab(BuildContext context, DirectoryGuestsProvider dirProv, bool isDark) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final mutedColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final filteredGuests = dirProv.guests.where((g) {
      if (_filterGroupId != null && !g.groups.any((grp) => grp.id == _filterGroupId)) {
        return false;
      }
      if (_searchCtrl.text.trim().isNotEmpty) {
        final query = _searchCtrl.text.trim().toLowerCase();
        final matchName = g.name.toLowerCase().contains(query);
        final matchPhone = g.phone.contains(query);
        if (!matchName && !matchPhone) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        // Search & Group Quick Filter
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: l10n?.searchGuestsHint ?? 'بحث في جهات الاتصال...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() => _searchCtrl.clear());
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),

        // Group Filter Pills
        if (dirProv.groups.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppFilterBar(
              children: [
                AppFilterChip(
                  label: l10n?.filterAll ?? 'الكل',
                  isSelected: _filterGroupId == null,
                  onTap: () => setState(() => _filterGroupId = null),
                ),
                ...dirProv.groups.map((grp) {
                  return AppFilterChip(
                    label: grp.name,
                    avatar: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: grp.displayColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    isSelected: _filterGroupId == grp.id,
                    onTap: () => setState(() => _filterGroupId = grp.id),
                  );
                }),
              ],
            ),
          ),

        // Contacts List
        Expanded(
          child: filteredGuests.isEmpty
              ? Center(
                  child: Text(
                    l10n?.clearFilter ?? 'لا توجد جهات اتصال مطابقة',
                    style: AppTypography.bodySm.copyWith(color: mutedColor),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filteredGuests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, idx) {
                    final guest = filteredGuests[idx];
                    final isAlreadyInEvent = widget.existingPhones.contains(guest.phone);
                    final isSelected = _selectedGuestIds.contains(guest.id);

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : borderColor,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      color: isAlreadyInEvent
                          ? (isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated)
                          : isSelected
                              ? theme.colorScheme.primary.withValues(alpha: 0.06)
                              : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 18,
                          backgroundColor: isAlreadyInEvent
                              ? borderColor
                              : theme.colorScheme.primary.withValues(alpha: 0.12),
                          child: Text(
                            guest.initials,
                            style: TextStyle(
                              color: isAlreadyInEvent
                                  ? mutedColor
                                  : theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          guest.name,
                          style: AppTypography.bodyMd.copyWith(
                            color: isAlreadyInEvent ? mutedColor : null,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          guest.phone,
                          style: AppTypography.bodySm.copyWith(color: mutedColor),
                        ),
                        trailing: isAlreadyInEvent
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  l10n?.alreadyInEvent ?? 'مضاف مسبقاً',
                                  style: AppTypography.labelSm.copyWith(color: mutedColor),
                                ),
                              )
                            : Checkbox(
                                value: isSelected,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedGuestIds.add(guest.id);
                                    } else {
                                      _selectedGuestIds.remove(guest.id);
                                    }
                                  });
                                },
                              ),
                        onTap: isAlreadyInEvent
                            ? null
                            : () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedGuestIds.remove(guest.id);
                                  } else {
                                    _selectedGuestIds.add(guest.id);
                                  }
                                });
                              },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ----------------- TAB 2: GROUPS -----------------
  Widget _buildGroupsTab(BuildContext context, DirectoryGuestsProvider dirProv, bool isDark) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final mutedColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    if (dirProv.groups.isEmpty) {
      return Center(
        child: Text(
          l10n?.noGroupsYet ?? 'لا توجد مجموعات بعد',
          style: AppTypography.bodySm.copyWith(color: mutedColor),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: dirProv.groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final group = dirProv.groups[idx];
        final isSelected = _selectedGroupIds.contains(group.id);

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isSelected ? theme.colorScheme.primary : borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.06)
              : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
          child: CheckboxListTile(
            value: isSelected,
            activeColor: theme.colorScheme.primary,
            secondary: CircleAvatar(
              backgroundColor: group.displayColor.withValues(alpha: 0.15),
              child: Icon(Icons.group, color: group.displayColor),
            ),
            title: Text(
              group.name,
              style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${group.memberCount} ${l10n?.membersCount ?? "أعضاء"}',
              style: AppTypography.bodySm.copyWith(color: mutedColor),
            ),
            onChanged: (val) {
              setState(() {
                if (val == true) {
                  _selectedGroupIds.add(group.id);
                } else {
                  _selectedGroupIds.remove(group.id);
                }
              });
            },
          ),
        );
      },
    );
  }

  // ----------------- TAB 3: PREVIOUS EVENTS -----------------
  Widget _buildPreviousEventsTab(BuildContext context, EventsProvider evProv, bool isDark) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mutedColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final otherEvents = evProv.events.where((e) => e.id != widget.eventId).toList();

    if (otherEvents.isEmpty) {
      return Center(
        child: Text(
          l10n?.noOtherEvents ?? 'لا توجد فعاليات سابقة للاستيراد منها',
          style: AppTypography.bodySm.copyWith(color: mutedColor),
        ),
      );
    }

    return Column(
      children: [
        // Filter options
        Padding(
          padding: const EdgeInsets.all(16),
          child: SwitchListTile(
            title: Text(
              l10n?.onlyConfirmedGuests ?? 'الضيوف المؤكدون فقط',
              style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              l10n?.onlyConfirmedDesc ?? 'استيراد من أكدوا حضورهم فقط في تلك الفعالية',
              style: AppTypography.bodySm.copyWith(color: mutedColor),
            ),
            value: _onlyConfirmedFromSource,
            onChanged: (val) => setState(() => _onlyConfirmedFromSource = val),
          ),
        ),
        const Divider(height: 1),

        // Events list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: otherEvents.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final ev = otherEvents[idx];
              final isSelected = _selectedSourceEventId == ev.id;

              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected ? theme.colorScheme.primary : borderColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                leading: Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: isSelected ? theme.colorScheme.primary : mutedColor,
                ),
                title: Text(
                  ev.title,
                  style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${ev.date.year}/${ev.date.month}/${ev.date.day} • ${ev.effectiveVenueName}',
                  style: AppTypography.bodySm.copyWith(color: mutedColor),
                ),
                onTap: () => setState(() => _selectedSourceEventId = ev.id),
              );
            },
          ),
        ),
      ],
    );
  }

  // ----------------- BOTTOM ACTION BAR -----------------
  Widget _buildBottomActionBar(BuildContext context, int totalSelected, bool isDark) {
    final l10n = AppLocalizations.of(context);
    final mutedColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _summaryLabel,
                  style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  l10n?.dedupeAutoNote ?? 'يتم تخطي المضافين مسبقاً تلقائياً',
                  style: AppTypography.bodySm.copyWith(color: mutedColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppButton(
            label: l10n?.addSelectedToEvent ?? 'إضافة للفعالية',
            isLoading: _isSubmitting,
            isFullWidth: false,
            onPressed: totalSelected == 0 ? null : _submit,
          ),
        ],
      ),
    );
  }

  String get _summaryLabel {
    final parts = <String>[];
    if (_selectedGuestIds.isNotEmpty) {
      parts.add('${_selectedGuestIds.length} ضيف');
    }
    if (_selectedGroupIds.isNotEmpty) {
      parts.add('${_selectedGroupIds.length} مجموعة');
    }
    if (_selectedSourceEventId != null) {
      parts.add('فعالية سابقة');
    }
    if (parts.isEmpty) {
      return 'لم يتم تحديد أي ضيف';
    }
    return 'المحدد: ${parts.join(" + ")}';
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    final repo = context.read<GuestRepository>();
    final l10n = AppLocalizations.of(context);

    try {
      final res = await repo.addGuestsToEvent(
        eventId: widget.eventId,
        guestIds: _selectedGuestIds.isNotEmpty ? _selectedGuestIds.toList() : null,
        groupIds: _selectedGroupIds.isNotEmpty ? _selectedGroupIds.toList() : null,
        sourceEventId: _selectedSourceEventId,
        onlyConfirmedFromSource: _onlyConfirmedFromSource,
      );

      final added = res['added_count'] as int? ?? res['added'] as int? ?? 0;
      final already = res['already_in_event_count'] as int? ?? res['already_in_event'] as int? ?? 0;

      if (mounted) {
        setState(() => _isSubmitting = false);
        Navigator.of(context).pop();

        String msg = l10n?.guestsAddedSuccess(added) ?? 'تمت إضافة $added ضيف بنجاح';
        if (already > 0) {
          msg += ' ($already كانوا مضافين مسبقاً)';
        }
        AppToast.success(context, msg);
        widget.onGuestsAdded?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        AppToast.error(context, e.toString());
      }
    }
  }
}
