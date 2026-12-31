import 'package:flutter_test/flutter_test.dart';
import 'package:hackmatch/app.dart';
import 'package:hackmatch/core/constants.dart';
import 'package:hackmatch/providers/hackmatch_store.dart';
import 'package:hackmatch/screens/team_form_sheet.dart';
import 'package:hackmatch/services/database_helper.dart';
import 'package:hackmatch/services/hackmatch_repository.dart';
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

  test('upgradeSchema v2 to v3 adds leader_id and expands team_members statuses safely', () async {
    final v2Db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        singleInstance: false,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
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
              interests_json TEXT NOT NULL DEFAULT '[]',
              bio TEXT NOT NULL DEFAULT '',
              github_url TEXT NOT NULL DEFAULT '',
              availability TEXT NOT NULL DEFAULT 'available',
              is_current_user INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppConstants.tableHackathons} (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              organizer TEXT NOT NULL,
              mode TEXT NOT NULL,
              location TEXT NOT NULL,
              registration_deadline TEXT NOT NULL,
              start_date TEXT NOT NULL,
              end_date TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppConstants.tableTeams} (
              id TEXT PRIMARY KEY,
              hackathon_id TEXT NOT NULL,
              name TEXT NOT NULL,
              target_track TEXT NOT NULL DEFAULT '',
              idea_summary TEXT NOT NULL DEFAULT '',
              invite_code TEXT NOT NULL UNIQUE,
              max_members INTEGER NOT NULL DEFAULT 4,
              created_by TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppConstants.tableTeamMembers} (
              id TEXT PRIMARY KEY,
              team_id TEXT NOT NULL,
              student_id TEXT NOT NULL,
              role TEXT NOT NULL,
              status TEXT NOT NULL CHECK (status IN ('member', 'invited', 'requested')),
              created_at TEXT NOT NULL,
              joined_at TEXT,
              UNIQUE(team_id, student_id)
            )
          ''');
          await db.insert(AppConstants.tableStudents, {
            'id': 's1',
            'name': 'Leader',
            'email': 'l@campus.edu',
            'college': 'Test',
            'year_of_study': 3,
            'primary_role': 'Mobile Developer',
            'created_at': '2026-01-01',
          });
          await db.insert(AppConstants.tableHackathons, {
            'id': 'h1',
            'title': 'Hack',
            'organizer': 'Org',
            'mode': 'online',
            'location': 'Online',
            'registration_deadline': '2027-01-10',
            'start_date': '2027-01-12',
            'end_date': '2027-01-14',
            'created_at': '2026-01-01',
          });
          await db.insert(AppConstants.tableTeams, {
            'id': 't1',
            'hackathon_id': 'h1',
            'name': 'Legacy Team',
            'invite_code': 'HM-LEG1',
            'created_by': 's1',
            'created_at': '2026-01-01',
          });
          await db.insert(AppConstants.tableTeamMembers, {
            'id': 'm1',
            'team_id': 't1',
            'student_id': 's1',
            'role': 'Mobile Developer',
            'status': 'member',
            'created_at': '2026-01-01',
            'joined_at': '2026-01-01',
          });
        },
      ),
    );

    await DatabaseHelper.upgradeSchema(v2Db, 2, 3);

    final teams = await v2Db.query(AppConstants.tableTeams);
    expect(teams.first['leader_id'], equals('s1'));

    // New statuses ('rejected', 'cancelled') are now allowed in team_members.
    await v2Db.insert(AppConstants.tableStudents, {
      'id': 's2',
      'name': 'Peer',
      'email': 'p@campus.edu',
      'college': 'Test',
      'year_of_study': 2,
      'primary_role': 'UI/UX Designer',
      'created_at': '2026-01-01',
    });
    await v2Db.insert(AppConstants.tableTeamMembers, {
      'id': 'm2',
      'team_id': 't1',
      'student_id': 's2',
      'role': 'UI/UX Designer',
      'status': 'cancelled',
      'invited_by': 's1',
      'created_at': '2026-01-01',
      'joined_at': null,
      'updated_at': '2026-01-02',
    });
    final members = await v2Db.query(AppConstants.tableTeamMembers);
    expect(members, hasLength(2));
    await v2Db.close();
  });

  test('team creation, editing, capacity validation, and duplicate membership prevention', () async {
    final before = store.teams.length;
    await store.createTeam(
      hackathonId: 'hack_02',
      name: 'CloudSprinters',
      targetTrack: 'Developer Tools',
      ideaSummary: 'Local-first dev dashboard.',
      maxMembers: 2,
    );
    expect(store.teams.length, equals(before + 1));

    final created = store.teams.firstWhere((t) => t.name == 'CloudSprinters');
    expect(created.leaderId, equals('stu_me'));
    expect(store.memberCountForTeam(created.id), equals(1));

    await store.updateTeamDetails(
      created.copyWith(name: 'CloudSprinters Pro', targetTrack: 'Applied AI'),
    );
    final updated = store.teamById(created.id)!;
    expect(updated.name, equals('CloudSprinters Pro'));
    expect(updated.targetTrack, equals('Applied AI'));

    // Duplicate membership blocked.
    await expectLater(
      () => store.joinTeam(created.id),
      throwsA(isA<StateError>()),
    );

    // Fill remaining slot by inviting + accepting a peer.
    await store.inviteStudentToTeam(teamId: created.id, studentId: 'stu_05');
    final invite = store.membershipFor(created.id, 'stu_05')!;
    expect(invite.status, equals('invited'));
    expect(invite.joinedAt, isNull);
    await store.acceptTeamInvitation(invite.id);

    expect(store.memberCountForTeam(created.id), equals(2));

    // Team at capacity (2/2): cannot invite more or shrink capacity.
    await expectLater(
      () => store.inviteStudentToTeam(teamId: created.id, studentId: 'stu_06'),
      throwsA(isA<StateError>()),
    );
  });

  test('invitation lifecycle handles pending duplicates, reject, cancel, re-invite, and accept', () async {
    const teamId = 'team_01'; // ByteBuilders (led by stu_me, 2/4 members)

    // Existing pending invite to stu_03 (tm_03) blocks duplicate pending invite.
    await expectLater(
      () => store.inviteStudentToTeam(teamId: teamId, studentId: 'stu_03'),
      throwsA(isA<StateError>()),
    );

    // Cancel pending invite tm_03.
    await store.cancelTeamInvitation('tm_03');
    final cancelled = store.membershipFor(teamId, 'stu_03')!;
    expect(cancelled.status, equals('cancelled'));
    expect(cancelled.invitationStatusLabel, equals('Cancelled'));
    expect(cancelled.joinedAt, isNull);

    // Re-invite after cancellation works.
    await store.inviteStudentToTeam(teamId: teamId, studentId: 'stu_03');
    final reinvited = store.membershipFor(teamId, 'stu_03')!;
    expect(reinvited.status, equals('invited'));
    expect(reinvited.invitationStatusLabel, equals('Pending'));

    // Reject and re-invite stu_06.
    await store.inviteStudentToTeam(teamId: teamId, studentId: 'stu_06');
    final stu06Invite = store.membershipFor(teamId, 'stu_06')!;
    await store.rejectTeamInvitation(stu06Invite.id);
    expect(store.membershipFor(teamId, 'stu_06')!.status, equals('rejected'));
    expect(store.membershipFor(teamId, 'stu_06')!.invitationStatusLabel, equals('Rejected'));

    // Accept stu_03 invitation -> updates active membership and keeps invitedBy.
    await store.acceptTeamInvitation(reinvited.id);
    final accepted = store.membershipFor(teamId, 'stu_03')!;
    expect(accepted.status, equals('member'));
    expect(accepted.invitationStatusLabel, equals('Accepted'));
    expect(accepted.joinedAt, isNotNull);
    expect(accepted.invitedBy, equals('stu_me'));
    expect(store.memberCountForTeam(teamId), equals(3));
  });

  test('joining, leaving, leadership transfer, and leader-removal guard', () async {
    // Join open peer team EcoSense (team_04).
    expect(store.isCurrentUserInTeam('team_04'), isFalse);
    await store.joinTeam('team_04');
    expect(store.isCurrentUserInTeam('team_04'), isTrue);

    // Non-leader can leave cleanly.
    await store.leaveTeam('team_04');
    expect(store.isCurrentUserInTeam('team_04'), isFalse);

    // Leader of ByteBuilders (team_01) cannot be removed or leave without transfer.
    await expectLater(
      () => store.removeTeamMember(teamId: 'team_01', studentId: 'stu_me'),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      () => store.leaveTeam('team_01'),
      throwsA(isA<StateError>()),
    );

    // Transfer leadership to active member stu_04, then former leader can leave.
    await store.transferTeamLeadership(teamId: 'team_01', newLeaderId: 'stu_04');
    expect(store.teamById('team_01')!.leaderId, equals('stu_04'));
    await store.leaveTeam('team_01');
    expect(store.isCurrentUserInTeam('team_01'), isFalse);
  });

  test('skill matching integration excludes active team members and recommends peers', () async {
    final recs = store.recommendedTeammatesForTeam('team_01');
    final recIds = recs.map((m) => m.student.id).toSet();
    expect(recIds.contains('stu_me'), isFalse);
    expect(recIds.contains('stu_04'), isFalse); // already active member
    expect(recs.first.score, inInclusiveRange(0, 100));
    expect(recs.first.reasons, isNotEmpty);
  });

  testWidgets('TeamsScreen creates a team, accepts incoming invite, and invites matched peer', (tester) async {
    await tester.pumpWidget(HackMatchApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Teams'));
    await tester.pumpAndSettle();

    // Accept incoming invite from NeuralNova in Invites tab.
    await tester.tap(find.textContaining('Invites'));
    await tester.pumpAndSettle();
    expect(find.text('NeuralNova'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
    await waitUntil(tester, () => store.isCurrentUserInTeam('team_03'));
    expect(store.isCurrentUserInTeam('team_03'), isTrue);

    // Clear the confirmation SnackBar so the FAB isn't obscured.
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
        .clearSnackBars();
    await tester.pumpAndSettle();

    // Create team via TeamFormSheet with validation check.
    await tester.tap(find.text('Create Team'));
    await tester.pumpAndSettle();
    final sheetScroll = find
        .descendant(
          of: find.byType(TeamFormSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Create Team'),
      250,
      scrollable: sheetScroll,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create Team'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a team name'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Team name *'),
      -250,
      scrollable: sheetScroll,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Team name *'),
      'M4 Builders',
    );
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Create Team'),
      250,
      scrollable: sheetScroll,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create Team'));
    await waitUntil(tester, () => store.teams.any((t) => t.name == 'M4 Builders'));

    // Open My Teams -> M4 Builders -> invite a recommended teammate directly.
    await tester.tap(find.textContaining('My Teams'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('M4 Builders'));
    await tester.pumpAndSettle();
    expect(find.text('Team Details'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recommended Teammates'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    final inviteButton = find.widgetWithText(FilledButton, 'Invite').first;
    await tester.ensureVisible(inviteButton);
    await tester.pumpAndSettle();
    await tester.tap(inviteButton);
    final newTeam = store.teams.firstWhere((t) => t.name == 'M4 Builders');
    await waitUntil(
      tester,
      () => store.membersForTeam(newTeam.id).any((m) => m.status == 'invited'),
    );
    expect(
      store.membersForTeam(newTeam.id).where((m) => m.status == 'invited'),
      isNotEmpty,
    );
  });
}
