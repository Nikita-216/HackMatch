import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/hackathon.dart';
import '../models/notification_settings.dart';
import '../models/task_item.dart';
import '../models/team.dart';
import '../models/team_member.dart';

enum ReminderCategory {
  taskDeadline,
  overdueTask,
  registrationDeadline,
  submissionDeadline,
  teamInvitation,
}

class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
  });

  final int id;
  final ReminderCategory category;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String payload;

  String get categoryLabel => switch (category) {
        ReminderCategory.taskDeadline => 'Task Deadline',
        ReminderCategory.overdueTask => 'Overdue Task',
        ReminderCategory.registrationDeadline => 'Registration',
        ReminderCategory.submissionDeadline => 'Submission',
        ReminderCategory.teamInvitation => 'Team Invite',
      };
}

class NotificationPayload {
  const NotificationPayload({required this.targetType, required this.targetId});

  final String targetType; // 'hackathon', 'task', 'team'
  final String targetId;

  String encode() => '$targetType:$targetId';

  static NotificationPayload? tryParse(String? raw) {
    if (raw == null || !raw.contains(':')) return null;
    final idx = raw.indexOf(':');
    final type = raw.substring(0, idx).trim();
    final id = raw.substring(idx + 1).trim();
    if (type.isEmpty || id.isEmpty) return null;
    return NotificationPayload(targetType: type, targetId: id);
  }
}

abstract class NotificationDriver {
  Future<bool> initialize({
    void Function(String? payload)? onTap,
  });
  Future<bool> requestPermissions();
  Future<void> schedule(PlannedReminder reminder);
  Future<void> cancel(int id);
  Future<void> cancelAll();
}

class FlutterLocalNotificationDriver implements NotificationDriver {
  FlutterLocalNotificationDriver() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'hackmatch_reminders';
  static const _channelName = 'HackMatch Reminders';
  static const _channelDescription =
      'Local deadline, submission, and team invitation reminders.';

  @override
  Future<bool> initialize({void Function(String? payload)? onTap}) async {
    if (_initialized) return true;
    try {
      tz_data.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      final ok = await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          onTap?.call(response.payload);
        },
      );
      _initialized = ok ?? true;
      return _initialized;
    } catch (error) {
      debugPrint('Local notifications unavailable: $error');
      return false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      return (await android.requestNotificationsPermission()) ?? false;
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
      return false;
    }
  }

  @override
  Future<void> schedule(PlannedReminder reminder) async {
    if (!_initialized) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    final scheduledTz = tz.TZDateTime.from(reminder.scheduledAt.toUtc(), tz.UTC);
    await _plugin.zonedSchedule(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      scheduledDate: scheduledTz,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: reminder.payload,
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }
}

class NotificationService {
  NotificationService({NotificationDriver? driver})
      : _driver = driver ?? FlutterLocalNotificationDriver();

  final NotificationDriver _driver;
  final Map<int, PlannedReminder> _scheduled = {};
  bool _available = false;
  bool _permissionGranted = false;

