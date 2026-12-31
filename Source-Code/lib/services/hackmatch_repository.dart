import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../models/hackathon.dart';
import '../models/past_result.dart';
import '../models/student.dart';
import '../models/submission_item.dart';
import '../models/task_item.dart';
import '../models/team.dart';
import '../models/team_member.dart';
import 'database_helper.dart';

class HackMatchSnapshot {
  const HackMatchSnapshot({
    required this.students,
    required this.hackathons,
    required this.teams,
    required this.teamMembers,
    required this.tasks,
    required this.submissionItems,
    required this.pastResults,
  });

  final List<Student> students;
  final List<Hackathon> hackathons;
  final List<Team> teams;
  final List<TeamMember> teamMembers;
  final List<TaskItem> tasks;
  final List<SubmissionItem> submissionItems;
  final List<PastResult> pastResults;
}

class HackMatchRepository {
  HackMatchRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  DatabaseHelper get databaseHelper => _dbHelper;

  Future<HackMatchSnapshot> loadAll() async {
    final db = await _dbHelper.database;

    final studentRows = await db.query(
      AppConstants.tableStudents,
      orderBy: 'is_current_user DESC, name ASC',
    );
    final hackathonRows = await db.query(
      AppConstants.tableHackathons,
      orderBy: 'registration_deadline ASC',
    );
    final teamRows = await db.query(
      AppConstants.tableTeams,
      orderBy: 'created_at DESC',
    );
    final memberRows = await db.query(
      AppConstants.tableTeamMembers,
      orderBy: 'created_at ASC',
    );
    final taskRows = await db.query(
      AppConstants.tableTasks,
      orderBy: 'CASE WHEN due_date IS NULL THEN 1 ELSE 0 END, due_date ASC',
    );
    final submissionRows = await db.query(
      AppConstants.tableSubmissionItems,
      orderBy: 'is_required DESC, is_completed ASC, label ASC',
    );
    final resultRows = await db.query(
      AppConstants.tablePastResults,
      orderBy: 'event_date DESC',
    );

    return HackMatchSnapshot(
      students: studentRows.map(Student.fromDbMap).toList(),
      hackathons: hackathonRows.map(Hackathon.fromDbMap).toList(),
      teams: teamRows.map(Team.fromDbMap).toList(),
      teamMembers: memberRows.map(TeamMember.fromDbMap).toList(),
      tasks: taskRows.map(TaskItem.fromDbMap).toList(),
      submissionItems: submissionRows.map(SubmissionItem.fromDbMap).toList(),
      pastResults: resultRows.map(PastResult.fromDbMap).toList(),
    );
  }

