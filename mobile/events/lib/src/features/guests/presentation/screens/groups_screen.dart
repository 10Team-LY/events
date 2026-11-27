import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/models/directory_guest_model.dart';
import '../providers/directory_guests_provider.dart';
import '../widgets/group_members_selector_sheet.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  static const List<Map<String, dynamic>> _kColorOptions = [
    {'name': 'amber', 'color': Color(0xFFD97706), 'label': 'Amber / كهرماني'},
    {'name': 'emerald', 'color': Color(0xFF059669), 'label': 'Emerald / زمردي'},
    {'name': 'indigo', 'color': Color(0xFF4F46E5), 'label': 'Indigo / نيلي'},
    {'name': 'purple', 'color': Color(0xFF7C3AED), 'label': 'Purple / بنفسجي'},
    {'name': 'rose', 'color': Color(0xFFE11D48), 'label': 'Rose / وردي'},
    {'name': 'cyan', 'color': Color(0xFF0891B2), 'label': 'Cyan / تركواز'},
    {'name': 'orange', 'color': Color(0xFFEA580C), 'label': 'Orange / برتقالي'},
    {'name': 'blue', 'color': Color(0xFF2563EB), 'label': 'Blue / أزرق'},
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final dirProv = context.watch<DirectoryGuestsProvider>();

    final mutedColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n?.groupsTitle ?? 'المجموعات والتصنيفات'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: l10n?.addGroup ?? 'إضافة مجموعة',
            onPressed: () => _showGroupDialog(context),
          ),
        ],
      ),
      body: dirProv.groups.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.folder_shared_outlined,
                      size: 64,
                      color: mutedColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n?.noGroupsYet ?? 'لا توجد مجموعات بعد',
                      style: AppTypography.headlineSm.copyWith(
                        color: mutedColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n?.noGroupsDesc ??
                          'قم بتنظيم ضيوفك في مجموعات مثل VIP، العائلة، الإعلام',
                      style: AppTypography.bodySm.copyWith(color: mutedColor),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      label: l10n?.createGroup ?? 'إنشاء مجموعة جديدة',
                      icon: Icons.add,
                      onPressed: () => _showGroupDialog(context),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: dirProv.groups.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final group = dirProv.groups[index];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: borderColor),
                  ),
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightSurface,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    onTap: () =>
                        GroupMembersSelectorSheet.show(context, group: group),
                    leading: CircleAvatar(
                      backgroundColor: group.displayColor.withValues(
                        alpha: 0.15,
                      ),
                      child: Icon(Icons.group, color: group.displayColor),
                    ),
                    title: Text(
                      group.name,
                      style: AppTypography.bodyLg.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (group.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            group.description,
                            style: AppTypography.bodySm.copyWith(
                              color: mutedColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              '${group.memberCount} ${l10n?.membersCount ?? "أعضاء"}',
                              style: AppTypography.labelSm.copyWith(
                                color: group.displayColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => GroupMembersSelectorSheet.show(
                                context,
                                group: group,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.person_add_alt_1_outlined,
                                      size: 14,
                                      color: group.displayColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      l10n?.manageGroupMembers ??
                                          'تحديد الضيوف',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: group.displayColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (val) {
                        if (val == 'members') {
                          GroupMembersSelectorSheet.show(context, group: group);
                        } else if (val == 'edit') {
                          _showGroupDialog(context, group: group);
                        } else if (val == 'delete') {
                          _confirmDeleteGroup(context, group);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'members',
                          child: Row(
                            children: [
                              Icon(
                                Icons.person_add_alt_1_outlined,
                                color: group.displayColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(l10n?.manageGroupMembers ?? 'تحديد الضيوف'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              const Icon(Icons.edit_outlined, size: 20),
                              const SizedBox(width: 8),
                              Text(l10n?.editGroup ?? 'تعديل'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n?.deleteBtn ?? 'حذف',
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _showGroupDialog(BuildContext context, {GuestGroupModel? group}) {
    final nameCtrl = TextEditingController(text: group?.name ?? '');
    final descCtrl = TextEditingController(text: group?.description ?? '');
    String selectedColor = group?.color ?? 'amber';

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final l10n = AppLocalizations.of(context);
            return AlertDialog(
              title: Text(
                group == null
                    ? (l10n?.createGroup ?? 'إنشاء مجموعة جديدة')
                    : (l10n?.editGroup ?? 'تعديل المجموعة'),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n?.groupName ?? 'اسم المجموعة *',
                        hintText: 'VIP, Family, Speakers...',
                      ),
                      autofocus: true,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'الوصف (اختياري)',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n?.colorTag ?? 'لون التصنيف',
                      style: AppTypography.labelMd.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _kColorOptions.map((opt) {
                        final colorName = opt['name'] as String;
                        final colorVal = opt['color'] as Color;
                        final isSelected = selectedColor == colorName;
                        return InkWell(
                          onTap: () =>
                              setDialogState(() => selectedColor = colorName),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: colorVal,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(color: Colors.white, width: 3)
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: colorVal.withValues(alpha: 0.6),
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 20,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    if (group != null) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.person_add_alt_1_outlined),
                          label: Text(
                            '${l10n?.manageGroupMembers ?? "تحديد ضيوف المجموعة"} (${group.memberCount})',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: group.displayColor,
                            side: BorderSide(color: group.displayColor),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(dialogCtx).pop();
                            GroupMembersSelectorSheet.show(
                              context,
                              group: group,
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(l10n?.cancelBtn ?? 'إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;

                    final dirProv = context.read<DirectoryGuestsProvider>();
                    if (group == null) {
                      final created = await dirProv.createGroup(
                        name,
                        selectedColor,
                        descCtrl.text.trim(),
                      );
                      if (context.mounted) {
                        Navigator.of(dialogCtx).pop();
                        if (created != null) {
                          AppToast.success(
                            context,
                            l10n?.groupCreatedSuccess ??
                                'تم إنشاء المجموعة بنجاح',
                          );
                          GroupMembersSelectorSheet.show(
                            context,
                            group: created,
                          );
                        }
                      }
                    } else {
                      final success = await dirProv.updateGroup(
                        group.id,
                        name,
                        selectedColor,
                        descCtrl.text.trim(),
                      );
                      if (context.mounted) {
                        Navigator.of(dialogCtx).pop();
                        if (success) {
                          AppToast.success(
                            context,
                            l10n?.groupUpdatedSuccess ?? 'تم تحديث المجموعة',
                          );
                        }
                      }
                    }
                  },
                  child: Text(l10n?.continueAndUpdateBtn ?? 'حفظ'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteGroup(
    BuildContext context,
    GuestGroupModel group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirm = await AppConfirmationDialog.show(
      context,
      title: l10n?.deleteGroupConfirmTitle ?? 'حذف المجموعة؟',
      message:
          l10n?.deleteGroupConfirmDesc ??
          'حذف المجموعة لن يحذف الضيوف الموجودين بداخلها. سيتم فقط إزالة تصنيفهم من هذه المجموعة.',
      confirmLabel: l10n?.deleteBtn ?? 'حذف',
      cancelLabel: l10n?.cancelBtn ?? 'إلغاء',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirm == true && context.mounted) {
      final dirProv = context.read<DirectoryGuestsProvider>();
      final success = await dirProv.deleteGroup(group.id);
      if (context.mounted && success) {
        AppToast.success(
          context,
          l10n?.groupDeletedSuccess ?? 'تم حذف المجموعة',
        );
      }
    }
  }
}
