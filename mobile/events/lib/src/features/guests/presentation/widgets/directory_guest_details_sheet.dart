import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/models/directory_guest_model.dart';
import '../providers/directory_guests_provider.dart';

class DirectoryGuestDetailsSheet extends StatefulWidget {
  final DirectoryGuestModel guest;

  const DirectoryGuestDetailsSheet({super.key, required this.guest});

  static Future<void> show(BuildContext context, DirectoryGuestModel guest) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DirectoryGuestDetailsSheet(guest: guest),
    );
  }

  @override
  State<DirectoryGuestDetailsSheet> createState() =>
      _DirectoryGuestDetailsSheetState();
}

class _DirectoryGuestDetailsSheetState
    extends State<DirectoryGuestDetailsSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;
  late int _defaultCompanions;
  late Set<int> _selectedGroupIds;
  late bool _doNotMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.guest.name);
    _phoneController = TextEditingController(text: widget.guest.phone);
    _notesController = TextEditingController(text: widget.guest.notes);
    _defaultCompanions = widget.guest.defaultCompanions;
    _selectedGroupIds = widget.guest.groups.map((g) => g.id).toSet();
    _doNotMessage = widget.guest.doNotMessage;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _call() async {
    await ExternalLauncher.openPhone(widget.guest.phone, context: context);
  }

  Future<void> _whatsApp() async {
    await ExternalLauncher.openWhatsAppChat(
      widget.guest.phone,
      '',
      context: context,
    );
  }

  Future<void> _whatsAppCall() async {
    await ExternalLauncher.openWhatsAppCall(
      widget.guest.phone,
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final dirProv = context.watch<DirectoryGuestsProvider>();
    final mediaQuery = MediaQuery.of(context);

    final mutedColor = colors.textSecondary;
    final borderColor = colors.border;

    return Container(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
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
              const SizedBox(height: 16),

              // Header with Avatar and Quick Communication
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colors.accentContainer,
                    child: Text(
                      widget.guest.initials,
                      style: AppTypography.headlineSm.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.guest.name,
                          style: AppTypography.headlineSm.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.guest.phone,
                          style: AppTypography.bodySm.copyWith(
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.phone_outlined),
                    tooltip: l10n?.callGuestTooltip ?? 'Call',
                    onPressed: _call,
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    icon: const Icon(
                      Icons.chat_outlined,
                      color: Color(0xFF25D366),
                    ),
                    tooltip: l10n?.whatsAppGuestTooltip ?? 'WhatsApp',
                    onPressed: _whatsApp,
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    icon: const Icon(
                      Icons.phone_in_talk_outlined,
                      color: Color(0xFF25D366),
                    ),
                    tooltip: l10n?.whatsAppCallGuestTooltip ?? 'WhatsApp Call',
                    onPressed: _whatsAppCall,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Events attendance badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_available, size: 20, color: colors.accent),
                    const SizedBox(width: 8),
                    Text(
                      '${l10n?.eventsCountLabel ?? "عدد الفعاليات المشارك بها:"} ${widget.guest.eventsCount}',
                      style: AppTypography.labelMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 32, color: borderColor),

              // Form fields
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم الضيف *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n?.phoneLabel ?? 'رقم الجوال *',
                  prefixIcon: const Icon(Icons.phone_android_outlined),
                ),
              ),
              const SizedBox(height: 20),

              // Default Companions counter
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n?.defaultCompanions ?? 'المرافقون الافتراضيون',
                        style: AppTypography.bodyMd.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        l10n?.defaultCompanionsDesc ??
                            'العدد المعتاد للمرافقين عند دعوة هذا الضيف',
                        style: AppTypography.bodySm.copyWith(color: mutedColor),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton.outlined(
                        icon: const Icon(Icons.remove),
                        onPressed: _defaultCompanions > 0
                            ? () => setState(() => _defaultCompanions--)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '$_defaultCompanions',
                          style: AppTypography.bodyLg.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        icon: const Icon(Icons.add),
                        onPressed: () => setState(() => _defaultCompanions++),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Group selection chips
              Text(
                l10n?.assignGroups ?? 'التصنيفات والمجموعات',
                style: AppTypography.bodyMd.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (dirProv.groups.isEmpty)
                Text(
                  l10n?.noGroupsCreatedYet ??
                      'لا توجد مجموعات. أنشئ مجموعة من الشاشة الرئيسية.',
                  style: AppTypography.bodySm.copyWith(color: mutedColor),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: dirProv.groups.map((group) {
                    final isSelected = _selectedGroupIds.contains(group.id);
                    return FilterChip(
                      selected: isSelected,
                      label: Text(group.name),
                      avatar: CircleAvatar(
                        radius: 5,
                        backgroundColor: group.displayColor,
                      ),
                      selectedColor: group.displayColor.withValues(alpha: 0.2),
                      checkmarkColor: group.displayColor,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedGroupIds.add(group.id);
                          } else {
                            _selectedGroupIds.remove(group.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              const SizedBox(height: 20),

              // Notes
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات خاصة (اختياري)',
                  hintText: 'ملاحظات الحساسية الغذائية، تفضيلات الجلوس...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),

              // Do-Not-Message opt-out toggle
              Container(
                decoration: BoxDecoration(
                  color: _doNotMessage
                      ? colors.danger.withValues(alpha: 0.08)
                      : colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _doNotMessage
                        ? colors.danger.withValues(alpha: 0.4)
                        : borderColor,
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    value: _doNotMessage,
                    activeThumbColor: colors.danger,
                    onChanged: (val) => setState(() => _doNotMessage = val),
                    title: Text(
                      l10n?.doNotMessageLabel ?? 'إيقاف رسائل واتساب',
                      style: AppTypography.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      l10n?.doNotMessageSubtitle ??
                          'استبعاد الضيف من حملات الدعوات والتذكيرات عبر واتساب',
                      style: AppTypography.bodySm.copyWith(color: mutedColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n?.deleteBtn ?? 'حذف'),
                    onPressed: _confirmDelete,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: l10n?.continueAndUpdateBtn ?? 'حفظ التغييرات',
                      isLoading: _isSaving,
                      onPressed: _saveChanges,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty || phone.isEmpty) return;

    setState(() => _isSaving = true);
    final dirProv = context.read<DirectoryGuestsProvider>();
    final success = await dirProv.updateGuest(
      widget.guest.id,
      name: name,
      phone: phone,
      defaultCompanions: _defaultCompanions,
      notes: _notesController.text.trim(),
      doNotMessage: _doNotMessage,
      groupIds: _selectedGroupIds.toList(),
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        Navigator.of(context).pop();
        AppToast.success(
          context,
          AppLocalizations.of(context)?.guestUpdatedSuccess ??
              'تم تحديث بيانات الضيف',
        );
      } else {
        AppToast.error(context, dirProv.errorMessage ?? 'فشل التحديث');
      }
    }
  }

  void _confirmDelete() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.deleteGuestConfirmTitle ?? 'حذف الضيف من الدليل؟'),
        content: Text(
          l10n?.deleteGuestConfirmDesc ??
              'سيتم حذف جهة الاتصال من الدليل العام. سجلات حضوره في الفعاليات السابقة ستبقى محفوظة بأمان.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n?.cancelBtn ?? 'إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final dirProv = context.read<DirectoryGuestsProvider>();
              final success = await dirProv.deleteGuest(widget.guest.id);
              if (mounted) {
                if (success) {
                  Navigator.of(context).pop();
                  AppToast.success(
                    context,
                    l10n?.guestDeletedSuccess ?? 'تم حذف الضيف',
                  );
                } else {
                  AppToast.error(context, dirProv.errorMessage ?? 'فشل الحذف');
                }
              }
            },
            child: Text(l10n?.deleteBtn ?? 'حذف'),
          ),
        ],
      ),
    );
  }
}