  Future<void> updateStudent(Student student) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableStudents,
      student.toDbMap(),
      where: 'id = ?',
      whereArgs: [student.id],
    );
  }

  Future<void> insertHackathon(Hackathon hackathon) async {
    final db = await _dbHelper.database;
    await db.insert(AppConstants.tableHackathons, hackathon.toDbMap());
  }

  Future<void> updateHackathon(Hackathon hackathon) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableHackathons,
      hackathon.toDbMap(),
      where: 'id = ?',
      whereArgs: [hackathon.id],
    );
  }

  Future<void> setHackathonBookmarked(String id, bool isBookmarked) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableHackathons,
      {'is_bookmarked': isBookmarked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setHackathonRegistrationStatus(String id, String status) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableHackathons,
      {'registration_status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateHackathonNotes(String id, String notes) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableHackathons,
      {'user_notes': notes},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteHackathon(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      AppConstants.tableHackathons,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> createTeamWithLeader({
    required Team team,
    required String leaderRole,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      await txn.insert(AppConstants.tableTeams, team.toDbMap());
      await txn.insert(
        AppConstants.tableTeamMembers,
        TeamMember(
          id: 'tm_${DateTime.now().microsecondsSinceEpoch}',
          teamId: team.id,
          studentId: team.leaderId,
          role: leaderRole,
          status: 'member',
          createdAt: now,
          joinedAt: now,
          updatedAt: now,
        ).toDbMap(),
      );
    });
  }

  Future<void> updateTeam(Team team) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final activeCount = await _activeMemberCount(txn, team.id);
      if (team.maxMembers < activeCount) {
        throw StateError(
          'Capacity (${team.maxMembers}) cannot be less than current members ($activeCount).',
        );
      }
      await txn.update(
        AppConstants.tableTeams,
        team.toDbMap(),
        where: 'id = ?',
        whereArgs: [team.id],
      );
    });
  }

  Future<void> deleteTeam(String teamId) async {
    final db = await _dbHelper.database;
    await db.delete(
      AppConstants.tableTeams,
      where: 'id = ?',
      whereArgs: [teamId],
    );
  }

  Future<void> joinTeam({
    required String teamId,
    required String studentId,
    required String role,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);

      final existingRows = await txn.query(
        AppConstants.tableTeamMembers,
        where: 'team_id = ? AND student_id = ?',
        whereArgs: [teamId, studentId],
      );
      if (existingRows.isNotEmpty) {
        final existing = TeamMember.fromDbMap(existingRows.first);
        if (existing.isActiveMember) {
          throw StateError('Already a member of this team.');
        }
        final activeCount = await _activeMemberCount(txn, teamId);
        if (activeCount >= team.maxMembers) {
          throw StateError('This team has reached capacity.');
        }
        await txn.update(
          AppConstants.tableTeamMembers,
          {
            'role': role,
            'status': 'member',
            'joined_at': now,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [existing.id],
        );
        return;
      }

      final activeCount = await _activeMemberCount(txn, teamId);
      if (activeCount >= team.maxMembers) {
        throw StateError('This team has reached capacity.');
      }

      await txn.insert(
        AppConstants.tableTeamMembers,
        TeamMember(
          id: 'tm_${DateTime.now().microsecondsSinceEpoch}',
          teamId: teamId,
          studentId: studentId,
          role: role,
          status: 'member',
          createdAt: now,
          joinedAt: now,
          updatedAt: now,
        ).toDbMap(),
      );
    });
  }

  Future<void> inviteStudent({
    required String teamId,
    required String studentId,
    required String invitedBy,
    required String role,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);
      if (!team.isLeader(invitedBy)) {
        throw StateError('Only the team leader can invite students.');
      }
      final activeCount = await _activeMemberCount(txn, teamId);
      if (activeCount >= team.maxMembers) {
        throw StateError('This team has reached capacity.');
      }

      final existingRows = await txn.query(
        AppConstants.tableTeamMembers,
        where: 'team_id = ? AND student_id = ?',
        whereArgs: [teamId, studentId],
      );
      if (existingRows.isNotEmpty) {
        final existing = TeamMember.fromDbMap(existingRows.first);
        if (existing.isActiveMember) {
          throw StateError('Student is already a member of this team.');
        }
        if (existing.isPending) {
          throw StateError('A pending invitation already exists for this student.');
        }
        await txn.update(
          AppConstants.tableTeamMembers,
          {
            'role': role,
            'status': 'invited',
            'invited_by': invitedBy,
            'joined_at': null,
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [existing.id],
        );
        return;
      }

      await txn.insert(
        AppConstants.tableTeamMembers,
        TeamMember(
          id: 'tm_${DateTime.now().microsecondsSinceEpoch}',
          teamId: teamId,
          studentId: studentId,
          role: role,
          status: 'invited',
          invitedBy: invitedBy,
          createdAt: now,
          joinedAt: null,
          updatedAt: now,
        ).toDbMap(),
      );
    });
  }

  Future<void> acceptInvitation(String memberId) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppConstants.tableTeamMembers,
        where: 'id = ?',
        whereArgs: [memberId],
      );
      if (rows.isEmpty) throw StateError('Invitation not found.');
      final member = TeamMember.fromDbMap(rows.first);
      if (!member.isPending) {
        throw StateError('This invitation is no longer pending.');
      }
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [member.teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);
      final activeCount = await _activeMemberCount(txn, team.id);
      if (activeCount >= team.maxMembers) {
        throw StateError('This team has reached capacity.');
      }
      await txn.update(
        AppConstants.tableTeamMembers,
        {
          'status': 'member',
          'joined_at': now,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [memberId],
      );
    });
  }

  Future<void> rejectInvitation(String memberId) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppConstants.tableTeamMembers,
        where: 'id = ?',
        whereArgs: [memberId],
      );
      if (rows.isEmpty) throw StateError('Invitation not found.');
      final member = TeamMember.fromDbMap(rows.first);
      if (!member.isPending) {
        throw StateError('This invitation is no longer pending.');
      }
      await txn.update(
        AppConstants.tableTeamMembers,
        {
          'status': 'rejected',
          'joined_at': null,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [memberId],
      );
    });
  }

  Future<void> cancelInvitation({
    required String memberId,
    required String requestedBy,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppConstants.tableTeamMembers,
        where: 'id = ?',
        whereArgs: [memberId],
      );
      if (rows.isEmpty) throw StateError('Invitation not found.');
      final member = TeamMember.fromDbMap(rows.first);
      if (!member.isPending) {
        throw StateError('Only pending invitations can be cancelled.');
      }
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [member.teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);
      if (!team.isLeader(requestedBy)) {
        throw StateError('Only the team leader can cancel invitations.');
      }
      await txn.update(
        AppConstants.tableTeamMembers,
        {
          'status': 'cancelled',
          'joined_at': null,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [memberId],
      );
    });
  }

  Future<void> updateMemberRole({
    required String memberId,
    required String newRole,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableTeamMembers,
      {
        'role': newRole.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [memberId],
    );
  }

  Future<void> transferLeadership({
    required String teamId,
    required String currentLeaderId,
    required String newLeaderId,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);
      if (!team.isLeader(currentLeaderId)) {
        throw StateError('Only the current leader can transfer leadership.');
      }
      final memberRows = await txn.query(
        AppConstants.tableTeamMembers,
        where: 'team_id = ? AND student_id = ? AND status = ?',
        whereArgs: [teamId, newLeaderId, 'member'],
      );
      if (memberRows.isEmpty) {
        throw StateError('New leader must be an active member of the team.');
      }
      await txn.update(
        AppConstants.tableTeams,
        {'leader_id': newLeaderId},
        where: 'id = ?',
        whereArgs: [teamId],
      );
    });
  }

  Future<void> removeMember({
    required String teamId,
    required String studentId,
    required String requestedBy,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);
      if (!team.isLeader(requestedBy)) {
        throw StateError('Only the team leader can remove members.');
      }
      if (team.isLeader(studentId)) {
        throw StateError('Transfer leadership before removing the team leader.');
      }
      await txn.delete(
        AppConstants.tableTeamMembers,
        where: 'team_id = ? AND student_id = ?',
        whereArgs: [teamId, studentId],
      );
    });
  }

  Future<void> leaveTeam({
    required String teamId,
    required String studentId,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [teamId],
      );
      if (teamRows.isEmpty) throw StateError('Team not found.');
      final team = Team.fromDbMap(teamRows.first);
      if (team.isLeader(studentId)) {
        throw StateError(
          'Transfer leadership before leaving the team, or delete the team instead.',
        );
      }
      await txn.delete(
        AppConstants.tableTeamMembers,
        where: 'team_id = ? AND student_id = ? AND status = ?',
        whereArgs: [teamId, studentId, 'member'],
      );
    });
  }

  Future<void> _validateTask(DatabaseExecutor txn, TaskItem task) async {
    if (task.title.trim().isEmpty) {
      throw StateError('Task title cannot be empty.');
    }
    if (!AppConstants.taskPriorities.contains(task.priority)) {
      throw StateError('Invalid task priority: ${task.priority}.');
    }
    if (!AppConstants.taskStatuses.contains(task.status)) {
      throw StateError('Invalid task status: ${task.status}.');
    }
    if (task.dueDate != null &&
        task.dueDate!.trim().isNotEmpty &&
        DateTime.tryParse(task.dueDate!.trim()) == null) {
      throw StateError('Invalid due date format.');
    }
    if (task.teamId != null) {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [task.teamId],
      );
      if (teamRows.isEmpty) {
        throw StateError('Selected team does not exist.');
      }
      final team = Team.fromDbMap(teamRows.first);
      if (team.hackathonId != task.hackathonId) {
        throw StateError('Selected team does not belong to this hackathon.');
      }
      if (task.assigneeId != null) {
        final memberRows = await txn.query(
          AppConstants.tableTeamMembers,
          where: 'team_id = ? AND student_id = ? AND status = ?',
          whereArgs: [task.teamId, task.assigneeId, 'member'],
        );
        if (memberRows.isEmpty) {
          throw StateError(
            'Assignee must be an active member of the selected team.',
          );
        }
      }
    }
  }

  Future<void> insertTask(TaskItem task) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await _validateTask(txn, task);
      await txn.insert(AppConstants.tableTasks, task.toDbMap());
    });
  }

  Future<void> updateTask(TaskItem task) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await _validateTask(txn, task);
      await txn.update(
        AppConstants.tableTasks,
        task.toDbMap(),
        where: 'id = ?',
        whereArgs: [task.id],
      );
    });
  }

  Future<void> updateTaskStatus(String id, String status) async {
    if (!AppConstants.taskStatuses.contains(status)) {
      throw StateError('Invalid task status: $status.');
    }
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableTasks,
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteTask(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      AppConstants.tableTasks,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> _validateSubmissionItem(
    DatabaseExecutor txn,
    SubmissionItem item,
  ) async {
    if (item.label.trim().isEmpty) {
      throw StateError('Deliverable label cannot be empty.');
    }
    if (!AppConstants.submissionItemTypes.contains(item.itemType)) {
      throw StateError('Invalid deliverable type: ${item.itemType}.');
    }
    if (item.expectsUrl && item.urlOrValue.trim().isNotEmpty) {
      final uri = Uri.tryParse(item.urlOrValue.trim());
      if (uri == null ||
          !uri.hasScheme ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          uri.host.isEmpty) {
        throw StateError('Enter a valid http:// or https:// URL.');
      }
    }
    if (item.teamId != null) {
      final teamRows = await txn.query(
        AppConstants.tableTeams,
        where: 'id = ?',
        whereArgs: [item.teamId],
      );
      if (teamRows.isEmpty) {
        throw StateError('Selected team does not exist.');
      }
      final team = Team.fromDbMap(teamRows.first);
      if (team.hackathonId != item.hackathonId) {
        throw StateError('Selected team does not belong to this hackathon.');
      }
    }
  }

  Future<void> insertSubmissionItem(SubmissionItem item) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await _validateSubmissionItem(txn, item);
      await txn.insert(AppConstants.tableSubmissionItems, item.toDbMap());
    });
  }

  Future<void> updateSubmissionItem(SubmissionItem item) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await _validateSubmissionItem(txn, item);
      await txn.update(
        AppConstants.tableSubmissionItems,
        item.toDbMap(),
        where: 'id = ?',
        whereArgs: [item.id],
      );
    });
  }

  Future<void> setSubmissionItemCompleted(String id, bool isCompleted) async {
    final db = await _dbHelper.database;
    await db.update(
      AppConstants.tableSubmissionItems,
      {
        'is_completed': isCompleted ? 1 : 0,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteSubmissionItem(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      AppConstants.tableSubmissionItems,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> _activeMemberCount(DatabaseExecutor txn, String teamId) async {
    final rows = await txn.rawQuery(
      'SELECT COUNT(*) AS count FROM ${AppConstants.tableTeamMembers} WHERE team_id = ? AND status = ?',
      [teamId, 'member'],
    );
    return (rows.first['count'] as int?) ?? 0;
  }

  Future<void> resetDemoData() => _dbHelper.resetDemoData();
}
