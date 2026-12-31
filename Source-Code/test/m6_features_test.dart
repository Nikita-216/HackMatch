import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/app.dart';
import 'package:hackmatch/core/constants.dart';
import 'package:hackmatch/models/calendar_event.dart';
import 'package:hackmatch/models/notification_settings.dart';
import 'package:hackmatch/models/task_item.dart';
import 'package:hackmatch/providers/hackmatch_store.dart';
import 'package:hackmatch/services/backup_service.dart';
import 'package:hackmatch/services/calendar_service.dart';
import 'package:hackmatch/services/database_helper.dart';
import 'package:hackmatch/services/hackmatch_repository.dart';
import 'package:hackmatch/services/notification_service.dart';
import 'package:hackmatch/services/recommendation_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeNotificationDriver implements NotificationDriver {
  bool initOk = true;
  bool permOk = true;
  final List<PlannedReminder> scheduled = [];
  final List<int> cancelledIds = [];
  int cancelAllCount = 0;

  @override
  Future<bool> initialize({void Function(String? payload)? onTap}) async =>
      initOk;

  @override
  Future<bool> requestPermissions() async => permOk;

  @override
  Future<void> schedule(PlannedReminder reminder) async {
    scheduled.add(reminder);
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCount++;
    scheduled.clear();
  }
}

