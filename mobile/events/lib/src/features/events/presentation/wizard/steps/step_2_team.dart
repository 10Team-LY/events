import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_picker_sheet.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import '../widgets/staff_suggestion_card.dart';

class Step2TeamView extends StatefulWidget {
  final EventSummaryModel currentEvent;
  final ValueChanged<EventSummaryModel> onEventUpdated;
  final VoidCallback onContinue;
  final VoidCallback onSkip;
  final VoidCallback onSaveDraftAndExit;

  const Step2TeamView({
    super.key,
    required this.currentEvent,
    required this.onEventUpdated,
    required this.onContinue,
    required this.onSkip,
    required this.onSaveDraftAndExit,
  });

  @override
  State<Step2TeamView> createState() => _Step2TeamViewState();
}

class _Step2TeamViewState extends State<Step2TeamView> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<StaffAssignmentItem> _staffItems = [];

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    setState(() => _isLoading = true);
    try {
      final repo = context.read<EventsRepository>();
      final suggestions = await repo.fetchStaffSuggestions(widget.currentEvent.id);

      if (!mounted) return;

      final items = suggestions
          .map((s) => StaffAssignmentItem.fromSuggestion(s))
          .toList();

      setState(() {
        _staffItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  void _acceptAllSuggestions() {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    setState(() {
      for (final item in _staffItems) {
        if (!item.isConflict) {
          item.isIncluded = true;
        }
      }
    });
    AppToast.success(
      context,
      isRtl ? 'تم قبول اقتراحات الفريق الخالية من التعارض' : 'Accepted non-conflicting staff suggestions',
    );
  }

  Future<void> _pickAdditionalStaff() async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final existingIds = _staffItems.map((e) => e.staffId).toSet();
    final picked = await StaffPickerSheet.showMulti(
      context,
      initialSelectedIds: existingIds,
      title: isRtl ? 'تعيين موظفين' : 'Assign Staff',
    );

    if (picked != null && mounted) {
      setState(() {
        for (final staff in picked) {
          if (!existingIds.contains(staff.id)) {
            _staffItems.add(StaffAssignmentItem(
              staffId: staff.id,
              fullName: staff.fullName,
              phone: staff.phone,
              email: staff.email,
              isIncluded: true,
              role: staff.defaultRole.isNotEmpty ? staff.defaultRole : 'gate_scanner',
              capabilities: ['scan_tickets', 'manual_checkin'],
            ));
          }
        }
      });
    }
  }

  Future<void> _saveStaffAssignments({required int nextStep, required VoidCallback onDone}) async {
    setState(() => _isSaving = true);

    try {
      final repo = context.read<EventsRepository>();
      final activeItems = _staffItems
          .where((i) => i.isIncluded)
          .map((i) => i.toApiPayload())
          .toList();

      await repo.updateEventStaff(widget.currentEvent.id, activeItems);

      if (mounted) {
        context.read<StaffProvider>().refreshStaff();
      }

      // Update event wizard step
      final updated = await repo.updateEvent(widget.currentEvent.id, {
        'wizard_step': nextStep,
      });

      widget.onEventUpdated(updated);
      onDone();
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final venueGates = widget.currentEvent.venue?.gates ?? [];
    final includedCount = _staffItems.where((i) => i.isIncluded).length;

    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome, color: colors.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isRtl
                      ? 'اقتراحات بناءً على أدوار الفريق الافتراضية. يمكنك القبول أو التخصيص.'
                      : 'Suggested based on staff default roles. Accept or customize.',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              if (_staffItems.isNotEmpty)
                TextButton(
                  onPressed: _acceptAllSuggestions,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: colors.accent,
                  ),
                  child: Text(isRtl ? 'قبول الكل' : 'Accept All'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Header with count & Add Staff button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isRtl
                  ? 'فريق العمل المعين ($includedCount / ${_staffItems.length})'
                  : 'Assigned Staff ($includedCount / ${_staffItems.length})',
              style: AppTypography.bodyMd.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: _pickAdditionalStaff,
              icon: const Icon(Icons.person_add_outlined, size: 16),
              label: Text(isRtl ? 'إضافة موظف' : 'Add Staff'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: colors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Staff cards list or empty state
        if (_staffItems.isEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Icon(Icons.badge_outlined, size: 40, color: colors.textSecondary),
                const SizedBox(height: 8),
                Text(
                  isRtl ? 'لم يتم العثور على موظفين' : 'No staff members found',
                  style: AppTypography.bodyMd.copyWith(color: colors.textPrimary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  isRtl
                      ? 'يمكنك إضافة أعضاء إلى فريقك أو تخطي هذه الخطوة حالياً.'
                      : 'You can add staff to your team or skip this step for now.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: isRtl ? 'إضافة عضو فريق' : 'Add Staff Member',
                  onPressed: _pickAdditionalStaff,
                ),
              ],
            ),
          ),
        ] else ...[
          ..._staffItems.map((item) => StaffSuggestionCard(
                key: ValueKey(item.staffId),
                item: item,
                venueGates: venueGates,
                onToggleInclude: (val) => setState(() => item.isIncluded = val),
                onRoleChanged: (role) => setState(() => item.role = role),
                onGateChanged: (gate) => setState(() => item.gateName = gate),
                onCapabilitiesChanged: (caps) => setState(() => item.capabilities = caps),
              )),
        ],

        const SizedBox(height: 24),

        // Primary Action
        AppButton(
          label: isRtl ? 'المتابعة إلى الضيوف' : 'Continue to Guests',
          isLoading: _isSaving,
          onPressed: () => _saveStaffAssignments(
            nextStep: 3,
            onDone: widget.onContinue,
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: _isSaving ? null : widget.onSkip,
            child: Text(
              isRtl ? 'تخطي الآن' : 'Skip for now',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _isSaving
                ? null
                : () => _saveStaffAssignments(
                      nextStep: 2,
                      onDone: widget.onSaveDraftAndExit,
                    ),
            child: Text(
              isRtl ? 'حفظ كمسودة وخروج' : 'Save draft & exit',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
