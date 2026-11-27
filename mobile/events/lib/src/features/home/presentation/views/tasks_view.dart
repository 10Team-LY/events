import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/layout/shell_insets.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../providers/dashboard_provider.dart';

class TasksView extends StatelessWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF18191A) : const Color(0xFFF0F2F5);
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final dashProvider = context.watch<DashboardProvider>();
    final tasks = dashProvider.dashboardData?.myTasks ?? [];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          l10n.tasksHeader,
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        ),
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      body: dashProvider.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF8B6BF7)),
            )
          : tasks.isEmpty
          ? AppPullToRefresh(
              wrapWithScrollable: true,
              onRefresh: () => dashProvider.refresh(),
              child: AppEmptyState(
                icon: Icons.task_alt_rounded,
                title: l10n.noTasksAssigned,
                description: l10n.noTasksAssignedDesc,
                padding: EdgeInsets.fromLTRB(
                  32,
                  32,
                  32,
                  context.shellInsets.navClearance,
                ),
                secondaryActionLabel: l10n.refreshTasksBtn,
                onSecondaryAction: () => dashProvider.refresh(),
              ),
            )
          : AppPullToRefresh(
              onRefresh: () => dashProvider.refresh(),
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  context.shellInsets.bottomInset,
                ),
                itemCount: tasks.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (ctx, index) {
                  final task = tasks[index];
                  final dueFormatted = task.dueDate != null
                      ? '${task.dueDate!.month}/${task.dueDate!.day} ${task.dueDate!.hour}:${task.dueDate!.minute.toString().padLeft(2, '0')}'
                      : 'No due date';

                  return InkWell(
                    onTap: () =>
                        dashProvider.toggleTask(task.id, !task.isCompleted),
                    borderRadius: BorderRadius.circular(16),
                    child: _buildTaskItem(
                      title: task.title,
                      assignedTo: 'Priority: ${task.priority.toUpperCase()}',
                      due: dueFormatted,
                      isCompleted: task.isCompleted,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      isDark: isDark,
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildTaskItem({
    required String title,
    required String assignedTo,
    required String due,
    required bool isCompleted,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            isCompleted
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isCompleted ? const Color(0xFF00B894) : textSecondary,
            size: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    color: isCompleted ? textSecondary : textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$assignedTo • Due: $due',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
