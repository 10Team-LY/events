import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/utils/share_service.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/invitations/presentation/screens/invitation_designer_screen.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:events/src/routing/app_router.dart';

class Step5ReviewView extends StatelessWidget {
  final VoidCallback onPublished;

  const Step5ReviewView({super.key, required this.onPublished});

  void _showSuccessDialog(BuildContext context, EventSummaryModel event) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isEventPass = event.isEventPassMode;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.success.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_rounded,
                color: colors.success,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isRtl
                  ? 'تم إنشاء ونشر الفعالية بنجاح!'
                  : 'Event Created & Published!',
              style: AppTypography.headlineSm.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isRtl
                  ? 'فعاليتك "${event.title}" تم حفظها ومزامنتها بنجاح وهي جاهزة الآن.'
                  : 'Your event "${event.title}" has been created and synced successfully.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            if (isEventPass) ...[
              AppButton(
                label: l10n.sendCardToHostBtn,
                icon: Icons.send_rounded,
                onPressed: () async {
                  final db = context.read<AppDatabase>();
                  final share = context.read<ShareService>();
                  final passes = await db.getPassesForEvent(event.id);
                  if (!ctx.mounted || passes.isEmpty) return;
                  await share.sharePassCard(
                    ctx,
                    eventId: event.id,
                    passId: passes.first.id,
                    eventTitle: event.title,
                    eventDate: event.date,
                    venueName: event.venueName,
                    venueAddress: event.venueAddress,
                    invitationConfig: event.invitationConfig,
                  );
                },
              ),
              const SizedBox(height: 8),
              AppButton(
                label: l10n.openPassTabBtn,
                variant: AppButtonVariant.secondary,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onPublished();
                  try {
                    context.read<NavigationProvider>().setIndex(1);
                  } catch (_) {}
                  context.pushReplacement(
                    '/events/${event.id}',
                    extra: {'initialTabIndex': 1},
                  );
                },
              ),
            ] else ...[
              AppButton(
                label: l10n.openSendInvitationsBtn,
                icon: Icons.send_rounded,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onPublished();
                  try {
                    context.read<NavigationProvider>().setIndex(1);
                  } catch (_) {}
                  context.pushReplacement(
                    '/events/${event.id}',
                    extra: {'initialTabIndex': 4},
                  );
                },
              ),
              const SizedBox(height: 8),
              AppButton(
                label: isRtl ? 'الذهاب للفعالية' : 'Go to Event',
                variant: AppButtonVariant.secondary,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onPublished();
                  try {
                    context.read<NavigationProvider>().setIndex(1);
                  } catch (_) {}
                  context.pushReplacement('/events/${event.id}');
                },
              ),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onPublished();
                try {
                  context.read<NavigationProvider>().setIndex(1);
                } catch (_) {}
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(RouteNames.events);
                }
              },
              child: Text(
                isRtl ? 'العودة للفعاليات' : 'Back to Events',
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePublish(BuildContext context) async {
    final prov = context.read<EventWizardProvider>();
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final created = await prov.submitFinalAtomic(
      context,
      publish: true,
      onSuccess: () {},
    );

    if (created != null && context.mounted) {
      _showSuccessDialog(context, created);
    } else if (prov.errorMessage != null && context.mounted) {
      AppToast.error(context, prov.errorMessage!);
      if (prov.errorStep != null) {
        AppToast.warning(
          context,
          isRtl
              ? 'يرجى مراجعة وتصحيح الخطوة ${prov.errorStep! + 1}'
              : 'Please check and fix Step ${prov.errorStep! + 1}',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.watch<EventWizardProvider>();
    final payload = prov.payload;
    final isEventPass = prov.isEventPassMode;
    final invTemplate = payload.invitationConfig['template_id']?.toString();

    final venuesProv = context.watch<VenuesProvider>();
    final venue = venuesProv.allVenues
        .where((v) => v.id == payload.venueId)
        .firstOrNull;
    final venueCap = venue?.capacity;

    final totalStaff = payload.staff.where((s) => s.included).length;
    final totalGuests = payload.guests.length;
    final totalCompanions = payload.guests.fold<int>(
      0,
      (sum, g) => sum + g.allowedCompanions,
    );
    final totalPeople = totalGuests + totalCompanions;
    final seatedCount = payload.guests
        .where((g) => g.tableNumber != null && g.tableNumber!.isNotEmpty)
        .fold<int>(0, (sum, g) => sum + (1 + g.allowedCompanions));
    final unseatedCount = (totalPeople - seatedCount).clamp(0, totalPeople);
    final isOverCap = venueCap != null && totalPeople > venueCap;

    final dateFormatted = payload.date != null
        ? '${payload.date!.year}-${payload.date!.month.toString().padLeft(2, '0')}-${payload.date!.day.toString().padLeft(2, '0')}'
        : (isRtl ? 'غير محدد' : 'Not set');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section 1: Details & Venue
        _buildSectionCard(
          context,
          title: isRtl
              ? 'تفاصيل الحدث والجدول الزمني'
              : 'Event Details & Schedule',
          stepIndex: 0,
          children: [
            _buildRow(context, isRtl ? 'العنوان' : 'Title', payload.title),
            _buildRow(
              context,
              isRtl ? 'طريقة الدعوة' : 'Invitation Method',
              isEventPass
                  ? l10n.accessModePassName
                  : l10n.accessModeInvitesName,
            ),
            _buildRow(context, isRtl ? 'التاريخ' : 'Date', dateFormatted),
            if (payload.date != null && payload.endsAt != null)
              _buildRow(
                context,
                isRtl ? 'المدة' : 'Duration',
                isRtl
                    ? '${payload.endsAt!.difference(payload.date!).inHours} ساعات'
                    : '${payload.endsAt!.difference(payload.date!).inHours} hours',
              ),
            _buildRow(
              context,
              isRtl ? 'القاعة / المكان' : 'Venue',
              payload.venueName.isNotEmpty
                  ? payload.venueName
                  : (isRtl ? 'غير محدد' : 'None specified'),
            ),
            if (venueCap != null)
              _buildRow(
                context,
                isRtl ? 'السعة' : 'Capacity',
                isRtl ? '$venueCap مقعد' : '$venueCap seats',
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Section 2: Team
        _buildSectionCard(
          context,
          title: isRtl ? 'فريق العمل المعين' : 'Assigned Team',
          stepIndex: 1,
          children: [
            _buildRow(
              context,
              isRtl ? 'إجمالي الموظفين' : 'Total Staff',
              isRtl ? '$totalStaff موظف' : '$totalStaff staff members',
            ),
            if (totalStaff > 0) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: payload.staff.where((s) => s.included).map((s) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      s.gateName.isNotEmpty
                          ? '${s.staffName} · ${s.gateName}'
                          : s.staffName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colors.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 14,
                  color: colors.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isRtl
                        ? 'سيتم إشعار جميع الموظفين المسندين تلقائياً فور نشر الفعالية.'
                        : 'Assigned staff will be notified automatically on publish.',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Section 3 & 4: Mode-specific review
        if (isEventPass) ...[
          _buildSectionCard(
            context,
            title: l10n.wizardStepHostPassTitle,
            stepIndex: 2,
            logicalStep: WizardStepKey.hostPassOrGuests,
            children: [
              _buildRow(
                context,
                l10n.hostsSectionTitle,
                '${payload.hosts.length}',
              ),
              _buildRow(
                context,
                l10n.passQuotaLabel,
                payload.passConfig.quota != null
                    ? '${payload.passConfig.quota}'
                    : (venueCap != null ? '$venueCap' : '—'),
              ),
              _buildRow(
                context,
                l10n.separatePassPerHostLabel,
                payload.passConfig.separatePerHost
                    ? l10n.yesLabel
                    : l10n.cancelBtn,
              ),
              if (payload.hosts.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.noHostAddedWarning,
                    style: TextStyle(
                      color: colors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              if (venueCap != null &&
                  payload.passConfig.quota != null &&
                  payload.passConfig.quota! > venueCap)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.passQuotaAboveCapacityWarning(
                      payload.passConfig.quota!,
                      venueCap,
                    ),
                    style: TextStyle(
                      color: colors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ] else ...[
          // Section 3: Guests
          _buildSectionCard(
            context,
            title: isRtl ? 'الضيوف والتأكيدات' : 'Guests & RSVPs',
            stepIndex: 2,
            logicalStep: WizardStepKey.hostPassOrGuests,
            children: [
              _buildRow(
                context,
                isRtl ? 'المدعوون' : 'Invited Guests',
                isRtl ? '$totalGuests مدعو' : '$totalGuests contacts',
              ),
              _buildRow(
                context,
                isRtl ? 'إجمالي الحضور' : 'Total People',
                isRtl
                    ? '$totalPeople (مع المرافقين)'
                    : '$totalPeople (incl. companions)',
              ),
              if (isOverCap)
                Text(
                  isRtl
                      ? '⚠️ إجمالي الحضور يتجاوز سعة القاعة ($venueCap)'
                      : '⚠️ Total people exceed venue capacity ($venueCap)',
                  style: TextStyle(
                    color: colors.warning,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Section 4: Tables & Seating
          _buildSectionCard(
            context,
            title: isRtl ? 'الطاولات وتوزيع الجلوس' : 'Tables & Seating',
            stepIndex: 3,
            logicalStep: WizardStepKey.seating,
            children: [
              _buildRow(
                context,
                isRtl ? 'الطاولات' : 'Tables',
                isRtl
                    ? '${payload.tables.length} طاولة'
                    : '${payload.tables.length} tables generated',
              ),
              _buildRow(
                context,
                isRtl ? 'الضيوف الموزعون' : 'Seated Guests',
                isRtl
                    ? '$seatedCount / $totalPeople تم تسكينهم'
                    : '$seatedCount / $totalPeople seated',
              ),
              if (unseatedCount > 0)
                Text(
                  isRtl
                      ? '⚠️ $unseatedCount ضيف لم يتم توزيعهم بعد'
                      : '⚠️ $unseatedCount guests are not seated yet',
                  style: TextStyle(
                    color: colors.warning,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Optional / Primary Invitation Designer summary card (both modes)
        InkWell(
          onTap: () async {
            final res = await context.push<Map<String, dynamic>>(
              '/events/draft/invitation',
              extra: InvitationDesignerArgs(
                eventTitle: payload.title,
                eventDate: payload.date,
                venueName: payload.venueName,
                venueAddress: payload.venueAddress,
                accessMode: payload.accessMode,
                initialConfig: payload.invitationConfig,
              ),
            );
            if (res != null && context.mounted) {
              prov.updateInvitationConfig(res);
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: invTemplate != null
                  ? colors.accentContainer
                  : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: invTemplate != null ? colors.accent : colors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.palette_outlined, color: colors.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.designInvitationCardTitle,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        invTemplate != null
                            ? l10n.designInvitationCardConfigured(invTemplate)
                            : l10n.designInvitationCardUnconfigured,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.textSecondary),
              ],
            ),
          ),
        ),
        if (!isEventPass) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.infoContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.info),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_send_rounded, color: colors.info, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.personalInvitesDispatchReady,
                    style: TextStyle(color: colors.textPrimary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),

        AppButton(
          label: isRtl ? 'إنشاء ونشر الفعالية' : 'Create & Publish Event',
          isLoading: prov.isSubmitting,
          onPressed: () => _handlePublish(context),
        ),
      ],
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required int stepIndex,
    WizardStepKey? logicalStep,
    required List<Widget> children,
  }) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTypography.bodyMd.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  final prov = context.read<EventWizardProvider>();
                  if (logicalStep != null) {
                    prov.jumpToLogicalStep(logicalStep);
                  } else {
                    prov.jumpToStep(stepIndex);
                  }
                },
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  foregroundColor: colors.accent,
                ),
                child: Text(
                  isRtl ? 'تعديل' : 'Edit',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
