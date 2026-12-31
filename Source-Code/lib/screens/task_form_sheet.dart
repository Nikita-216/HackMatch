import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/task_item.dart';
import '../providers/hackmatch_store.dart';
import '../utils/formatters.dart';

class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({super.key, this.existing});

  final TaskItem? existing;

  static Future<bool?> show(BuildContext context, {TaskItem? existing}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TaskFormSheet(existing: existing),
    );
  }

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  String? _hackathonId;
  String? _teamId;
  String? _assigneeId;
  late String _category;
  late String _priority;
  late String _status;
  DateTime? _dueDate;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _hackathonId = e?.hackathonId;
    _teamId = e?.teamId;
    _assigneeId = e?.assigneeId;
    _category = e?.category ?? 'build';
    _priority = e?.priority ?? 'medium';
    _status = e?.status ?? 'todo';
    _dueDate = e?.dueDate != null ? DateTime.tryParse(e!.dueDate!) : null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _dueDate ?? now.add(const Duration(days: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = HackMatchScope.of(context);
    final selectedHackId = _hackathonId ??
        (store.hackathons.isNotEmpty ? store.hackathons.first.id : null);
    if (selectedHackId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a hackathon before creating tasks.')),
      );
      return;
    }

    setState(() => _saving = true);
    final existing = widget.existing;
    final task = TaskItem(
      id: existing?.id ?? 'task_${DateTime.now().microsecondsSinceEpoch}',
      hackathonId: selectedHackId,
      teamId: _teamId,
      assigneeId: _assigneeId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      priority: _priority,
      status: _status,
      dueDate: _dueDate != null ? Formatters.toIsoDate(_dueDate!) : null,
      createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
    );

    try {
      if (_isEditing) {
        await store.updateTask(task);
      } else {
        await store.addTask(task);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final hackathons = store.hackathons;
    final effectiveHackId = _hackathonId != null &&
            hackathons.any((h) => h.id == _hackathonId)
        ? _hackathonId
        : (hackathons.isNotEmpty ? hackathons.first.id : null);

    final teamsForHack = effectiveHackId != null
        ? store.teamsForHackathon(effectiveHackId)
        : const [];
    final effectiveTeamId = _teamId != null &&
            teamsForHack.any((t) => t.id == _teamId)
        ? _teamId
        : null;

    final assignable = store.assignableStudentsForTeam(effectiveTeamId);
    final effectiveAssigneeId = _assigneeId != null &&
            assignable.any((s) => s.id == _assigneeId)
        ? _assigneeId
        : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 16),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isEditing ? 'Edit Task' : 'Create Task',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Task title *',
                  hintText: 'e.g. Build pitch deck slides',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter a task title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (hackathons.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: effectiveHackId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Hackathon *',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final h in hackathons)
                      DropdownMenuItem(
                        value: h.id,
                        child: Text(h.title, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _hackathonId = value;
                      _teamId = null;
                      _assigneeId = null;
                    });
                  },
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('team_$effectiveHackId'),
                      initialValue: effectiveTeamId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Team',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Solo / None'),
                        ),
                        for (final t in teamsForHack)
                          DropdownMenuItem<String?>(
                            value: t.id,
                            child: Text(t.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _teamId = value;
                          final valid = store.assignableStudentsForTeam(value);
                          if (_assigneeId != null &&
                              !valid.any((s) => s.id == _assigneeId)) {
                            _assigneeId = null;
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('assignee_$effectiveTeamId'),
                      initialValue: effectiveAssigneeId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Assignee',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        for (final s in assignable)
                          DropdownMenuItem<String?>(
                            value: s.id,
                            child: Text(s.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (value) => setState(() => _assigneeId = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDueDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 18, color: colors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _dueDate != null
                              ? 'Due: ${Formatters.fullDate(Formatters.toIsoDate(_dueDate!))}'
                              : 'Set due date (optional)',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: _dueDate != null ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                      if (_dueDate != null)
                        IconButton(
                          tooltip: 'Clear due date',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _dueDate = null),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Priority',
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final prio in AppConstants.taskPriorities)
                    ChoiceChip(
                      label: Text(_priorityLabel(prio)),
                      selected: _priority == prio,
                      onSelected: (_) => setState(() => _priority = prio),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Status',
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final status in AppConstants.taskStatuses)
                    ChoiceChip(
                      label: Text(_statusLabel(status)),
                      selected: _status == status,
                      onSelected: (_) => setState(() => _status = status),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Category',
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final cat in AppConstants.taskCategories)
                    ChoiceChip(
                      label: Text(cat[0].toUpperCase() + cat.substring(1)),
                      selected: _category == cat,
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_isEditing ? 'Save Task' : 'Save Task'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _priorityLabel(String p) => switch (p) {
        'high' => 'High',
        'medium' => 'Medium',
        _ => 'Low',
      };

  String _statusLabel(String s) => switch (s) {
        'done' => 'Completed',
        'in_progress' => 'In Progress',
        _ => 'To Do',
      };
}
