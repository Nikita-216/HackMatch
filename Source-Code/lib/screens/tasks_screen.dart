import 'package:material_ui/material_ui.dart';

import '../models/submission_item.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../widgets/empty_state.dart';
import '../widgets/stat_tile.dart';
import '../widgets/status_badge.dart';
import '../widgets/submission_item_tile.dart';
import '../widgets/task_tile.dart';
import 'submission_item_sheet.dart';
import 'task_form_sheet.dart';

enum _TasksSection { tasks, progress, submissions }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TasksSection _section = _TasksSection.tasks;

  // Task filters
  String? _filterTeamId;
  String? _filterAssigneeId;
  String? _filterPriority;
  String? _filterStatus;
  bool _overdueOnly = false;
  bool _sortByDueDate = true;

  // Submission filter
  bool _requiredOnly = false;

  bool get _hasTaskFilters =>
      _filterTeamId != null ||
      _filterAssigneeId != null ||
      _filterPriority != null ||
      _filterStatus != null ||
      _overdueOnly;

  void _clearTaskFilters() {
    setState(() {
      _filterTeamId = null;
      _filterAssigneeId = null;
      _filterPriority = null;
      _filterStatus = null;
      _overdueOnly = false;
    });
  }

  Future<void> _confirmDeleteSubmission(
    BuildContext context,
    HackMatchStore store,
    SubmissionItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete deliverable?'),
        content: Text('Remove "${item.label}"?'),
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
    if (confirmed == true) {
      await store.deleteSubmissionItem(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final isSubmissions = _section == _TasksSection.submissions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks & Submissions'),
        actions: [
          if (_section == _TasksSection.tasks && _hasTaskFilters)
            TextButton(
              onPressed: _clearTaskFilters,
              child: const Text('Clear'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'tasks_add_fab',
        onPressed: () => isSubmissions
            ? SubmissionItemSheet.show(context)
            : TaskFormSheet.show(context),
        icon: const Icon(Icons.add),
        label: Text(isSubmissions ? 'Add Deliverable' : 'Add Task'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_TasksSection>(
                segments: const [
                  ButtonSegment(
                    value: _TasksSection.tasks,
                    label: Text('Tasks'),
                  ),
                  ButtonSegment(
                    value: _TasksSection.progress,
                    label: Text('Progress'),
                  ),
                  ButtonSegment(
                    value: _TasksSection.submissions,
                    label: Text('Deliverables'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (selection) =>
                    setState(() => _section = selection.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_section) {
              _TasksSection.tasks => _buildTasksTab(context, store),
              _TasksSection.progress => _buildProgressTab(context, store),
              _TasksSection.submissions => _buildSubmissionsTab(context, store),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTasksTab(BuildContext context, HackMatchStore store) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tasks = store.filterTasks(
      teamId: _filterTeamId,
      assigneeId: _filterAssigneeId,
      priority: _filterPriority,
      status: _filterStatus,
      overdueOnly: _overdueOnly,
      sortByDueDate: _sortByDueDate,
    );

    final assignedStudents = store.memberTaskProgressList.map((e) => e.student).toList();

    return Column(
      children: [
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              FilterChip(
                avatar: Icon(
                  _sortByDueDate ? Icons.schedule : Icons.flag_outlined,
                  size: 16,
                ),
                label: Text(_sortByDueDate ? 'Sort: Due date' : 'Sort: Priority'),
                selected: true,
                onSelected: (_) =>
                    setState(() => _sortByDueDate = !_sortByDueDate),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Overdue'),
                selected: _overdueOnly,
                onSelected: (selected) =>
                    setState(() => _overdueOnly = selected),
              ),
              const SizedBox(width: 8),
              for (final entry in const [
                ('todo', 'To Do'),
                ('in_progress', 'In Progress'),
                ('done', 'Completed'),
              ]) ...[
                FilterChip(
                  label: Text(entry.$2),
                  selected: _filterStatus == entry.$1,
                  onSelected: (selected) => setState(
                    () => _filterStatus = selected ? entry.$1 : null,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              for (final entry in const [
                ('high', 'High'),
                ('medium', 'Medium'),
                ('low', 'Low'),
              ]) ...[
                FilterChip(
                  label: Text(entry.$2),
                  selected: _filterPriority == entry.$1,
                  onSelected: (selected) => setState(
                    () => _filterPriority = selected ? entry.$1 : null,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        if (store.teams.isNotEmpty || assignedStudents.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final team in store.teams) ...[
                  ChoiceChip(
                    label: Text(team.name),
                    selected: _filterTeamId == team.id,
                    visualDensity: VisualDensity.compact,
                    onSelected: (selected) => setState(
                      () => _filterTeamId = selected ? team.id : null,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                for (final student in assignedStudents) ...[
                  ChoiceChip(
                    label: Text(student.name.split(' ').first),
                    selected: _filterAssigneeId == student.id,
                    visualDensity: VisualDensity.compact,
                    onSelected: (selected) => setState(
                      () => _filterAssigneeId = selected ? student.id : null,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Text(
                '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'}',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (store.overdueTaskCount() > 0)
                StatusBadge(
                  label: '${store.overdueTaskCount()} overdue',
                  color: colors.error,
                  icon: Icons.warning_amber_rounded,
                ),
            ],
          ),
        ),
        Expanded(
          child: tasks.isEmpty
              ? EmptyState(
                  icon: Icons.checklist_outlined,
                  title: 'No matching tasks',
                  message: _hasTaskFilters
                      ? 'Adjust or clear your filters to see more tasks.'
                      : 'Create your first hackathon task to track progress.',
                  actionLabel: _hasTaskFilters ? 'Clear filters' : 'Add Task',
                  onAction: _hasTaskFilters
                      ? _clearTaskFilters
                      : () => TaskFormSheet.show(context),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return TaskTile(
                      task: task,
                      hackathonTitle: store.hackathonTitle(task.hackathonId),
                      teamName: task.teamId != null
                          ? store.teamById(task.teamId!)?.name
                          : null,
                      assigneeName: task.assigneeId != null
                          ? store.studentById(task.assigneeId!)?.name
                          : null,
                      onTap: () => AppRoutes.openTaskDetail(context, task.id),
                      onToggleDone: () => store.toggleTaskDone(task.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildProgressTab(BuildContext context, HackMatchStore store) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final completionPct = (store.overallTaskCompletion * 100).round();
    final overdueCount = store.overdueTaskCount();
    final teamProgress = store.teamTaskProgressList;
    final memberProgress = store.memberTaskProgressList;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Overall Completion',
                      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    Text(
                      '$completionPct%',
                      style: textTheme.titleLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: store.overallTaskCompletion,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(999),
                ),
                const SizedBox(height: 8),
                Text(
                  '${store.completedTaskCount} of ${store.totalTaskCount} tasks completed',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.5,
          children: [
            StatTile(
              icon: Icons.check_circle_outline,
              label: 'Completed',
              value: '${store.completedTaskCount}',
              accentColor: Colors.green.shade700,
            ),
            StatTile(
              icon: Icons.timelapse,
              label: 'In Progress',
              value: '${store.inProgressTaskCount}',
              accentColor: colors.primary,
            ),
            StatTile(
              icon: Icons.radio_button_unchecked,
              label: 'Pending (To Do)',
              value: '${store.pendingTaskCount}',
              accentColor: Colors.orange.shade800,
            ),
            StatTile(
              icon: Icons.warning_amber_rounded,
              label: 'Overdue',
              value: '$overdueCount',
              accentColor: colors.error,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Team Completion',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (teamProgress.isEmpty)
          Text(
            'No teams created yet.',
            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          )
        else
          for (final tp in teamProgress)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tp.team.name,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${(tp.completionRatio * 100).round()}%',
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.secondary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: tp.completionRatio,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(999),
                        color: colors.secondary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${tp.completed}/${tp.total} done • ${tp.inProgress} in progress • ${tp.pending} pending${tp.overdue > 0 ? ' • ${tp.overdue} overdue' : ''}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        const SizedBox(height: 12),
        Text(
          'Member Progress',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (memberProgress.isEmpty)
          Text(
            'Assign tasks to team members to see individual progress.',
            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          )
        else
          for (final mp in memberProgress)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              mp.student.name,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${mp.completed}/${mp.total} done',
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: mp.completionRatio,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildSubmissionsTab(BuildContext context, HackMatchStore store) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final items = store.submissionItems
        .where((item) => !_requiredOnly || item.isRequired)
        .toList();
    final readinessPct = (store.submissionReadiness * 100).round();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Submission Readiness',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      StatusBadge(
                        label: '$readinessPct%',
                        color: readinessPct == 100
                            ? Colors.green.shade700
                            : colors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: store.submissionReadiness,
                    borderRadius: BorderRadius.circular(999),
                    minHeight: 8,
                    color: readinessPct == 100
                        ? Colors.green.shade700
                        : colors.primary,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${store.completedRequiredSubmissions} of ${store.totalRequiredSubmissions} required deliverables complete',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      FilterChip(
                        label: const Text('Required only'),
                        selected: _requiredOnly,
                        visualDensity: VisualDensity.compact,
                        onSelected: (selected) =>
                            setState(() => _requiredOnly = selected),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? EmptyState(
                  icon: Icons.upload_file_outlined,
                  title: 'No deliverables yet',
                  message: 'Track GitHub repos, demo videos, pitch decks, and deployment links.',
                  actionLabel: 'Add Deliverable',
                  onAction: () => SubmissionItemSheet.show(context),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return SubmissionItemTile(
                      item: item,
                      hackathonTitle: store.hackathonTitle(item.hackathonId),
                      teamName: item.teamId != null
                          ? store.teamById(item.teamId!)?.name
                          : null,
                      onToggleCompleted: () => store.toggleSubmissionItem(item.id),
                      onEdit: () =>
                          SubmissionItemSheet.show(context, existing: item),
                      onDelete: () =>
                          _confirmDeleteSubmission(context, store, item),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
