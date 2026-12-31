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

  Future<void> resetDemoData() => _dbHelper.resetDemoData();
}
