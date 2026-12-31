import 'dart:convert';

class NotificationSettings {
  const NotificationSettings({
    this.enabled = true,
    this.taskDeadlines = true,
    this.overdueTasks = true,
    this.registrationDeadlines = true,
    this.submissionDeadlines = true,
    this.teamInvitations = true,
  });

  final bool enabled;
  final bool taskDeadlines;
  final bool overdueTasks;
  final bool registrationDeadlines;
  final bool submissionDeadlines;
  final bool teamInvitations;

  NotificationSettings copyWith({
    bool? enabled,
    bool? taskDeadlines,
    bool? overdueTasks,
    bool? registrationDeadlines,
    bool? submissionDeadlines,
    bool? teamInvitations,
  }) =>
      NotificationSettings(
        enabled: enabled ?? this.enabled,
        taskDeadlines: taskDeadlines ?? this.taskDeadlines,
        overdueTasks: overdueTasks ?? this.overdueTasks,
        registrationDeadlines:
            registrationDeadlines ?? this.registrationDeadlines,
        submissionDeadlines: submissionDeadlines ?? this.submissionDeadlines,
        teamInvitations: teamInvitations ?? this.teamInvitations,
      );

  Map<String, bool> toMap() => {
        'enabled': enabled,
        'taskDeadlines': taskDeadlines,
        'overdueTasks': overdueTasks,
        'registrationDeadlines': registrationDeadlines,
        'submissionDeadlines': submissionDeadlines,
        'teamInvitations': teamInvitations,
      };

  String toJsonString() => jsonEncode(toMap());

  factory NotificationSettings.fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const NotificationSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const NotificationSettings();
      return NotificationSettings(
        enabled: decoded['enabled'] is bool ? decoded['enabled'] as bool : true,
        taskDeadlines: decoded['taskDeadlines'] is bool
            ? decoded['taskDeadlines'] as bool
            : true,
        overdueTasks: decoded['overdueTasks'] is bool
            ? decoded['overdueTasks'] as bool
            : true,
        registrationDeadlines: decoded['registrationDeadlines'] is bool
            ? decoded['registrationDeadlines'] as bool
            : true,
        submissionDeadlines: decoded['submissionDeadlines'] is bool
            ? decoded['submissionDeadlines'] as bool
            : true,
        teamInvitations: decoded['teamInvitations'] is bool
            ? decoded['teamInvitations'] as bool
            : true,
      );
    } on FormatException {
      return const NotificationSettings();
    }
  }
}
