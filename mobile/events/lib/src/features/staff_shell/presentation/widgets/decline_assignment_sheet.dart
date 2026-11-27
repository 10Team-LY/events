import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/sync/outbox_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_keyboard_aware_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';

class DeclineAssignmentSheet extends StatefulWidget {
  final LocalEvent event;
  final LocalEventAssignment? assignment;

  const DeclineAssignmentSheet({
    super.key,
    required this.event,
    this.assignment,
  });

  static Future<bool?> show(
    BuildContext context, {
    required LocalEvent event,
    LocalEventAssignment? assignment,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          DeclineAssignmentSheet(event: event, assignment: assignment),
    );
  }

  @override
  State<DeclineAssignmentSheet> createState() => _DeclineAssignmentSheetState();
}

class _DeclineAssignmentSheetState extends State<DeclineAssignmentSheet> {
  String? _selectedReason = 'sick';
  final TextEditingController _noteController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _isUrgent {
    final now = DateTime.now();
    final diff = widget.event.date.difference(now);
    return diff.inHours < 24 && !diff.isNegative;
  }

  bool get _isBlocked {
    final status = widget.event.status.toLowerCase();
    return status == 'live' || status == 'finished' || status == 'cancelled';
  }

  Future<void> _handleSubmit() async {
    if (_selectedReason == null) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    // Destructive confirmation dialog
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: isArabic
          ? 'تأكيد الاعتذار عن الحضور'
          : 'Confirm Decline Assignment',
      message: isArabic
          ? 'هل أنت متأكد من الاعتذار؟ ستتم إزالة الفعالية من جدولك وسيتم إشعار المنظم فوراً.'
          : 'Are you sure you want to decline? The event will be removed from your cockpit and your organizer will be notified.',
      confirmLabel: isArabic ? 'تأكيد الاعتذار' : 'Decline',
      cancelLabel: isArabic ? 'تراجع' : 'Cancel',
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    try {
      final db = context.read<AppDatabase>();
      final outbox = context.read<OutboxService>();

      final reasonCode = _selectedReason!;
      final note = _noteController.text.trim();

      // 1. Enqueue Outbox mutation for offline-safety
      await outbox.enqueueMutation(
        endpoint: ApiConstants.eventMyAssignmentDecline(widget.event.id),
        httpMethod: 'POST',
        payload: {'reason_code': reasonCode, 'note': note},
      );

      // 2. Optimistic local update in Drift SQLite
      await db.declineAssignmentLocal(
        widget.event.id,
        reasonCode: reasonCode,
        note: note,
        staffId: widget.assignment?.staffId,
      );

      if (mounted) {
        AppToast.success(
          context,
          isArabic
              ? 'تم إرسال اعتذارك إلى المنظم'
              : 'Your decline has been sent to the organizer',
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        AppToast.error(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if (_isBlocked) {
      return _buildBlockedSheet(context, colors, isArabic);
    }

    final reasons = [
      {'code': 'sick', 'ar': 'مرض / صحي', 'en': 'Sick / Medical'},
      {'code': 'conflict', 'ar': 'تعارض مواعيد', 'en': 'Schedule Conflict'},
      {'code': 'transport', 'ar': 'مواصلات', 'en': 'Transport Issue'},
      {'code': 'family', 'ar': 'ظرف عائلي', 'en': 'Family Emergency'},
      {'code': 'other', 'ar': 'سبب آخر', 'en': 'Other Reason'},
    ];

    return AppKeyboardAwareSheet(
      title: isArabic ? 'الاعتذار عن الحضور' : 'Decline Assignment',
      subtitle: isArabic
          ? 'أخبر المنظم بسبب عدم تمكنك من الحضور ليتم ترتيب بديل'
          : 'Let your organizer know why you cannot make it so they can find a replacement',
      content: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Urgent notice banner if starting within 24h
            if (_isUrgent) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colors.warning,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'تنبيه: الفعالية تبدأ خلال أقل من 24 ساعة. سيتم إرسال إشعار عاجل إلى المنظم.'
                            : 'Notice: Event starts in less than 24h. An urgent alert will be dispatched to your organizer.',
                        style: TextStyle(
                          color: colors.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Reason chips title
            Text(
              isArabic ? 'سبب الاعتذار' : 'Decline Reason',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            // Wrap of reason chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: reasons.map((r) {
                final isSelected = _selectedReason == r['code'];
                return AppFilterChip(
                  label: isArabic ? r['ar']! : r['en']!,
                  isSelected: isSelected,
                  activeBackgroundColor: colors.danger,
                  activeTextColor: Colors.white,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedReason = r['code']);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Optional note input
            Text(
              isArabic
                  ? 'ملاحظة إضافية (اختياري)'
                  : 'Additional Note (Optional)',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              name: 'decline_note',
              controller: _noteController,
              hintText: isArabic
                  ? 'اكتب أي تفاصيل أخرى ترغب في مشاركتها مع المنظم...'
                  : 'Add any details you want to share with the organizer...',
              maxLines: 3,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      footer: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isArabic ? 'إلغاء' : 'Cancel',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: AppButton(
                label: isArabic ? 'تأكيد الاعتذار' : 'Submit Decline',
                variant: AppButtonVariant.destructive,
                isLoading: _isSubmitting,
                onPressed: _selectedReason != null && !_isSubmitting
                    ? _handleSubmit
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedSheet(
    BuildContext context,
    AppColors colors,
    bool isArabic,
  ) {
    return AppKeyboardAwareSheet(
      title: isArabic ? 'تعذر الاعتذار عبر التطبيق' : 'Decline Not Available',
      content: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.warning.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.info_outline_rounded,
                color: colors.warning,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isArabic
                  ? 'الفعالية جارية حالياً أو انتهت بالفعل. يرجى التواصل مباشرة مع المنظم للإبلاغ.'
                  : 'This event is currently live or has already ended. Please contact your organizer directly.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(isArabic ? 'اتصال بالمنظم' : 'Call Organizer'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      ExternalLauncher.openPhone(
                        '0910000000',
                        context: context,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      isArabic ? 'واتساب' : 'WhatsApp',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      ExternalLauncher.openWhatsAppChat(
                        '0910000000',
                        isArabic
                            ? 'مرحباً، أعتذر عن عدم تمكني من حضور وردية الفعالية: ${widget.event.title}'
                            : 'Hello, I will not be able to attend my shift for: ${widget.event.title}',
                        context: context,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
