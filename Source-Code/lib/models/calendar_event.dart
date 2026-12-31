enum CalendarEventType {
  hackathon,
  registrationDeadline,
  taskDue,
  submissionDeadline,
}

class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.date,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.targetType,
    required this.targetId,
    this.isOverdue = false,
    this.isCompleted = false,
  });

  final String id;
  final DateTime date;
  final CalendarEventType type;
  final String title;
  final String subtitle;
  final String targetType; // 'hackathon' | 'task'
  final String targetId;
  final bool isOverdue;
  final bool isCompleted;

  DateTime get dayKey => DateTime(date.year, date.month, date.day);

  String get categoryLabel => switch (type) {
        CalendarEventType.hackathon => 'Hackathon',
        CalendarEventType.registrationDeadline => 'Registration',
        CalendarEventType.taskDue => 'Task Due',
        CalendarEventType.submissionDeadline => 'Submission',
      };
}
