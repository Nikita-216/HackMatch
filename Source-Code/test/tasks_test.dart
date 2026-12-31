import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/app.dart';
import 'package:hackmatch/models/submission_item.dart';
import 'package:hackmatch/models/task_item.dart';
import 'package:hackmatch/providers/hackmatch_store.dart';
import 'package:hackmatch/screens/submission_item_sheet.dart';
import 'package:hackmatch/screens/task_form_sheet.dart';
import 'package:hackmatch/services/database_helper.dart';
import 'package:hackmatch/services/hackmatch_repository.dart';
import 'package:hackmatch/utils/formatters.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper dbHelper;
  late HackMatchStore store;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    store = HackMatchStore(HackMatchRepository(dbHelper));
    await store.initialize();
  });

  tearDown(() async {
    await dbHelper.close();
  });

  Future<void> waitUntil(
    WidgetTester tester,
    bool Function() condition,
  ) async {
    for (var i = 0; i < 80; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
      if (condition()) {
        await tester.pumpAndSettle();
        return;
      }
    }
    await tester.pumpAndSettle();
  }

  test('task CRUD, assignment validation, priority and status persist in SQLite', () async {
    final before = store.totalTaskCount;

    const newTask = TaskItem(
      id: 'task_m5_1',
      hackathonId: 'hack_01',
      teamId: 'team_01',
      assigneeId: 'stu_04', // active member of ByteBuilders
      title: 'Polish accessibility contrast',
      description: 'Verify light & dark mode text ratios.',
      category: 'design',
      priority: 'high',
      status: 'todo',
      dueDate: '2027-01-06',
      createdAt: '2026-12-31T10:00:00.000Z',
    );
    await store.addTask(newTask);
    expect(store.totalTaskCount, equals(before + 1));

    await store.updateTask(
      newTask.copyWith(priority: 'medium', status: 'in_progress'),
    );
    final reloaded = await HackMatchRepository(dbHelper).loadAll();
    final saved = reloaded.tasks.firstWhere((t) => t.id == newTask.id);
    expect(saved.priority, equals('medium'));
    expect(saved.status, equals('in_progress'));
    expect(saved.assigneeId, equals('stu_04'));

    await store.setTaskStatus(newTask.id, 'done');
    expect(store.taskById(newTask.id)!.isDone, isTrue);

    // Invalid assignment: stu_03 is only 'invited', not an active member of team_01.
    await expectLater(
      () => store.addTask(
        newTask.copyWith(id: 'task_invalid_assignee', assigneeId: 'stu_03'),
      ),
      throwsA(isA<StateError>()),
    );

    // Invalid due date format.
    await expectLater(
      () => store.addTask(
        newTask.copyWith(id: 'task_bad_date', dueDate: 'not-a-date'),
      ),
      throwsA(isA<StateError>()),
    );

    // Mismatched team and hackathon.
    await expectLater(
      () => store.addTask(
        newTask.copyWith(id: 'task_bad_team', hackathonId: 'hack_02', teamId: 'team_01'),
      ),
      throwsA(isA<StateError>()),
    );

    await store.deleteTask(newTask.id);
    expect(store.taskById(newTask.id), isNull);
    expect(store.totalTaskCount, equals(before));
  });

  test('overdue detection, due-date sorting, and progress calculations work accurately', () async {
    final now = DateTime(2027, 1, 10);

    const overdueTask = TaskItem(
      id: 't_overdue',
      hackathonId: 'hack_01',
      teamId: 'team_01',
      assigneeId: 'stu_me',
      title: 'Overdue prototype',
      priority: 'low',
      status: 'todo',
      dueDate: '2027-01-05',
      createdAt: '2026-12-31T10:00:00.000Z',
    );
    const donePastTask = TaskItem(
      id: 't_done_past',
      hackathonId: 'hack_01',
      teamId: 'team_01',
      assigneeId: 'stu_me',
      title: 'Completed past task',
      priority: 'high',
      status: 'done',
      dueDate: '2027-01-02',
      createdAt: '2026-12-31T10:00:00.000Z',
    );
    const noDateTask = TaskItem(
      id: 't_no_date',
      hackathonId: 'hack_01',
      teamId: 'team_01',
      title: 'No deadline task',
      priority: 'high',
      status: 'todo',
      createdAt: '2026-12-31T10:00:00.000Z',
    );

    expect(overdueTask.isOverdue(now: now), isTrue);
    expect(donePastTask.isOverdue(now: now), isFalse);
    expect(noDateTask.isOverdue(now: now), isFalse);
    expect(
      Formatters.taskDueLabel(overdueTask.dueDate, isDone: false, now: now),
      equals('Overdue • 5d'),
    );

    await store.addTask(overdueTask);
    await store.addTask(donePastTask);
    await store.addTask(noDateTask);

    final overdueList = store.filterTasks(overdueOnly: true, now: now);
    expect(overdueList.map((t) => t.id), contains('t_overdue'));
    expect(overdueList.map((t) => t.id), isNot(contains('t_done_past')));

    final sortedByDue = store.filterTasks(teamId: 'team_01', sortByDueDate: true);
    expect(sortedByDue.last.dueDate, isNull);

    final total = store.totalTaskCount;
    expect(
      store.completedTaskCount + store.inProgressTaskCount + store.pendingTaskCount,
      equals(total),
    );
    final team1Progress = store.teamTaskProgressList
        .firstWhere((p) => p.team.id == 'team_01');
    expect(team1Progress.total, greaterThan(0));
    expect(team1Progress.completionRatio, inInclusiveRange(0.0, 1.0));
    final meProgress = store.memberTaskProgressList
        .firstWhere((p) => p.student.id == 'stu_me');
    expect(meProgress.total, greaterThan(0));
  });

  test('submission items CRUD, URL validation, and readiness calculation persist', () async {
    final beforeReq = store.totalRequiredSubmissions;

    const item = SubmissionItem(
      id: 'sub_m5_1',
      hackathonId: 'hack_01',
      teamId: 'team_01',
      label: 'Live Demo URL',
      itemType: 'demo_video',
      urlOrValue: 'https://youtube.com/watch?v=hackmatch',
      isRequired: true,
      isCompleted: false,
      notes: '3-minute narrated demo',
      updatedAt: '2026-12-31T10:00:00.000Z',
    );
    await store.addSubmissionItem(item);
    expect(store.totalRequiredSubmissions, equals(beforeReq + 1));

    await store.toggleSubmissionItem(item.id);
    final reloaded = await HackMatchRepository(dbHelper).loadAll();
    final saved = reloaded.submissionItems.firstWhere((s) => s.id == item.id);
    expect(saved.isCompleted, isTrue);

    await expectLater(
      () => store.addSubmissionItem(
        item.copyWith(id: 'sub_bad_url', urlOrValue: 'not-a-valid-url'),
      ),
      throwsA(isA<StateError>()),
    );

    await expectLater(
      () => store.addSubmissionItem(
        item.copyWith(
          id: 'sub_bad_team',
          hackathonId: 'hack_02',
          teamId: 'team_01',
        ),
      ),
      throwsA(isA<StateError>()),
    );

    await store.deleteSubmissionItem(item.id);
    expect(store.submissionItemById(item.id), isNull);
  });

  testWidgets('TasksScreen supports Tasks, Progress, and Deliverables CRUD flows', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Tasks & Submissions'), findsOneWidget);

    // Create task via TaskFormSheet with validation.
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    final taskSheetScroll = find
        .descendant(
          of: find.byType(TaskFormSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Save Task'),
      250,
      scrollable: taskSheetScroll,
    );
    await tester.tap(find.text('Save Task'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a task title'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Task title *'),
      -250,
      scrollable: taskSheetScroll,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Task title *'),
      'M5 Smoke Test Task',
    );
    await tester.scrollUntilVisible(
      find.text('Save Task'),
      250,
      scrollable: taskSheetScroll,
    );
    await tester.tap(find.text('Save Task'));
    await waitUntil(
      tester,
      () => store.tasks.any((t) => t.title == 'M5 Smoke Test Task'),
    );

    // Open Progress Dashboard.
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Overall Completion'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Team Completion'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Team Completion'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Member Progress'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Member Progress'), findsOneWidget);

    // Open Deliverables tab and add a deliverable via SubmissionItemSheet.
    await tester.tap(find.text('Deliverables'));
    await tester.pumpAndSettle();
    expect(find.text('Submission Readiness'), findsOneWidget);

    await tester.tap(find.text('Add Deliverable'));
    await tester.pumpAndSettle();
    final subSheetScroll = find
        .descendant(
          of: find.byType(SubmissionItemSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Deliverable label *'),
      'Demo Slides PDF',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'URL (GitHub / Demo / Link)'),
      'https://example.com/slides',
    );
    await tester.scrollUntilVisible(
      find.text('Save Deliverable'),
      250,
      scrollable: subSheetScroll,
    );
    await tester.tap(find.text('Save Deliverable'));
    await waitUntil(
      tester,
      () => store.submissionItems.any((s) => s.label == 'Demo Slides PDF'),
    );
    expect(find.text('Demo Slides PDF'), findsOneWidget);
  });
}
