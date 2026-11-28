import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_stacked_bar.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../staff/presentation/providers/staff_provider.dart';
import '../../../staff/presentation/widgets/staff_picker_sheet.dart';

enum StaffTabFilter { all, accepted, declined, notSeen }

class EventStaffTab extends StatefulWidget {
  final int eventId;
  final EventSummaryModel? event;

  const EventStaffTab({super.key, required this.eventId, this.event});

  @override
  State<EventStaffTab> createState() => _EventStaffTabState();
}

class _EventStaffTabState extends State<EventStaffTab> {
  StaffTabFilter _currentFilter = StaffTabFilter.all;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final db = context.watch<AppDatabase>();

    return StreamBuilder<List<EventStaffWithDetails>>(
      stream: db.watchEventStaff(widget.eventId),
      builder: (context, snapshot) {
        final joined = snapshot.data ?? [];
        final assignments = joined.map((e) {
          final a = e.assignment;
          if (a.staffName.isEmpty || a.staffPhone.isEmpty) {
            return a.copyWith(
              staffName: a.staffName.isEmpty ? e.displayName : a.staffName,
              staffPhone: a.staffPhone.isEmpty ? e.phone : a.staffPhone,
            );
          }
          return a;
        }).toList();

        return StreamBuilder<List<LocalCheckInLog>>(
          stream: db.watchCheckInLogsForEvent(widget.eventId),
          builder: (context, logSnapshot) {
            final checkInLogs = logSnapshot.data ?? [];

            return StreamBuilder<List<LocalTask>>(
              stream: db.watchTasksForEvent(widget.eventId),
              builder: (context, taskSnapshot) {
                final tasks = taskSnapshot.data ?? [];

                return _buildContent(
                  context,
                  colors,
                  isArabic,
                  assignments,
                  checkInLogs,
                  tasks,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppColors colors,
    bool isArabic,
    List<LocalEventAssignment> assignments,
    List<LocalCheckInLog> checkInLogs,
    List<LocalTask> tasks,
  ) {
    if (assignments.isEmpty) {
      return AppPullToRefresh(
        onRefresh: () async {},
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 40),
            AppEmptyState(
              icon: Icons.badge_outlined,
              title: isArabic
                  ? 'لا يوجد موظفون مسندون لهذه الفعالية'
                  : 'No Staff Assigned to this Event',
              description: isArabic
                  ? 'يمكنك إضافة موظفين وتوزيعهم على البوابات والورديات.'
                  : 'Assign gate scanners, ushers, and supervisors to gates and shifts.',
              actionLabel: isArabic ? 'إضافة موظفين' : 'Assign Staff',
              onAction: () => _openAddStaffPicker(context),
            ),
          ],
        ),
      );
    }

    // Calculations
    final total = assignments.length;
    final accepted = assignments
        .where((a) => a.responseStatus == 'accepted')
        .length;
    final declined = assignments
        .where((a) => a.responseStatus == 'declined')
        .length;
    final seen = assignments.where((a) => a.seenAt != null).length;
    final notSeen = assignments
        .where((a) => a.seenAt == null && a.responseStatus != 'declined')
        .length;

    // Filter assignments
    List<LocalEventAssignment> filtered;
    switch (_currentFilter) {
      case StaffTabFilter.accepted:
        filtered = assignments
            .where((a) => a.responseStatus == 'accepted')
            .toList();
        break;
      case StaffTabFilter.declined:
        filtered = assignments
            .where((a) => a.responseStatus == 'declined')
            .toList();
        break;
      case StaffTabFilter.notSeen:
        filtered = assignments
            .where((a) => a.seenAt == null && a.responseStatus != 'declined')
            .toList();
        break;
      case StaffTabFilter.all:
        filtered = assignments;
        break;
    }

    return AppPullToRefresh(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 1. Staffing Summary Card with AppStackedBar
          _buildSummaryCard(
            context,
            colors,
            isArabic,
            total,
            accepted,
            declined,
            seen,
            notSeen,
          ),
          const SizedBox(height: 12),

          // 2. Coverage Warnings
          _buildCoverageWarnings(context, colors, isArabic, assignments),
          const SizedBox(height: 12),

          // 3. Filters
          _buildFilterBar(
            context,
            colors,
            isArabic,
            total,
            accepted,
            declined,
            notSeen,
          ),
          const SizedBox(height: 12),

          // 4. Staff List
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  isArabic
                      ? 'لا توجد نتائج مطابقة للتصفية'
                      : 'No staff match this filter',
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                ),
              ),
            )
          else
            ...filtered.map(
              (a) => _buildStaffItem(
                context,
                colors,
                isArabic,
                a,
                checkInLogs,
                tasks,
              ),
            ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    AppColors colors,
    bool isArabic,
    int total,
    int accepted,
    int declined,
    int seen,
    int notSeen,
  ) {
    return ElevatedFieldCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isArabic ? 'حالة جاهزية الفريق' : 'Team Readiness',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$total ${isArabic ? "أعضاء" : "members"}',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppStackedBar(
            confirmed: accepted,
            declined: declined,
            pending: notSeen,
            height: 8,
            borderRadius: 4,
            showLegend: false,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _buildMetricChip(
                colors,
                label: isArabic ? 'مؤكد' : 'Accepted',
                count: accepted,
                color: colors.success,
              ),
              const SizedBox(width: 8),
              _buildMetricChip(
                colors,
                label: isArabic ? 'اعتذر' : 'Declined',
                count: declined,
                color: colors.danger,
              ),
              const SizedBox(width: 8),
              _buildMetricChip(
                colors,
                label: isArabic ? 'اطلع' : 'Seen',
                count: seen,
                color: colors.accent,
              ),
              const SizedBox(width: 8),
              _buildMetricChip(
                colors,
                label: isArabic ? 'لم يرَه بعد' : 'Not seen',
                count: notSeen,
                color: colors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricChip(
    AppColors colors, {
    required String label,
    required int count,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverageWarnings(
    BuildContext context,
    AppColors colors,
    bool isArabic,
    List<LocalEventAssignment> assignments,
  ) {
    final active = assignments
        .where((a) => a.responseStatus == 'accepted')
        .toList();
    final urgentDeclines = assignments.where((a) {
      if (a.responseStatus != 'declined' || a.declinedAt == null) return false;
      if (widget.event == null) return false;
      final diff = widget.event!.date.difference(a.declinedAt!);
      return diff.inHours < 24 && !diff.isNegative;
    }).toList();

    // Check distinct gates with 0 active staff
    final allGates = assignments
        .map((a) => a.gateName)
        .where((g) => g.isNotEmpty)
        .toSet();
    final activeGates = active
        .map((a) => a.gateName)
        .where((g) => g.isNotEmpty)
        .toSet();
    final unstaffedGates = allGates.difference(activeGates);

    final List<Widget> warningWidgets = [];

    // 1. Urgent declines
    if (urgentDeclines.isNotEmpty) {
      warningWidgets.add(
        _buildWarningPill(
          colors,
          isUrgent: true,
          icon: Icons.error_outline_rounded,
          text: isArabic
              ? 'اعتذار عاجل: اعتذر ${urgentDeclines.length} من الموظفين قبل أقل من 24 ساعة من الفعالية!'
              : 'Urgent decline: ${urgentDeclines.length} staff member(s) declined < 24h before event!',
        ),
      );
    }

    // 2. Unstaffed gates
    for (final gate in unstaffedGates) {
      warningWidgets.add(
        _buildWarningPill(
          colors,
          isUrgent: true,
          icon: Icons.warning_amber_rounded,
          text: isArabic
              ? 'بوابة بدون تغطية: لا يوجد أي موظف نشط مسند إلى ($gate).'
              : 'Gate uncovered: ($gate) has zero active staff assigned.',
        ),
      );
    }

    // 3. Low scanner coverage
    final scanners = active
        .where(
          (a) =>
              a.role == 'gate_scanner' ||
              a.capabilities.contains('scan_tickets'),
        )
        .length;
    if (scanners < allGates.length && allGates.isNotEmpty) {
      warningWidgets.add(
        _buildWarningPill(
          colors,
          isUrgent: false,
          icon: Icons.info_outline_rounded,
          text: isArabic
              ? 'تنبيه تغطية: عدد الماسحين ($scanners) أقل من عدد البوابات (${allGates.length}).'
              : 'Coverage alert: $scanners scanners assigned across ${allGates.length} gates.',
        ),
      );
    }

    if (warningWidgets.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.success.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.success.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: colors.success,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              isArabic
                  ? 'التغطية مكتملة وجاهزة لجميع البوابات'
                  : 'All gates covered and ready',
              style: TextStyle(
                color: colors.success,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: warningWidgets
          .map(
            (w) => Padding(padding: const EdgeInsets.only(bottom: 6), child: w),
          )
          .toList(),
    );
  }

  Widget _buildWarningPill(
    AppColors colors, {
    required bool isUrgent,
    required IconData icon,
    required String text,
  }) {
    final color = isUrgent ? colors.danger : colors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(
    BuildContext context,
    AppColors colors,
    bool isArabic,
    int total,
    int accepted,
    int declined,
    int notSeen,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          AppFilterChip(
            label: isArabic ? 'الكل ($total)' : 'All ($total)',
            isSelected: _currentFilter == StaffTabFilter.all,
            onTap: () => setState(() => _currentFilter = StaffTabFilter.all),
          ),
          const SizedBox(width: 8),
          AppFilterChip(
            label: isArabic ? 'مؤكد ($accepted)' : 'Accepted ($accepted)',
            isSelected: _currentFilter == StaffTabFilter.accepted,
            activeBackgroundColor: colors.success,
            activeTextColor: Colors.white,
            onTap: () =>
                setState(() => _currentFilter = StaffTabFilter.accepted),
          ),
          const SizedBox(width: 8),
          AppFilterChip(
            label: isArabic ? 'اعتذر ($declined)' : 'Declined ($declined)',
            isSelected: _currentFilter == StaffTabFilter.declined,
            activeBackgroundColor: colors.danger,
            activeTextColor: Colors.white,
            onTap: () =>
                setState(() => _currentFilter = StaffTabFilter.declined),
          ),
          const SizedBox(width: 8),
          AppFilterChip(
            label: isArabic ? 'لم يرَه بعد ($notSeen)' : 'Not seen ($notSeen)',
            isSelected: _currentFilter == StaffTabFilter.notSeen,
            onTap: () =>
                setState(() => _currentFilter = StaffTabFilter.notSeen),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffItem(
    BuildContext context,
    AppColors colors,
    bool isArabic,
    LocalEventAssignment assignment,
    List<LocalCheckInLog> logs,
    List<LocalTask> tasks,
  ) {
    final staffLogs = logs
        .where((l) => l.staffId == assignment.staffId)
        .toList();
    final scansCount = staffLogs.length;
    final lastScan = staffLogs.firstOrNull?.timestamp;
    final staffTasks = tasks
        .where((t) => t.assignedToId == assignment.staffId && t.isCompleted)
        .length;

    // Online indicator: scanned within last 15 min
    final isOnline =
        lastScan != null && DateTime.now().difference(lastScan).inMinutes < 15;

    final isDeclined = assignment.responseStatus == 'declined';
    final isSeen = assignment.seenAt != null;

    final name = assignment.staffName.isNotEmpty
        ? assignment.staffName
        : 'Staff #${assignment.staffId}';
    final initial = name.isNotEmpty ? name.characters.first : 'S';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ElevatedFieldCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openStaffDetailsSheet(
            context,
            assignment,
            scansCount,
            staffTasks,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Avatar
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: colors.accent.withValues(alpha: 0.15),
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: colors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (isOnline)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colors.success,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.surface, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Status Chip
                          _buildStatusPill(
                            colors,
                            isArabic,
                            isDeclined,
                            isSeen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            assignment.role,
                            style: TextStyle(
                              color: colors.accent,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (assignment.gateName.isNotEmpty) ...[
                            Text(
                              ' • ',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              assignment.gateName,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (scansCount > 0 || staffTasks > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (scansCount > 0)
                              Text(
                                isArabic
                                    ? '$scansCount مسحة'
                                    : '$scansCount scans',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            if (scansCount > 0 && staffTasks > 0)
                              Text(
                                ' • ',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            if (staffTasks > 0)
                              Text(
                                isArabic
                                    ? '$staffTasks مهام'
                                    : '$staffTasks tasks done',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill(
    AppColors colors,
    bool isArabic,
    bool isDeclined,
    bool isSeen,
  ) {
    if (isDeclined) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: colors.danger.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          isArabic ? 'اعتذر' : 'Declined',
          style: TextStyle(
            color: colors.danger,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    if (isSeen) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: colors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          isArabic ? 'مؤكد (اطلع)' : 'Accepted (Seen)',
          style: TextStyle(
            color: colors.success,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.textSecondary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isArabic ? 'مؤكد (لم يرَه)' : 'Accepted',
        style: TextStyle(
          color: colors.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _openStaffDetailsSheet(
    BuildContext context,
    LocalEventAssignment assignment,
    int scansCount,
    int tasksCount,
  ) {
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDeclined = assignment.responseStatus == 'declined';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: colors.accent.withValues(alpha: 0.15),
                    child: Text(
                      assignment.staffName.isNotEmpty
                          ? assignment.staffName.characters.first
                          : 'S',
                      style: TextStyle(
                        color: colors.accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          assignment.staffName,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${assignment.role} • ${assignment.gateName.isNotEmpty ? assignment.gateName : (isArabic ? "بدون بوابة" : "No Gate")}',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Decline details if declined
              if (isDeclined) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.danger.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.cancel_outlined,
                            color: colors.danger,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isArabic
                                ? 'سبب الاعتذار: ${assignment.declineReasonCode ?? "غير محدد"}'
                                : 'Decline Reason: ${assignment.declineReasonCode ?? "Unspecified"}',
                            style: TextStyle(
                              color: colors.danger,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      if (assignment.declineNote != null &&
                          assignment.declineNote!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          assignment.declineNote!,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Actions: Call, WhatsApp, Re-notify, Replace, Remove (each icon clearly labeled)
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 8,
                  runSpacing: 12,
                  children: [
                    if (assignment.staffPhone.isNotEmpty) ...[
                      _buildSheetActionButton(
                        colors,
                        icon: Icons.call_rounded,
                        label: isArabic ? 'اتصال' : 'Call',
                        onTap: () {
                          Navigator.of(ctx).pop();
                          ExternalLauncher.openPhone(
                            assignment.staffPhone,
                            context: this.context,
                          );
                        },
                      ),
                      _buildSheetActionButton(
                        colors,
                        icon: Icons.chat_bubble_outline_rounded,
                        iconColor: const Color(0xFF25D366),
                        label: isArabic ? 'واتساب' : 'WhatsApp',
                        onTap: () {
                          Navigator.of(ctx).pop();
                          ExternalLauncher.openWhatsAppChat(
                            assignment.staffPhone,
                            '',
                            context: this.context,
                          );
                        },
                      ),
                    ],
                    _buildSheetActionButton(
                      colors,
                      icon: Icons.person_add_alt_1_rounded,
                      label: isArabic ? 'إضافة مجدداً' : 'Add again',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _handleRenotify(assignment.staffId);
                      },
                    ),
                    _buildSheetActionButton(
                      colors,
                      icon: Icons.swap_horiz_rounded,
                      label: isArabic ? 'استبدال' : 'Replace',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _handleReplaceStaff(assignment);
                      },
                    ),
                    _buildSheetActionButton(
                      colors,
                      icon: Icons.delete_outline_rounded,
                      iconColor: colors.danger,
                      labelColor: colors.danger,
                      label: isArabic ? 'إزالة' : 'Remove',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _handleRemoveStaff(assignment);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSheetActionButton(
    AppColors colors, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? labelColor,
  }) {
    final effectiveIconColor = iconColor ?? colors.accent;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 58, minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: effectiveIconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: effectiveIconColor),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: labelColor ?? colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleRenotify(int staffId) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    try {
      final result = await context.read<StaffProvider>().renotifyEventStaff(
        widget.eventId,
        [staffId],
        readd: true,
      );
      if (!mounted) return;
      if (result.renotifiedCount > 0) {
        AppToast.success(
          context,
          isArabic
              ? 'تمت إعادة إضافة الموظف وإشعاره بنجاح'
              : 'Staff re-added and notified successfully',
        );
      } else {
        AppToast.info(
          context,
          isArabic
              ? 'تم إشعار الموظف مسبقاً خلال الـ 5 دقائق الماضية'
              : 'Staff was already notified recently',
        );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    }
  }

  Future<void> _handleReplaceStaff(LocalEventAssignment oldAssignment) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final newStaff = await StaffPickerSheet.showSingle(
      context,
      title: isArabic ? 'اختر الموظف البديل' : 'Select Replacement Staff',
    );
    if (newStaff == null || !mounted) return;

    try {
      final db = context.read<AppDatabase>();
      final staffProvider = context.read<StaffProvider>();
      final currentAssignments = await db.getAssignmentsForEvent(
        widget.eventId,
      );
      final staffPayload = currentAssignments
          .where((a) => a.staffId != oldAssignment.staffId)
          .map(
            (a) => {
              'staff_id': a.staffId,
              'role': a.role,
              'gate_name': a.gateName,
              'capabilities': jsonDecode(a.capabilities),
            },
          )
          .toList();

      // Add replacement
      staffPayload.add({
        'staff_id': newStaff.id,
        'role': oldAssignment.role,
        'gate_name': oldAssignment.gateName,
        'replaced_staff_id': oldAssignment.staffId,
      });

      await staffProvider.replaceEventStaff(widget.eventId, staffPayload);

      if (mounted) {
        AppToast.success(
          context,
          isArabic ? 'تم استبدال الموظف بنجاح' : 'Staff replaced successfully',
        );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    }
  }

  Future<void> _handleRemoveStaff(LocalEventAssignment assignment) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: isArabic ? 'إزالة الموظف' : 'Remove Staff',
      message: isArabic
          ? 'هل أنت متأكد من إزالة ${assignment.staffName} من هذه الفعالية؟'
          : 'Are you sure you want to remove ${assignment.staffName} from this event?',
      confirmLabel: isArabic ? 'إزالة' : 'Remove',
      isDestructive: true,
    );

    if (confirmed != true || !mounted) return;

    try {
      final db = context.read<AppDatabase>();
      final staffProvider = context.read<StaffProvider>();
      final currentAssignments = await db.getAssignmentsForEvent(
        widget.eventId,
      );
      final staffPayload = currentAssignments
          .where((a) => a.staffId != assignment.staffId)
          .map(
            (a) => {
              'staff_id': a.staffId,
              'role': a.role,
              'gate_name': a.gateName,
              'capabilities': jsonDecode(a.capabilities),
            },
          )
          .toList();

      await staffProvider.replaceEventStaff(widget.eventId, staffPayload);

      if (mounted) {
        AppToast.success(
          context,
          isArabic
              ? 'تمت إزالة الموظف من الفعالية'
              : 'Staff removed from event',
        );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    }
  }

  Future<void> _openAddStaffPicker(BuildContext context) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final db = context.read<AppDatabase>();
    final staffProvider = context.read<StaffProvider>();
    final existing = await db.getAssignmentsForEvent(widget.eventId);
    if (!context.mounted) return;

    final selected = await StaffPickerSheet.showMulti(
      context,
      initialSelectedIds: existing.map((a) => a.staffId).toSet(),
    );
    if (selected == null || !context.mounted) return;

    try {
      await staffProvider.assignStaffToEvent(
        widget.eventId,
        selected.map((s) => s.id).toList(),
      );
      if (context.mounted) {
        AppToast.success(
          context,
          isArabic ? 'تمت إضافة الموظفين بنجاح' : 'Staff assigned successfully',
        );
      }
    } catch (e) {
      if (context.mounted) AppToast.error(context, ApiErrorParser.parse(e));
    }
  }
}