  bool get isAvailable => _available;
  bool get permissionGranted => _permissionGranted;
  List<PlannedReminder> get scheduledReminders {
    final list = _scheduled.values.toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  static int stableId(String key) {
    // Deterministic 31-bit positive FNV-1a hash to prevent duplicate IDs.
    var hash = 0x811c9dc5;
    for (var i = 0; i < key.length; i++) {
      hash ^= key.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> initialize({void Function(String? payload)? onTap}) async {
    _available = await _driver.initialize(onTap: onTap);
  }

  Future<bool> requestPermissions() async {
    if (!_available) return false;
    _permissionGranted = await _driver.requestPermissions();
    return _permissionGranted;
  }

  /// Pure planner used by both real scheduling and unit tests.
  static List<PlannedReminder> buildPlan({
    required NotificationSettings settings,
    required String currentStudentId,
    required List<Hackathon> hackathons,
    required List<TaskItem> tasks,
    required List<Team> teams,
    required List<TeamMember> teamMembers,
    DateTime? now,
  }) {
    if (!settings.enabled) return const [];
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final byId = <int, PlannedReminder>{};
    final teamMap = {for (final t in teams) t.id: t};

    void addUnique(PlannedReminder reminder) {
      byId[reminder.id] = reminder;
    }

    // 1. Task deadlines & overdue reminders
    for (final task in tasks) {
      if (task.isDone || task.dueDate == null) continue;
      final due = DateTime.tryParse(task.dueDate!);
      if (due == null) continue;
      final dueDay = DateTime(due.year, due.month, due.day);

      if (dueDay.isBefore(today)) {
        if (settings.overdueTasks) {
          final id = stableId('task_overdue:${task.id}:${task.dueDate}');
          addUnique(
            PlannedReminder(
              id: id,
              category: ReminderCategory.overdueTask,
              title: 'Overdue task: ${task.title}',
              body: 'Due on ${task.dueDate}. Tap to review or mark complete.',
              scheduledAt: ref.add(const Duration(minutes: 15)),
              payload: NotificationPayload(
                targetType: 'task',
                targetId: task.id,
              ).encode(),
            ),
          );
        }
      } else if (settings.taskDeadlines) {
        final reminderDay = dueDay.subtract(const Duration(days: 1));
        final fireAt = reminderDay.isAfter(today)
            ? DateTime(reminderDay.year, reminderDay.month, reminderDay.day, 9)
            : DateTime(dueDay.year, dueDay.month, dueDay.day, 9);
        if (fireAt.isAfter(ref)) {
          final id = stableId('task_due:${task.id}:${task.dueDate}');
          addUnique(
            PlannedReminder(
              id: id,
              category: ReminderCategory.taskDeadline,
              title: 'Task due soon: ${task.title}',
              body: 'Scheduled for ${task.dueDate}.',
              scheduledAt: fireAt,
              payload: NotificationPayload(
                targetType: 'task',
                targetId: task.id,
              ).encode(),
            ),
          );
        }
      }
    }

    // 2. Hackathon registration & submission deadlines
    for (final hack in hackathons) {
      if (hack.registrationStatus == 'submitted') continue;

      if (settings.registrationDeadlines &&
          hack.registrationStatus != 'registered') {
        final regDate = DateTime.tryParse(hack.registrationDeadline);
        if (regDate != null) {
          final regDay = DateTime(regDate.year, regDate.month, regDate.day);
          final fireAt = DateTime(regDay.year, regDay.month, regDay.day, 9)
              .subtract(const Duration(days: 2));
          final candidate = fireAt.isAfter(ref)
              ? fireAt
              : DateTime(regDay.year, regDay.month, regDay.day, 9);
          if (candidate.isAfter(ref)) {
            final id = stableId(
              'hack_reg:${hack.id}:${hack.registrationDeadline}',
            );
            addUnique(
              PlannedReminder(
                id: id,
                category: ReminderCategory.registrationDeadline,
                title: 'Registration closing: ${hack.title}',
                body: 'Deadline is ${hack.registrationDeadline}.',
                scheduledAt: candidate,
                payload: NotificationPayload(
                  targetType: 'hackathon',
                  targetId: hack.id,
                ).encode(),
              ),
            );
          }
        }
      }

      if (settings.submissionDeadlines &&
          hack.registrationStatus == 'registered') {
        final endDate = DateTime.tryParse(hack.endDate);
        if (endDate != null) {
          final endDay = DateTime(endDate.year, endDate.month, endDate.day);
          final fireAt = DateTime(endDay.year, endDay.month, endDay.day, 9);
          if (fireAt.isAfter(ref)) {
            final id = stableId('hack_sub:${hack.id}:${hack.endDate}');
            addUnique(
              PlannedReminder(
                id: id,
                category: ReminderCategory.submissionDeadline,
                title: 'Submission day: ${hack.title}',
                body: 'Review required deliverables before ${hack.endDate}.',
                scheduledAt: fireAt,
                payload: NotificationPayload(
                  targetType: 'hackathon',
                  targetId: hack.id,
                ).encode(),
              ),
            );
          }
        }
      }
    }

    // 3. Pending incoming team invitations
    if (settings.teamInvitations) {
      for (final member in teamMembers) {
        if (member.studentId == currentStudentId &&
            member.status == 'invited') {
          final team = teamMap[member.teamId];
          final id = stableId('team_inv:${member.id}');
          addUnique(
            PlannedReminder(
              id: id,
              category: ReminderCategory.teamInvitation,
              title: 'Team invite: ${team?.name ?? 'HackMatch Team'}',
              body: 'Invited as ${member.role}. Tap to respond.',
              scheduledAt: ref.add(const Duration(minutes: 5)),
              payload: NotificationPayload(
                targetType: 'team',
                targetId: member.teamId,
              ).encode(),
            ),
          );
        }
      }
    }

    final result = byId.values.toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return result;
  }

  /// Diffs the currently scheduled reminders against the new plan:
  /// cancels stale IDs and schedules only new/updated reminders.
  Future<List<PlannedReminder>> syncReminders({
    required NotificationSettings settings,
    required String currentStudentId,
    required List<Hackathon> hackathons,
    required List<TaskItem> tasks,
    required List<Team> teams,
    required List<TeamMember> teamMembers,
    DateTime? now,
  }) async {
    final planned = buildPlan(
      settings: settings,
      currentStudentId: currentStudentId,
      hackathons: hackathons,
      tasks: tasks,
      teams: teams,
      teamMembers: teamMembers,
      now: now,
    );

    final nextById = {for (final r in planned) r.id: r};

    // Cancel stale reminders
    final toCancel = _scheduled.keys
        .where((id) => !nextById.containsKey(id))
        .toList();
    for (final id in toCancel) {
      _scheduled.remove(id);
      if (_available) {
        try {
          await _driver.cancel(id);
        } catch (error) {
          debugPrint('Cancel reminder $id failed: $error');
        }
      }
    }

    // Schedule new or updated reminders without duplicates
    for (final reminder in planned) {
      final existing = _scheduled[reminder.id];
      if (existing != null &&
          existing.scheduledAt == reminder.scheduledAt &&
          existing.body == reminder.body &&
          existing.title == reminder.title) {
        continue;
      }
      _scheduled[reminder.id] = reminder;
      if (_available && _permissionGranted) {
        try {
          await _driver.schedule(reminder);
        } catch (error) {
          debugPrint('Schedule reminder ${reminder.id} failed: $error');
        }
      }
    }

    return scheduledReminders;
  }

  Future<void> clearAll() async {
    _scheduled.clear();
    if (_available) {
      try {
        await _driver.cancelAll();
      } catch (error) {
        debugPrint('Cancel all reminders failed: $error');
      }
    }
  }
}
