import 'dart:convert';
import 'package:drift/drift.dart' show OrderingTerm, OrderingMode;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/models/directory_guest_model.dart';
import '../../data/repositories/directory_guest_repository.dart';
import '../providers/directory_guests_provider.dart';

class GroupMembersSelectorSheet extends StatefulWidget {
  final GuestGroupModel group;

  const GroupMembersSelectorSheet({super.key, required this.group});

  static Future<void> show(
    BuildContext context, {
    required GuestGroupModel group,
  }) {
    final dirProv = context.read<DirectoryGuestsProvider>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) =>
          ChangeNotifierProvider<DirectoryGuestsProvider>.value(
            value: dirProv,
            child: GroupMembersSelectorSheet(group: group),
          ),
    );
  }

  @override
  State<GroupMembersSelectorSheet> createState() =>
      _GroupMembersSelectorSheetState();
}

class _GroupMembersSelectorSheetState extends State<GroupMembersSelectorSheet> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final Set<int> _selectedIds = {};
  List<DirectoryGuestModel> _allGuests = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadAllDirectoryGuests();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllDirectoryGuests() async {
    AppDatabase? db;
    try {
      db = context.read<AppDatabase>();
    } catch (_) {}

    if (db != null) {
      try {
        final localGuests =
            await (db.select(db.directoryGuestsTable)
                  ..where((t) => t.isActive.equals(true))
                  ..orderBy([
                    (t) => OrderingTerm(
                      expression: t.name,
                      mode: OrderingMode.asc,
                    ),
                  ]))
                .get();

        final localMemberships = await db
            .select(db.guestGroupMembershipsTable)
            .get();
        final guestGroupIdsMap = <int, Set<int>>{};
        for (final m in localMemberships) {
          guestGroupIdsMap.putIfAbsent(m.guestId, () => <int>{}).add(m.groupId);
        }

        final localGroups = await db.select(db.guestGroupsTable).get();
        final groupsMap = {
          for (final g in localGroups) g.id: GuestGroupModel.fromLocal(g),
        };

        final guests = localGuests.map((raw) {
          final groupIds = <int>{};
          if (guestGroupIdsMap.containsKey(raw.id)) {
            groupIds.addAll(guestGroupIdsMap[raw.id]!);
          }
          try {
            final decoded = jsonDecode(raw.groupIds);
            if (decoded is List) {
              for (final e in decoded) {
                final gid = (e as num).toInt();
                if (gid > 0) groupIds.add(gid);
              }
            }
          } catch (_) {}

          final matchedGroups = groupIds
              .map((id) => groupsMap[id])
              .whereType<GuestGroupModel>()
              .toList();

          return DirectoryGuestModel.fromLocal(raw, matchedGroups);
        }).toList();

        if (guests.isNotEmpty && mounted) {
          setState(() {
            _allGuests = guests;
            _selectedIds.clear();
            for (final g in _allGuests) {
              if (g.hasGroup(widget.group.id)) {
                _selectedIds.add(g.id);
              }
            }
            _isLoading = false;
          });
          return;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    try {
      final repo = context.read<DirectoryGuestRepository>();
      final resp = await repo.fetchGuests(page: 1, pageSize: 200);
      if (mounted) {
        setState(() {
          _allGuests = resp.guests;
          _selectedIds.clear();
          // Pre-select guests currently in this group
          for (final g in _allGuests) {
            if (g.hasGroup(widget.group.id)) {
              _selectedIds.add(g.id);
            }
          }
          _isLoading = false;
        });
      }
    } catch (_) {
      // Fallback to provider cache if repository direct fetch fails
      if (mounted) {
        final cached = context.read<DirectoryGuestsProvider>().guests;
        setState(() {
          _allGuests = cached;
          _selectedIds.clear();
          for (final g in _allGuests) {
            if (g.hasGroup(widget.group.id)) {
              _selectedIds.add(g.id);
            }
          }
          _isLoading = false;
        });
      }
    }
  }

  List<DirectoryGuestModel> get _filteredGuests {
    if (_searchQuery.trim().isEmpty) return _allGuests;
    final normalized = normalizeArabicText(_searchQuery.trim().toLowerCase());
    return _allGuests.where((g) {
      final normName = normalizeArabicText(g.name.toLowerCase());
      final phone = g.phone.toLowerCase();
      return normName.contains(normalized) || phone.contains(normalized);
    }).toList();
  }

  void _toggleSelectAll() {
    setState(() {
      final filtered = _filteredGuests;
      final allFilteredSelected = filtered.every(
        (g) => _selectedIds.contains(g.id),
      );
      if (allFilteredSelected) {
        for (final g in filtered) {
          _selectedIds.remove(g.id);
        }
      } else {
        for (final g in filtered) {
          _selectedIds.add(g.id);
        }
      }
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final l10n = AppLocalizations.of(context);
    final dirProv = context.read<DirectoryGuestsProvider>();

    final success = await dirProv.setGroupMembers(
      widget.group.id,
      _selectedIds.toList(),
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        Navigator.of(context).pop();
        AppToast.success(
          context,
          l10n?.groupMembersUpdatedSuccess ?? 'تم تحديث ضيوف المجموعة بنجاح',
        );
      } else {
        AppToast.error(context, dirProv.errorMessage ?? 'فشل حفظ الأعضاء');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final group = widget.group;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    final bgColor = isDark ? const Color(0xFF242526) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final mutedColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final filtered = _filteredGuests;
    final allFilteredSelected =
        filtered.isNotEmpty &&
        filtered.every((g) => _selectedIds.contains(g.id));

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Drag Handle
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 2. Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: group.displayColor.withValues(alpha: 0.18),
                    child: Icon(
                      Icons.group,
                      color: group.displayColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.manageGroupMembers ?? 'تحديد ضيوف المجموعة',
                          style: AppTypography.headlineSm.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n?.manageGroupMembersSubtitle(group.name) ??
                              'اختر الضيوف لإضافتهم إلى ${group.name}',
                          style: AppTypography.bodySm.copyWith(
                            color: mutedColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText:
                      l10n?.searchGuestsHint ?? 'البحث بالاسم أو رقم الجوال...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 14,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.lightSurfaceElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // 4. Quick Selection Summary Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n?.selectedOfTotal(
                          _selectedIds.length,
                          _allGuests.length,
                        ) ??
                        'تم تحديد ${_selectedIds.length} من ${_allGuests.length}',
                    style: AppTypography.labelMd.copyWith(
                      color: group.displayColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: filtered.isEmpty ? null : _toggleSelectAll,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(
                      allFilteredSelected
                          ? (l10n?.deselectAll ?? 'إلغاء التحديد')
                          : (l10n?.selectAllBtn ?? 'تحديد الكل'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 12),

            // 5. Guests List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person_search_outlined,
                              size: 48,
                              color: mutedColor,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? (l10n?.clearFilter ?? 'لا توجد نتائج بحث')
                                  : (l10n?.noGuestsInDirectory ??
                                        'لا يوجد ضيوف في الدليل'),
                              style: AppTypography.bodyMd.copyWith(
                                color: mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, idx) {
                        final guest = filtered[idx];
                        final isSelected = _selectedIds.contains(guest.id);

                        return InkWell(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedIds.remove(guest.id);
                              } else {
                                _selectedIds.add(guest.id);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? group.displayColor.withValues(
                                      alpha: isDark ? 0.12 : 0.08,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? group.displayColor.withValues(alpha: 0.4)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: isSelected
                                      ? group.displayColor
                                      : (isDark
                                            ? AppColors.darkSurfaceElevated
                                            : AppColors.lightSurfaceElevated),
                                  foregroundColor: isSelected
                                      ? Colors.white
                                      : null,
                                  child: Text(
                                    guest.initials,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? Colors.white : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        guest.name,
                                        style: AppTypography.bodyMd.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        guest.phone,
                                        style: AppTypography.bodySm.copyWith(
                                          color: mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (guest.defaultCompanions > 0)
                                  Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.darkSurfaceElevated
                                          : AppColors.lightSurfaceElevated,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '+${guest.defaultCompanions}',
                                      style: AppTypography.labelSm.copyWith(
                                        color: mutedColor,
                                      ),
                                    ),
                                  ),
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: isSelected
                                      ? group.displayColor
                                      : mutedColor,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // 6. Sticky Save Button
            Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: keyboardInset > 0
                    ? 12
                    : 12 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: AppButton(
                label:
                    l10n?.saveMembersCount(_selectedIds.length) ??
                    'حفظ (${_selectedIds.length})',
                isLoading: _isSaving,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
