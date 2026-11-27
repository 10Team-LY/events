import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/presentation/wizard/widgets/staff_suggestion_card.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/staff/presentation/widgets/staff_picker_sheet.dart';

class Step2TeamView extends StatefulWidget {
  final VoidCallback onSaveDraftAndExit;

  const Step2TeamView({super.key, required this.onSaveDraftAndExit});

  @override
  State<Step2TeamView> createState() => _Step2TeamViewState();
}

class _Step2TeamViewState extends State<Step2TeamView> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initSuggestionsIfNeeded();
    });
  }

  Future<void> _initSuggestionsIfNeeded() async {
    final prov = context.read<EventWizardProvider>();
    if (prov.payload.staff.isNotEmpty) return;

    setState(() => _isLoading = true);
    try {
      final db = context.read<AppDatabase>();
      final staffList = await db.getStaffList();
      final allEvents = await db.getEvents();
      final assignments = await db.getMyAssignments();

      if (!mounted) return;

      prov.computeStaffSuggestionsLocal(
        staffList: staffList,
        allEvents: allEvents,
        existingAssignments: assignments,
      );
    } catch (_) {
      // Keep empty if local read fails
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _acceptAllSuggestions() {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.read<EventWizardProvider>();
    final updated = prov.payload.staff.map((s) {
      if (!s.hasConflict) {
        return s.copyWith(included: true);
      }
      return s;
    }).toList();

    for (final s in updated) {
      prov.updateStaffAssignment(s);
    }

    AppToast.success(
      context,
      isRtl
          ? 'تم قبول اقتراحات الفريق الخالية من التعارض'
          : 'Accepted non-conflicting staff suggestions',
    );
  }

  Future<void> _pickAdditionalStaff() async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.read<EventWizardProvider>();
    final existingIds = prov.payload.staff.map((e) => e.staffId).toSet();

    final picked = await StaffPickerSheet.showMulti(
      context,
      initialSelectedIds: existingIds,
      title: isRtl ? 'تعيين موظفين' : 'Assign Staff',
    );

    if (picked != null && mounted) {
      final newAssignments = <DraftStaffAssignment>[];
      for (final staff in picked) {
        if (!existingIds.contains(staff.id)) {
          final role = staff.defaultRole.isNotEmpty
              ? staff.defaultRole
              : 'gate_scanner';
          newAssignments.add(
            DraftStaffAssignment(
              staffId: staff.id,
              staffName: staff.fullName,
              staffPhone: staff.phone,
              role: role,
              capabilities: const ['scan_tickets', 'manual_checkin'],
              included: true,
            ),
          );
        }
      }
      for (final a in newAssignments) {
        prov.updateStaffAssignment(a);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.watch<EventWizardProvider>();
    final staffItems = prov.payload.staff;
    final includedCount = staffItems.where((i) => i.included).length;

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
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                ),
              ),
              if (staffItems.isNotEmpty)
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

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isRtl
                  ? 'فريق العمل المعين ($includedCount / ${staffItems.length})'
                  : 'Assigned Staff ($includedCount / ${staffItems.length})',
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

        if (staffItems.isEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.badge_outlined,
                  size: 40,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 8),
                Text(
                  isRtl ? 'لم يتم العثور على موظفين' : 'No staff members found',
                  style: AppTypography.bodyMd.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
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
          ...staffItems.map((item) {
            final cardItem = StaffAssignmentItem.fromDraft(item);
            return StaffSuggestionCard(
              key: ValueKey(item.staffId),
              item: cardItem,
              venueGates: const ['Gate 1', 'Gate 2', 'VIP Gate'],
              onToggleInclude: (val) {
                prov.toggleStaffIncluded(item.staffId);
              },
              onRoleChanged: (role) {
                prov.updateStaffAssignment(item.copyWith(role: role));
              },
              onGateChanged: (gate) {
                prov.updateStaffAssignment(item.copyWith(gateName: gate));
              },
              onCapabilitiesChanged: (caps) {
                prov.updateStaffAssignment(item.copyWith(capabilities: caps));
              },
            );
          }),
        ],

        const SizedBox(height: 24),

        AppButton(
          label: isRtl ? 'المتابعة إلى الضيوف' : 'Continue to Guests',
          onPressed: () => prov.nextStep(),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => prov.nextStep(),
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
            onPressed: () async {
              await prov.saveDraftNow();
              widget.onSaveDraftAndExit();
            },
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
