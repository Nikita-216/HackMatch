import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/task_item.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/status_badge.dart';
import 'task_form_sheet.dart';

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  Future<void> _confirmDelete(
    BuildContext context,
    HackMatchStore store,
    TaskItem task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Remove "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await store.deleteTask(task.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final task = store.taskById(taskId);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task Details')),
        body: const Center(child: Text('This task is no longer available.')),
      );
    }

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final overdue = task.isOverdue();
    final team = task.teamId != null ? store.teamById(task.teamId!) : null;
    final assignee =
        task.assigneeId != null ? store.studentById(task.assigneeId!) : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          IconButton(
            tooltip: 'Edit task',
            onPressed: () => TaskFormSheet.show(context, existing: task),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete task',
            onPressed: () => _confirmDelete(context, store, task),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          if (overdue)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: colors.onErrorContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Overdue — ${Formatters.taskDueLabel(task.dueDate, isDone: task.isDone)}',
                      style: textTheme.labelLarge?.copyWith(
                        color: colors.onErrorContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusBadge(label: task.categoryLabel, color: colors.primary),
                      StatusBadge(
                        label: task.priorityLabel,
                        color: task.priority == 'high'
                            ? Colors.red.shade600
                            : task.priority == 'medium'
                                ? Colors.orange.shade800
                                : colors.primary,
                      ),
                      StatusBadge(
                        label: task.statusLabel,
                        color: task.isDone
                            ? Colors.green.shade700
                            : colors.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    task.title,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (task.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(task.description, style: textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final status in AppConstants.taskStatuses)
                        ChoiceChip(
                          label: Text(
                            status == 'done'
                                ? 'Completed'
                                : status == 'in_progress'
                                    ? 'In Progress'
                                    : 'To Do',
                          ),
                          selected: task.status == status,
                          onSelected: (_) => store.setTaskStatus(task.id, status),
                        ),
                    ],
                  ),
                  const Divider(height: 22),
                  Text(
                    'Priority',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final prio in AppConstants.taskPriorities)
                        ChoiceChip(
                          label: Text(
                            prio == 'high'
                                ? 'High'
                                : prio == 'medium'
                                    ? 'Medium'
                                    : 'Low',
                          ),
                          selected: task.priority == prio,
                          onSelected: (_) => store.updateTask(
                            task.copyWith(priority: prio),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Hackathon'),
                  subtitle: Text(store.hackathonTitle(task.hackathonId)),
                  onTap: () =>
                      AppRoutes.openHackathonDetail(context, task.hackathonId),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Team'),
                  subtitle: Text(team?.name ?? 'Solo / Unassigned'),
                  onTap: team != null
                      ? () => AppRoutes.openTeamDetail(context, team.id)
                      : null,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Assignee'),
                  subtitle: Text(assignee?.name ?? 'Unassigned'),
                  onTap: assignee != null
                      ? () => AppRoutes.openStudentProfile(context, assignee.id)
                      : null,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.calendar_today_outlined,
                    color: overdue ? colors.error : null,
                  ),
                  title: const Text('Due Date'),
                  subtitle: Text(
                    task.dueDate != null
                        ? '${Formatters.fullDate(task.dueDate!)} (${Formatters.taskDueLabel(task.dueDate, isDone: task.isDone)})'
                        : 'No due date set',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
