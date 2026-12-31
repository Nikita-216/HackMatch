import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/core/constants.dart';
import 'package:hackmatch/core/seed_data.dart';
import 'package:hackmatch/models/student.dart';
import 'package:hackmatch/services/database_helper.dart';
import 'package:hackmatch/services/hackmatch_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper dbHelper;
  late HackMatchRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    dbHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    repository = HackMatchRepository(dbHelper);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  test('creates exactly the seven required tables and no legacy names', () async {
    final db = await dbHelper.database;
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
    );
    final tableNames = rows.map((row) => row['name']! as String).toSet();

    expect(tableNames, equals(AppConstants.requiredTables.toSet()));
    expect(tableNames, hasLength(7));
    expect(tableNames.contains('users'), isFalse);
    expect(tableNames.contains('skills'), isFalse);
    expect(tableNames.contains('user_skills'), isFalse);
  });

  test('team_members enforces required created_at and nullable joined_at', () async {
    final db = await dbHelper.database;
    final info = await db.rawQuery('PRAGMA table_info(${AppConstants.tableTeamMembers})');
    final columns = {
      for (final row in info) row['name']! as String: row,
    };

    expect(columns.containsKey('created_at'), isTrue);
    expect(columns['created_at']!['notnull'], equals(1));
    expect(columns.containsKey('joined_at'), isTrue);
    expect(columns['joined_at']!['notnull'], equals(0));

    // Pending invitation with NULL joined_at succeeds.
    await db.insert(AppConstants.tableTeamMembers, {
      'id': 'tm_test_invited',
      'team_id': 'team_01',
      'student_id': 'stu_05',
      'role': 'Frontend Developer',
      'status': 'invited',
      'created_at': '2026-12-31T10:00:00.000Z',
      'joined_at': null,
    });

    // Missing/NULL created_at fails NOT NULL constraint.
    expect(
      () => db.insert(AppConstants.tableTeamMembers, {
        'id': 'tm_test_invalid',
        'team_id': 'team_01',
        'student_id': 'stu_06',
        'role': 'Cloud / DevOps',
        'status': 'invited',
        'created_at': null,
        'joined_at': null,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('seeds all seven tables with realistic linked records idempotently', () async {
    final db = await dbHelper.database;
    await DatabaseHelper.seedIfEmpty(db);

    final snapshot = await repository.loadAll();
    expect(snapshot.students.length, SeedData.students.length);
    expect(snapshot.hackathons.length, SeedData.hackathons.length);
    expect(snapshot.teams.length, SeedData.teams.length);
    expect(snapshot.teamMembers.length, SeedData.teamMembers.length);
    expect(snapshot.tasks.length, SeedData.tasks.length);
    expect(snapshot.submissionItems.length, SeedData.submissionItems.length);
    expect(snapshot.pastResults.length, SeedData.pastResults.length);

    final pendingInvites =
        snapshot.teamMembers.where((member) => member.status != 'member');
    expect(pendingInvites, isNotEmpty);
    for (final invite in pendingInvites) {
      expect(invite.createdAt, isNotEmpty);
      expect(invite.joinedAt, isNull);
    }
  });

  test('enforces single current student, unique constraints, and foreign keys', () async {
    final db = await dbHelper.database;

    // Second current user fails partial unique index.
    expect(
      () => db.insert(AppConstants.tableStudents, {
        'id': 'stu_dup_me',
        'name': 'Second User',
        'email': 'second@campus.edu',
        'college': 'Test College',
        'year_of_study': 2,
        'primary_role': 'Backend Engineer',
        'skills_json': '[]',
        'availability': 'available',
        'is_current_user': 1,
        'created_at': '2026-12-31T10:00:00.000Z',
      }),
      throwsA(isA<DatabaseException>()),
    );

    // Duplicate team_members (team_id, student_id) fails UNIQUE constraint.
    expect(
      () => db.insert(AppConstants.tableTeamMembers, {
        'id': 'tm_dup',
        'team_id': 'team_01',
        'student_id': 'stu_me',
        'role': 'Mobile Developer',
        'status': 'member',
        'created_at': '2026-12-31T10:00:00.000Z',
        'joined_at': '2026-12-31T10:00:00.000Z',
      }),
      throwsA(isA<DatabaseException>()),
    );

    // Orphaned hackathon FK on teams fails because PRAGMA foreign_keys = ON.
    expect(
      () => db.insert(AppConstants.tableTeams, {
        'id': 'team_orphan',
        'hackathon_id': 'missing_hack',
        'name': 'Ghost Team',
        'invite_code': 'HM-GHOST',
        'max_members': 4,
        'created_by': 'stu_me',
        'created_at': '2026-12-31T10:00:00.000Z',
      }),
      throwsA(isA<DatabaseException>()),
    );

    // Invalid year_of_study fails CHECK constraint.
    expect(
      () => db.insert(AppConstants.tableStudents, {
        'id': 'stu_bad_year',
        'name': 'Bad Year',
        'email': 'badyear@campus.edu',
        'college': 'Test College',
        'year_of_study': 9,
        'primary_role': 'UI/UX Designer',
        'skills_json': '[]',
        'availability': 'available',
        'is_current_user': 0,
        'created_at': '2026-12-31T10:00:00.000Z',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('cascades deletes from hackathons and preserves past_results snapshot', () async {
    final db = await dbHelper.database;
    await db.insert(AppConstants.tablePastResults, {
      'id': 'res_linked',
      'hackathon_id': 'hack_01',
      'event_title': 'Smart Campus Sprint 2027',
      'team_name': 'ByteBuilders',
      'project_title': 'Campus Demo',
      'track': 'Smart Campus',
      'placement': 'Finalist',
      'event_date': '2027-01-14',
      'created_at': '2027-01-14T18:00:00.000Z',
    });

    await db.delete(AppConstants.tableHackathons, where: 'id = ?', whereArgs: ['hack_01']);

    final teamsLeft = await db.query(AppConstants.tableTeams, where: 'id = ?', whereArgs: ['team_01']);
    final tasksLeft = await db.query(AppConstants.tableTasks, where: 'hackathon_id = ?', whereArgs: ['hack_01']);
    final subsLeft = await db.query(AppConstants.tableSubmissionItems, where: 'hackathon_id = ?', whereArgs: ['hack_01']);
    final linkedResult = await db.query(AppConstants.tablePastResults, where: 'id = ?', whereArgs: ['res_linked']);

    expect(teamsLeft, isEmpty);
    expect(tasksLeft, isEmpty);
    expect(subsLeft, isEmpty);
    expect(linkedResult, hasLength(1));
    expect(linkedResult.first['hackathon_id'], isNull);
    expect(linkedResult.first['event_title'], equals('Smart Campus Sprint 2027'));

    await dbHelper.resetDemoData();
    final restored = await repository.loadAll();
    expect(restored.hackathons.length, SeedData.hackathons.length);
    expect(restored.teams.length, SeedData.teams.length);
    expect(restored.pastResults.length, SeedData.pastResults.length);
  });

  test('decodes structured student skills_json safely', () {
    const sample = [
      StudentSkill(name: 'Flutter', category: 'Mobile', proficiency: 5),
      StudentSkill(name: 'SQLite', category: 'Backend', proficiency: 4),
    ];
    final encoded = StudentSkill.encodeList(sample);
    final decoded = StudentSkill.decodeList(encoded);

    expect(decoded, hasLength(2));
    expect(decoded.first.name, equals('Flutter'));
    expect(decoded.first.proficiency, equals(5));
    expect(decoded.last.category, equals('Backend'));

    expect(StudentSkill.decodeList('not valid json'), isEmpty);
    expect(StudentSkill.decodeList('[{"name":"OnlyName"}]'), isEmpty);
  });
}
