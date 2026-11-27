import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/models/staff_shift_model.dart';
import '../../data/models/task_model.dart';
import '../providers/dashboard_provider.dart';

class TasksAndShiftDialog extends StatelessWidget {
  final bool isStaff;
  final StaffShiftModel? shift;
  final List<TaskModel> tasks;

  const TasksAndShiftDialog({
    super.key,
    required this.isStaff,
    this.shift,
    required this.tasks,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isStaff,
    StaffShiftModel? shift,
    required List<TaskModel> tasks,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) =>
          TasksAndShiftDialog(isStaff: isStaff, shift: shift, tasks: tasks),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final borderCol = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    final completedCount = tasks.where((t) => t.isCompleted).length;

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isStaff ? Icons.badge_rounded : Icons.task_alt_rounded,
                      color: const Color(0xFF8B6BF7),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isStaff ? 'My Shift & Tasks' : 'Event Tasks & Duties',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: borderCol, height: 1),
            const SizedBox(height: 12),

            // Staff shift card if staff
            if (isStaff && shift != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF3A3B3C)
                      : const Color(0xFFF0F2F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderCol),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Gate: ${shift!.gateName}',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF00B894,
                            ).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            shift!.isOngoing ? 'ACTIVE NOW' : 'SCHEDULED',
                            style: const TextStyle(
                              color: Color(0xFF00B894),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Hours: ${shift!.startTime.hour}:${shift!.startTime.minute.toString().padLeft(2, '0')} - ${shift!.endTime.hour}:${shift!.endTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(color: textSecondary, fontSize: 12),
                    ),
                    if (shift!.instructions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Instructions: ${shift!.instructions}',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Tasks header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Assigned Checklist',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$completedCount/${tasks.length} Done',
                  style: TextStyle(color: textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Tasks list
            if (tasks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No tasks currently assigned.',
                    style: TextStyle(color: textSecondary, fontSize: 13),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) =>
                      Divider(color: borderCol, height: 8),
                  itemBuilder: (ctx, index) {
                    final task = tasks[index];
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF8B6BF7),
                      value: task.isCompleted,
                      title: Text(
                        task.title,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 13,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: task.dueDate != null
                          ? Text(
                              'Due: ${task.dueDate!.day}/${task.dueDate!.month} ${task.dueDate!.hour}:${task.dueDate!.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: task.isOverdue
                                    ? const Color(0xFFE74C3C)
                                    : textSecondary,
                                fontSize: 11,
                              ),
                            )
                          : null,
                      onChanged: (val) {
                        if (val != null) {
                          context.read<DashboardProvider>().toggleTask(
                            task.id,
                            val,
                          );
                        }
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
