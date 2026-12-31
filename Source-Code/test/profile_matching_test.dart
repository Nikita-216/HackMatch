import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/app.dart';
import 'package:hackmatch/core/constants.dart';
import 'package:hackmatch/models/student.dart';
import 'package:hackmatch/providers/hackmatch_store.dart';
import 'package:hackmatch/screens/edit_profile_sheet.dart';
import 'package:hackmatch/screens/skill_form_sheet.dart';
import 'package:hackmatch/services/database_helper.dart';
import 'package:hackmatch/services/hackmatch_repository.dart';
import 'package:hackmatch/services/matching_service.dart';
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

  test('profile info, GitHub URL, and interests persist in SQLite students table', () async {
    final current = store.currentUser!;
    await store.updateCurrentStudent(
      current.copyWith(
        name: 'Aarav N.',
        college: 'KPR Tech',
        yearOfStudy: 4,
        primaryRole: 'Backend Engineer',
        bio: 'Offline-first builder',
        githubUrl: 'https://github.com/aarav-dev',
        interests: ['Applied AI', 'Developer Tools'],
        availability: 'open_to_invites',
      ),
    );

    final reloaded = await HackMatchRepository(dbHelper).loadAll();
    final saved = reloaded.students.firstWhere((s) => s.id == current.id);
    expect(saved.name, equals('Aarav N.'));
    expect(saved.college, equals('KPR Tech'));
    expect(saved.yearOfStudy, equals(4));
    expect(saved.primaryRole, equals('Backend Engineer'));
    expect(saved.bio, equals('Offline-first builder'));
    expect(saved.githubUrl, equals('https://github.com/aarav-dev'));
    expect(saved.interests, equals(['Applied AI', 'Developer Tools']));
    expect(saved.availability, equals('open_to_invites'));
  });

  test('skills CRUD persists inside students.skills_json with proficiency 1-5', () async {
    final current = store.currentUser!;
    final initialCount = current.skills.length;

    await store.upsertCurrentUserSkill(
      const StudentSkill(name: 'Python', category: 'AI/ML', proficiency: 4),
    );
    expect(store.currentUser!.skills.length, equals(initialCount + 1));

    // Edit name, category, and proficiency (clamped to 1..5).
    await store.upsertCurrentUserSkill(
      const StudentSkill(name: 'PyTorch', category: 'AI/ML', proficiency: 6),
      replacingName: 'Python',
    );

    final db = await dbHelper.database;
    final rows = await db.query(
      AppConstants.tableStudents,
      columns: ['skills_json'],
      where: 'id = ?',
      whereArgs: [current.id],
    );
    final rawJson = rows.first['skills_json']! as String;
    final decoded = StudentSkill.decodeList(rawJson);
    expect(decoded.any((s) => s.name == 'Python'), isFalse);
    final pytorch = decoded.firstWhere((s) => s.name == 'PyTorch');
    expect(pytorch.proficiency, equals(5));
    expect(pytorch.category, equals('AI/ML'));

    await store.deleteCurrentUserSkill('PyTorch');
    final afterDelete = await HackMatchRepository(dbHelper).loadAll();
    final reloadedUser = afterDelete.students.firstWhere((s) => s.id == current.id);
    expect(reloadedUser.skills.length, equals(initialCount));
  });

  test('upgradeSchema v1 to v2 adds interests_json without losing rows', () async {
    final v1Db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE ${AppConstants.tableStudents} (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE,
              college TEXT NOT NULL,
              year_of_study INTEGER NOT NULL,
              primary_role TEXT NOT NULL,
              skills_json TEXT NOT NULL DEFAULT '[]',
              bio TEXT NOT NULL DEFAULT '',
              github_url TEXT NOT NULL DEFAULT '',
              availability TEXT NOT NULL DEFAULT 'available',
              is_current_user INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL
            )
          ''');
          await db.insert(AppConstants.tableStudents, {
            'id': 'stu_legacy',
            'name': 'Legacy Student',
            'email': 'legacy@campus.edu',
            'college': 'Old College',
            'year_of_study': 2,
            'primary_role': 'Mobile Developer',
            'skills_json': '[]',
            'is_current_user': 1,
            'created_at': '2026-01-01T00:00:00.000Z',
          });
        },
      ),
    );

    await DatabaseHelper.upgradeSchema(v1Db, 1, 2);
    final rows = await v1Db.query(AppConstants.tableStudents);
    expect(rows, hasLength(1));
    expect(rows.first['name'], equals('Legacy Student'));
    expect(rows.first['interests_json'], equals('[]'));
    await v1Db.close();
  });

  test('matching engine ranks complementary available peers higher and explains why', () {
    const me = Student(
      id: 'me',
      name: 'Me',
      email: 'me@campus.edu',
      college: 'KPR',
      yearOfStudy: 3,
      primaryRole: 'Mobile Developer',
      skills: [
        StudentSkill(name: 'Flutter', category: 'Mobile', proficiency: 5),
        StudentSkill(name: 'SQLite', category: 'Backend', proficiency: 4),
      ],
      interests: ['EdTech', 'Smart Campus'],
      availability: 'available',
      isCurrentUser: true,
      createdAt: '2026-01-01',
    );
    const complementaryPeer = Student(
      id: 'p1',
      name: 'Strong Fit',
      email: 'p1@campus.edu',
      college: 'KPR',
      yearOfStudy: 3,
      primaryRole: 'AI/ML Engineer',
      skills: [
        StudentSkill(name: 'Python', category: 'AI/ML', proficiency: 5),
        StudentSkill(name: 'PyTorch', category: 'AI/ML', proficiency: 5),
        StudentSkill(name: 'Figma', category: 'Design', proficiency: 4),
        StudentSkill(name: 'Flutter', category: 'Mobile', proficiency: 3),
      ],
      interests: ['EdTech', 'Smart Campus'],
      availability: 'available',
      createdAt: '2026-01-01',
    );
    const similarBusyPeer = Student(
      id: 'p2',
      name: 'Same Role Busy',
      email: 'p2@campus.edu',
      college: 'KPR',
      yearOfStudy: 3,
      primaryRole: 'Mobile Developer',
      skills: [
        StudentSkill(name: 'Flutter', category: 'Mobile', proficiency: 4),
        StudentSkill(name: 'SQLite', category: 'Backend', proficiency: 3),
      ],
      availability: 'busy',
      createdAt: '2026-01-01',
    );
    const emptyPeer = Student(
      id: 'p3',
      name: 'New Student',
      email: 'p3@campus.edu',
      college: 'KPR',
      yearOfStudy: 1,
      primaryRole: 'Mobile Developer',
      skills: [],
      availability: 'open_to_invites',
      createdAt: '2026-01-01',
    );

    final ranked = MatchingService.rankMatches(me, [me, similarBusyPeer, emptyPeer, complementaryPeer]);
    expect(ranked, hasLength(3));
    expect(ranked.any((m) => m.student.id == 'me'), isFalse);
    expect(ranked.first.student.id, equals('p1'));
    expect(ranked.first.score, greaterThan(ranked[1].score));
    expect(ranked.first.score, inInclusiveRange(0, 100));
    expect(ranked.first.roleGapFilled, isTrue);
    expect(ranked.first.complementarySkills.map((s) => s.name), contains('Python'));
    expect(ranked.first.sharedSkills.map((s) => s.name), contains('Flutter'));
    expect(ranked.first.sharedInterests, contains('EdTech'));
    expect(ranked.first.reasons, isNotEmpty);
    expect(ranked.last.student.id, equals('p3'));
    expect(ranked.last.reasons.first, contains('No technical skills'));
  });

  testWidgets('Profile screen edits info, adds/deletes skills, and opens peer matching', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('https://github.com/aarav-nair'), findsOneWidget);
    expect(find.text('EdTech'), findsOneWidget);
    expect(find.text('Structured Skills (4)'), findsOneWidget);

    // Edit profile sheet validation + save.
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    final sheetScrollable = find
        .descendant(
          of: find.byType(EditProfileSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.enterText(
      find.widgetWithText(TextFormField, 'GitHub profile URL'),
      'not-a-url',
    );
    await tester.scrollUntilVisible(
      find.text('Save Profile'),
      250,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.text('Save Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Use a valid URL (https://github.com/username)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'GitHub profile URL'),
      -250,
      scrollable: sheetScrollable,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'GitHub profile URL'),
      'https://github.com/aarav-hackmatch',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Interests (comma-separated)'),
      'Robotics, EdTech',
    );
    await tester.scrollUntilVisible(
      find.text('Save Profile'),
      250,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.text('Save Profile'));
    await waitUntil(
      tester,
      () => store.currentUser?.githubUrl == 'https://github.com/aarav-hackmatch',
    );
    expect(find.text('https://github.com/aarav-hackmatch'), findsOneWidget);
    expect(find.text('Robotics'), findsOneWidget);

    // Add technical skill with proficiency slider.
    await tester.tap(find.text('Add Skill'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Skill name *'),
      'GraphQL',
    );
    await tester.tap(find.text('Backend').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), const Offset(120, 0));
    await tester.pumpAndSettle();
    final skillSheetScroll = find
        .descendant(
          of: find.byType(SkillFormSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Save Skill'),
      200,
      scrollable: skillSheetScroll,
    );
    await tester.tap(find.text('Save Skill'));
    await waitUntil(
      tester,
      () => store.currentUser?.skills.length == 5,
    );
    expect(find.text('Structured Skills (5)'), findsOneWidget);

    // Delete added skill.
    final deleteGraphQl = find.byTooltip('Delete GraphQL');
    await tester.scrollUntilVisible(
      deleteGraphQl,
      200,
      scrollable: find.descendant(
        of: find.byType(Scaffold),
        matching: find.byType(Scrollable),
      ).last,
    );
    await tester.ensureVisible(deleteGraphQl);
    await tester.pumpAndSettle();
    await tester.tap(deleteGraphQl);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await waitUntil(
      tester,
      () => store.currentUser?.skills.length == 4,
    );
    expect(find.text('Structured Skills (4)'), findsOneWidget);
  });

  testWidgets('Skill Matching filters teammates and opens peer student profile', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Teams'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Match'));
    await tester.pumpAndSettle();

    expect(find.text('Skill Matching'), findsOneWidget);
    expect(find.text('10 recommended teammates'), findsOneWidget);

    await tester.enterText(find.byType(SearchBar), 'Meera');
    await tester.pumpAndSettle();
    expect(find.text('1 recommended teammate'), findsOneWidget);
    expect(find.text('Meera Krishnan'), findsOneWidget);

    await tester.tap(find.text('Meera Krishnan'));
    await tester.pumpAndSettle();
    expect(find.text('Student Profile'), findsOneWidget);
    expect(find.text('Why Recommended'), findsOneWidget);
    expect(find.text('https://github.com/meera-k'), findsOneWidget);
  });
}
