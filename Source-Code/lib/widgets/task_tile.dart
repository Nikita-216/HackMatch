import 'package:material_ui/material_ui.dart';

import '../models/task_item.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.hackathonTitle,
    this.teamName,
    this.assigneeName,
    required this.onTap,
    required this.onToggleDone,
  });

  final TaskItem task;
  final String hackathonTitle;
  final String? teamName;
  final String? assigneeName;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final overdue = task.isOverdue();
    final priorityColor = switch (task.priority) {
      'high' => Colors.red.shade600,
      'medium' => Colors.orange.shade800,
      _ => colors.primary,
    };
    final statusColor = task.isDone
        ? Colors.green.shade700
        : overdue
            ? colors.error
            : task.isInProgress
                ? colors.primary
                : colors.outline;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: overdue
              ? colors.error.withValues(alpha: 0.55)
              : colors.outlineVariant.withValues(alpha: 0.4),
          width: overdue ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 10, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: task.isDone ? 'Mark as To Do' : 'Mark as Completed',
                onPressed: onToggleDone,
                icon: Icon(
                  task.isDone
                      ? Icons.check_circle
                      : task.isInProgress
                          ? Icons.timelapse
                          : Icons.radio_button_unchecked,
                  color: task.isDone
                      ? Colors.green.shade700
                      : overdue
                          ? colors.error
                          : task.isInProgress
                              ? colors.primary
                              : colors.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: task.isDone ? TextDecoration.lineThrough : null,
                        color: task.isDone ? colors.onSurfaceVariant : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        hackathonTitle,
                        ?teamName,
                      ].join(' • '),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          label: task.priorityLabel,
                          color: priorityColor,
                        ),
                        StatusBadge(
                          label: overdue ? 'Overdue' : task.statusLabel,
                          color: statusColor,
                          icon: overdue ? Icons.warning_amber_rounded : null,
                        ),
                        if (task.dueDate != null && !task.isDone)
                          StatusBadge(
                            label: Formatters.taskDueLabel(
                              task.dueDate,
                              isDone: task.isDone,
                            ),
                            color: overdue ? colors.error : colors.secondary,
                            icon: Icons.schedule,
                          ),
                        if (assigneeName != null)
                          StatusBadge(
                            label: assigneeName!,
                            color: colors.primary,
                            icon: Icons.person_outline,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