void main() {
  late DatabaseHelper dbHelper;
  late _FakeNotificationDriver fakeDriver;
  late NotificationService notificationService;
  late HackMatchStore store;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    fakeDriver = _FakeNotificationDriver();
    notificationService = NotificationService(driver: fakeDriver);
    store = HackMatchStore(
      HackMatchRepository(dbHelper),
      notificationService: notificationService,
    );
    await store.initialize();
  });

  tearDown(() async {
    await dbHelper.close();
  });

  test('M6.1 smart recommendations rank hackathons and tasks with explanations', () {
    final now = DateTime(2027, 1, 1);
    final hackRecs = RecommendationService.recommendHackathons(
      store.currentUser,
      store.hackathons,
      now: now,
    );
    expect(hackRecs, isNotEmpty);
    expect(hackRecs.first.score, inInclusiveRange(0, 100));
    expect(hackRecs.first.reasons, isNotEmpty);
    expect(
      hackRecs.first.score,
      greaterThanOrEqualTo(hackRecs.last.score),
    );

    // Filter with no matching results returns empty list.
    final emptyHackRecs = RecommendationService.recommendHackathons(
      store.currentUser,
      const [],
      now: now,
    );
    expect(emptyHackRecs, isEmpty);

    final taskRecs = RecommendationService.recommendTasks(
      store.currentUser,
      store.tasks,
      store.teams,
      store.hackathons,
      now: now,
    );
    expect(taskRecs, isNotEmpty);
    expect(taskRecs.every((r) => !r.task.isDone), isTrue);
    expect(taskRecs.first.reasons, isNotEmpty);

    final teammateRecs = store.matchedStudents;
    expect(teammateRecs, isNotEmpty);
    expect(teammateRecs.first.reasons, isNotEmpty);
  });

  test('M6.2 notifications handle permissions, deduplication, settings, and rescheduling', () async {
    final now = DateTime(2027, 1, 1, 8);
    // Permission denied still safely plans without crashing.
    fakeDriver.permOk = false;
    final denied = await notificationService.requestPermissions();
    expect(denied, isFalse);

    final planA = NotificationService.buildPlan(
      settings: const NotificationSettings(),
      currentStudentId: store.currentUser!.id,
      hackathons: store.hackathons,
      tasks: store.tasks,
      teams: store.teams,
      teamMembers: store.teamMembers,
      now: now,
    );
    expect(planA, isNotEmpty);
    expect(planA.map((r) => r.id).toSet().length, equals(planA.length));

    // Re-running sync with identical state does not duplicate schedules.
    fakeDriver.permOk = true;
    await notificationService.requestPermissions();
    await notificationService.syncReminders(
      settings: const NotificationSettings(),
      currentStudentId: store.currentUser!.id,
      hackathons: store.hackathons,
      tasks: store.tasks,
      teams: store.teams,
      teamMembers: store.teamMembers,
      now: now,
    );
    final scheduledCount = fakeDriver.scheduled.length;
    await notificationService.syncReminders(
      settings: const NotificationSettings(),
      currentStudentId: store.currentUser!.id,
      hackathons: store.hackathons,
      tasks: store.tasks,
      teams: store.teams,
      teamMembers: store.teamMembers,
      now: now,
    );
    expect(fakeDriver.scheduled.length, equals(scheduledCount));

    // Changing a task deadline cancels old reminder ID and schedules new ID.
    final task = store.openTasks.first;
    final oldId = NotificationService.stableId(
      'task_due:${task.id}:${task.dueDate}',
    );
    final updatedTasks = [
      for (final t in store.tasks)
        t.id == task.id ? t.copyWith(dueDate: '2027-01-20') : t,
    ];
    await notificationService.syncReminders(
      settings: const NotificationSettings(),
      currentStudentId: store.currentUser!.id,
      hackathons: store.hackathons,
      tasks: updatedTasks,
      teams: store.teams,
      teamMembers: store.teamMembers,
      now: now,
    );
    expect(fakeDriver.cancelledIds, contains(oldId));

    // Disabling notifications clears all planned reminders.
    final empty = await notificationService.syncReminders(
      settings: const NotificationSettings(enabled: false),
      currentStudentId: store.currentUser!.id,
      hackathons: store.hackathons,
      tasks: updatedTasks,
      teams: store.teams,
      teamMembers: store.teamMembers,
      now: now,
    );
    expect(empty, isEmpty);
  });

  test('M6.3 calendar aggregates deadlines, categorizes overdue, and handles empty dates', () {
    final now = DateTime(2027, 1, 10);
    final events = CalendarService.aggregateEvents(
      hackathons: store.hackathons,
      tasks: [
        ...store.tasks,
        const TaskItem(
          id: 't_cal_overdue',
          hackathonId: 'hack_01',
          title: 'Missed milestone',
          status: 'todo',
          dueDate: '2027-01-04',
          createdAt: '2026-12-31T10:00:00.000Z',
        ),
      ],
      now: now,
    );

    expect(
      events.any((e) => e.type == CalendarEventType.hackathon),
      isTrue,
    );
    expect(
      events.any((e) => e.type == CalendarEventType.registrationDeadline),
      isTrue,
    );
    expect(
      events.any((e) => e.type == CalendarEventType.submissionDeadline),
      isTrue,
    );
    expect(
      events.any((e) => e.id == 'task_t_cal_overdue' && e.isOverdue),
      isTrue,
    );
    expect(
      CalendarService.eventsForDay(events, DateTime(2030, 5, 5)),
      isEmpty,
    );
  });

  test('M6.5 backup export/restore preserves all 7 tables and rejects invalid backups', () async {
    final backupService = BackupService(dbHelper);
    final exported = await backupService.exportToJson();
    final parsed = jsonDecode(exported) as Map<String, Object?>;
    expect(parsed['signature'], equals(BackupService.appSignature));
    final tables = parsed['tables']! as Map<String, Object?>;
    expect(tables.keys.toSet(), equals(AppConstants.requiredTables.toSet()));

    // Reject malformed JSON, wrong signature, missing table, broken FK.
    expect(
      () => BackupService.parseAndValidate('{not json'),
      throwsA(isA<BackupValidationException>()),
    );
    expect(
      () => BackupService.parseAndValidate(
        jsonEncode({'signature': 'other', 'format_version': 1}),
      ),
      throwsA(isA<BackupValidationException>()),
    );
    final missingTable = Map<String, Object?>.from(parsed);
    final strippedTables = Map<String, Object?>.from(tables)..remove('tasks');
    missingTable['tables'] = strippedTables;
    expect(
      () => BackupService.parseAndValidate(jsonEncode(missingTable)),
      throwsA(isA<BackupValidationException>()),
    );

    // Modify database, then restore exported snapshot and verify full recovery.
    final originalTaskCount = store.totalTaskCount;
    await store.deleteTask(store.tasks.first.id);
    expect(store.totalTaskCount, equals(originalTaskCount - 1));

    await store.restoreBackupJson(exported);
    expect(store.totalTaskCount, equals(originalTaskCount));
    expect(store.students.length, greaterThanOrEqualTo(11));

    // Failed restore inside DB must leave existing data intact (no partial wipe).
    final badFk = jsonDecode(exported) as Map<String, Object?>;
    final badTables = badFk['tables']! as Map<String, Object?>;
    final tasks = (badTables['tasks']! as List<dynamic>).cast<Map<String, dynamic>>();
    tasks.first['hackathon_id'] = 'does_not_exist';
    await expectLater(
      () => store.restoreBackupJson(jsonEncode(badFk)),
      throwsA(isA<DatabaseException>()),
    );
    expect(store.totalTaskCount, equals(originalTaskCount));
  });

  testWidgets('M6.4 & M6.6 Home dashboard navigates to Recommendations, Calendar, Notifications, Backup', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Recommendations'), findsOneWidget);

    await tester.tap(find.text('Recommendations'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Recommendations'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar & Schedule'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Backup'));
    await tester.pumpAndSettle();
    expect(find.text('Backup & Restore'), findsOneWidget);
    expect(find.text('Current Local Snapshot (7 Tables)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Overall Progress'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Overall Progress'), findsOneWidget);
  });
}
