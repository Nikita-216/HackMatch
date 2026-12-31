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
