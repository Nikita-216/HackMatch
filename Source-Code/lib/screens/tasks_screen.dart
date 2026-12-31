import 'package:material_ui/material_ui.dart';

import '../providers/hackmatch_store.dart';
import '../widgets/status_badge.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tasks & Submissions')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            '${store.tasks.length} tasks & ${store.submissionItems.length} submission items loaded from SQLite. Full CRUD hub arrives in Milestone M5.',
            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Submission Readiness',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: store.submissionReadiness,
                    borderRadius: BorderRadius.circular(999),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${store.completedRequiredSubmissions} of ${store.totalRequiredSubmissions} required deliverables complete',
                    style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Upcoming Tasks',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final task in store.tasks.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(
                    task.isDone ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: task.isDone ? colors.secondary : colors.onSurfaceVariant,
                  ),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      decoration: task.isDone ? TextDecoration.lineThrough : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(store.hackathonTitle(task.hackathonId)),
                  trailing: StatusBadge(
                    label: task.priority.toUpperCase(),
                    color: task.priority == 'high'
                        ? Colors.red.shade600
                        : task.priority == 'medium'
                            ? Colors.orange.shade700
                            : colors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
