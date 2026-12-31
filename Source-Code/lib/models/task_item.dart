class TaskItem {
  const TaskItem({
    required this.id,
    required this.hackathonId,
    this.teamId,
    this.assigneeId,
    required this.title,
    this.description = '',
    this.category = 'build',
    this.priority = 'medium',
    this.status = 'todo',
    this.dueDate,
    required this.createdAt,
  });

  final String id;
  final String hackathonId;
  final String? teamId;
  final String? assigneeId;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String status;
  final String? dueDate;
  final String createdAt;

  bool get isDone => status == 'done';
  bool get isInProgress => status == 'in_progress';
  bool get isPending => status == 'todo';

  bool isOverdue({DateTime? now}) {
    if (isDone || dueDate == null || dueDate!.trim().isEmpty) return false;
    final parsed = DateTime.tryParse(dueDate!);
    if (parsed == null) return false;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final targetDay = DateTime(parsed.year, parsed.month, parsed.day);
    return targetDay.isBefore(today);
  }

  int get priorityRank {
    switch (priority) {
      case 'high':
        return 3;
      case 'medium':
        return 2;
      default:
        return 1;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'done':
        return 'Completed';
      case 'in_progress':
        return 'In Progress';
      default:
        return 'To Do';
    }
  }

  String get priorityLabel {
    switch (priority) {
      case 'high':
        return 'High';
      case 'medium':
        return 'Medium';
      default:
        return 'Low';
    }
  }

  String get categoryLabel {
    switch (category) {
      case 'setup':
        return 'Setup';
      case 'build':
        return 'Build';
      case 'design':
        return 'Design';
      case 'pitch':
        return 'Pitch';
      case 'submit':
        return 'Submit';
      default:
        return category;
    }
  }

  TaskItem copyWith({
    String? id,
    String? hackathonId,
    String? teamId,
    bool clearTeamId = false,
    String? assigneeId,
    bool clearAssigneeId = false,
    String? title,
    String? description,
    String? category,
    String? priority,
    String? status,
    String? dueDate,
    bool clearDueDate = false,
    String? createdAt,
  }) =>
      TaskItem(
        id: id ?? this.id,
        hackathonId: hackathonId ?? this.hackathonId,
        teamId: clearTeamId ? null : (teamId ?? this.teamId),
        assigneeId: clearAssigneeId ? null : (assigneeId ?? this.assigneeId),
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        priority: priority ?? this.priority,
        status: status ?? this.status,
        dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'hackathon_id': hackathonId,
        'team_id': teamId,
        'assignee_id': assigneeId,
        'title': title,
        'description': description,
        'category': category,
        'priority': priority,
        'status': status,
        'due_date': dueDate,
        'created_at': createdAt,
      };

  factory TaskItem.fromDbMap(Map<String, Object?> map) => TaskItem(
        id: map['id']! as String,
        hackathonId: map['hackathon_id']! as String,
        teamId: map['team_id'] as String?,
        assigneeId: map['assignee_id'] as String?,
        title: map['title']! as String,
        description: map['description'] as String? ?? '',
        category: map['category'] as String? ?? 'build',
        priority: map['priority'] as String? ?? 'medium',
        status: map['status'] as String? ?? 'todo',
        dueDate: map['due_date'] as String?,
        createdAt: map['created_at']! as String,
      );
}
