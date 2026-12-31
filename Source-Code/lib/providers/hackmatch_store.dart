import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_event.dart';
import '../models/hackathon.dart';
import '../models/match_result.dart';
import '../models/notification_settings.dart';
import '../models/past_result.dart';
import '../models/recommendation.dart';
import '../models/student.dart';
import '../models/submission_item.dart';
import '../models/task_item.dart';
import '../models/team.dart';
import '../models/team_member.dart';
import '../services/backup_service.dart';
import '../services/calendar_service.dart';
import '../services/hackmatch_repository.dart';
import '../services/matching_service.dart';
import '../services/notification_service.dart';
import '../services/recommendation_service.dart';

class RecentActivityItem {
  const RecentActivityItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.targetType,
    required this.targetId,
  });

  final String title;
  final String subtitle;
  final String timestamp;
  final String targetType; // 'task' | 'team' | 'hackathon' | 'profile'
  final String targetId;
}

class TeamTaskProgress {
  const TeamTaskProgress({
    required this.team,
    required this.total,
    required this.completed,
    required this.inProgress,
    required this.pending,
    required this.overdue,
  });

  final Team team;
  final int total;
  final int completed;
  final int inProgress;
  final int pending;
  final int overdue;

  double get completionRatio => total == 0 ? 0 : completed / total;
}

class MemberTaskProgress {
  const MemberTaskProgress({
    required this.student,
    required this.total,
    required this.completed,
    required this.inProgress,
    required this.pending,
    required this.overdue,
  });

  final Student student;
  final int total;
  final int completed;
  final int inProgress;
  final int pending;
  final int overdue;

  double get completionRatio => total == 0 ? 0 : completed / total;
}

class HackMatchStore extends ChangeNotifier {
  HackMatchStore(
    this._repository, {
    NotificationService? notificationService,
  })  : _notificationService = notificationService ?? NotificationService(),
        _backupService = BackupService(_repository.databaseHelper);

  static const _prefThemeMode = 'hackmatch_theme_mode';
  static const _prefNotificationSettings = 'hackmatch_notification_settings';

  final HackMatchRepository _repository;
  final NotificationService _notificationService;
  final BackupService _backupService;

  bool _isLoading = true;
  String? _errorMessage;
  ThemeMode _themeMode = ThemeMode.system;
  NotificationSettings _notificationSettings = const NotificationSettings();
  List<PlannedReminder> _plannedReminders = const [];

  List<Student> _students = const [];
  List<Hackathon> _hackathons = const [];
  List<Team> _teams = const [];
  List<TeamMember> _teamMembers = const [];
  List<TaskItem> _tasks = const [];
  List<SubmissionItem> _submissionItems = const [];
  List<PastResult> _pastResults = const [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ThemeMode get themeMode => _themeMode;
  NotificationSettings get notificationSettings => _notificationSettings;
  NotificationService get notificationService => _notificationService;
  List<PlannedReminder> get plannedReminders => _plannedReminders;

  List<Student> get students => _students;
  List<Hackathon> get hackathons => _hackathons;
  List<Team> get teams => _teams;
  List<TeamMember> get teamMembers => _teamMembers;
  List<TaskItem> get tasks => _tasks;
  List<SubmissionItem> get submissionItems => _submissionItems;
  List<PastResult> get pastResults => _pastResults;

  Student? get currentUser {
    for (final student in _students) {
      if (student.isCurrentUser) return student;
    }
    return _students.isNotEmpty ? _students.first : null;
  }

  List<Student> get peerStudents =>
      _students.where((student) => !student.isCurrentUser).toList();

  List<Hackathon> get registeredHackathons => _hackathons
      .where((h) => h.registrationStatus == 'registered' || h.registrationStatus == 'submitted')
      .toList();

  List<Hackathon> get bookmarkedHackathons =>
      _hackathons.where((h) => h.isBookmarked).toList();

  List<TaskItem> get openTasks => _tasks.where((t) => !t.isDone).toList();

  int get completedRequiredSubmissions => _submissionItems
      .where((item) => item.isRequired && item.isCompleted)
      .length;

  int get totalRequiredSubmissions =>
      _submissionItems.where((item) => item.isRequired).length;

  double get submissionReadiness {
    final total = totalRequiredSubmissions;
    if (total == 0) return 0;
    return completedRequiredSubmissions / total;
  }

  Hackathon? get nextDeadlineHackathon {
    final active = registeredHackathons;
    if (active.isNotEmpty) return active.first;
    return _hackathons.isNotEmpty ? _hackathons.first : null;
  }

  Student? studentById(String id) {
    for (final student in _students) {
      if (student.id == id) return student;
    }
    return null;
  }

  List<MatchResult> get matchedStudents =>
      MatchingService.rankMatches(currentUser, peerStudents);

  MatchResult? matchForStudent(String studentId) {
    final me = currentUser;
    final peer = studentById(studentId);
    if (me == null || peer == null || peer.id == me.id) return null;
    return MatchingService.evaluate(me, peer);
  }

  List<String> get availablePeerSkills {
    final names = <String>{};
    for (final peer in peerStudents) {
      for (final skill in peer.skills) {
        final trimmed = skill.name.trim();
        if (trimmed.isNotEmpty) names.add(trimmed);
      }
    }
    final sorted = names.toList()..sort();
    return sorted;
  }

  List<MatchResult> filterMatches({
    String query = '',
    String? role,
    String? availability,
    String? skill,
    int minScore = 0,
  }) {
    final q = query.trim().toLowerCase();
    return matchedStudents.where((match) {
      final s = match.student;
      if (match.score < minScore) return false;
      if (role != null && role.isNotEmpty && s.primaryRole != role) return false;
      if (availability != null &&
          availability.isNotEmpty &&
          s.availability != availability) {
        return false;
      }
      if (skill != null &&
          skill.isNotEmpty &&
          !s.skills.any((sk) => sk.name.toLowerCase() == skill.toLowerCase())) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          s.name,
          s.college,
          s.primaryRole,
          s.bio,
          ...s.interests,
          ...s.skills.map((sk) => sk.name),
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> updateCurrentStudent(Student updated) async {
    await _repository.updateStudent(updated.copyWith(isCurrentUser: true));
    await _reloadFromDb();
  }

  Future<void> upsertCurrentUserSkill(
    StudentSkill skill, {
    String? replacingName,
  }) async {
    final me = currentUser;
    if (me == null) return;
    final normalizedNew = skill.name.trim().toLowerCase();
    final normalizedOld = replacingName?.trim().toLowerCase();

    final updatedSkills = <StudentSkill>[];
    var replaced = false;
    for (final existing in me.skills) {
      final key = existing.name.trim().toLowerCase();
      if (key == normalizedOld || key == normalizedNew) {
        if (!replaced) {
          updatedSkills.add(skill.copyWith(name: skill.name.trim()));
          replaced = true;
        }
      } else {
        updatedSkills.add(existing);
      }
    }
    if (!replaced) {
      updatedSkills.add(skill.copyWith(name: skill.name.trim()));
    }

    await _repository.updateStudent(me.copyWith(skills: updatedSkills));
    await _reloadFromDb();
  }

  Future<void> deleteCurrentUserSkill(String skillName) async {
    final me = currentUser;
    if (me == null) return;
    final target = skillName.trim().toLowerCase();
    final updatedSkills = me.skills
        .where((s) => s.name.trim().toLowerCase() != target)
        .toList();
    await _repository.updateStudent(me.copyWith(skills: updatedSkills));
    await _reloadFromDb();
  }

  String hackathonTitle(String hackathonId) {
    for (final h in _hackathons) {
      if (h.id == hackathonId) return h.title;
    }
    return 'Hackathon';
  }

  Hackathon? hackathonById(String id) {
    for (final h in _hackathons) {
      if (h.id == id) return h;
    }
    return null;
  }

  List<String> get availableTracks {
    final tracks = <String>{};
    for (final h in _hackathons) {
      for (final t in h.tracks) {
        final trimmed = t.trim();
        if (trimmed.isNotEmpty) tracks.add(trimmed);
      }
    }
    final sorted = tracks.toList()..sort();
    return sorted;
  }

  List<Hackathon> filterHackathons({
    String query = '',
    String? mode,
    String? status,
    String? track,
    bool bookmarkedOnly = false,
  }) {
    final q = query.trim().toLowerCase();
    return _hackathons.where((h) {
      if (bookmarkedOnly && !h.isBookmarked) return false;
      if (mode != null && mode.isNotEmpty && h.mode != mode) return false;
      if (status != null && status.isNotEmpty && h.registrationStatus != status) {
        return false;
      }
      if (track != null &&
          track.isNotEmpty &&
          !h.tracks.any((t) => t.toLowerCase() == track.toLowerCase())) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          h.title,
          h.organizer,
          h.location,
          h.description,
          ...h.tracks,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  List<Team> teamsForHackathon(String hackathonId) =>
      _teams.where((team) => team.hackathonId == hackathonId).toList();

  List<TaskItem> tasksForHackathon(String hackathonId) =>
      _tasks.where((task) => task.hackathonId == hackathonId).toList();

  List<SubmissionItem> submissionItemsForHackathon(String hackathonId) =>
      _submissionItems.where((item) => item.hackathonId == hackathonId).toList();

  int memberCountForTeam(String teamId, {bool activeOnly = true}) =>
      _teamMembers
          .where(
            (m) => m.teamId == teamId && (!activeOnly || m.status == 'member'),
          )
          .length;

  Team? teamById(String id) {
    for (final team in _teams) {
      if (team.id == id) return team;
    }
    return null;
  }

  List<TeamMember> membersForTeam(String teamId, {bool activeOnly = false}) =>
      _teamMembers
          .where((m) => m.teamId == teamId && (!activeOnly || m.isActiveMember))
          .toList();

  TeamMember? membershipFor(String teamId, String studentId) {
    for (final m in _teamMembers) {
      if (m.teamId == teamId && m.studentId == studentId) return m;
    }
    return null;
  }

  bool isCurrentUserInTeam(String teamId) {
    final me = currentUser;
    if (me == null) return false;
    final record = membershipFor(teamId, me.id);
    return record != null && record.isActiveMember;
  }

  bool isCurrentUserLeaderOf(String teamId) {
    final me = currentUser;
    final team = teamById(teamId);
    if (me == null || team == null) return false;
    return team.isLeader(me.id);
  }

  List<Team> get myTeams =>
      _teams.where((team) => isCurrentUserInTeam(team.id)).toList();

  List<Team> get availableTeams =>
      _teams.where((team) => !isCurrentUserInTeam(team.id)).toList();

  List<TeamMember> get incomingInvitations {
    final me = currentUser;
    if (me == null) return const [];
    return _teamMembers
        .where(
          (m) =>
              m.studentId == me.id &&
              (m.status == 'invited' ||
                  m.status == 'rejected' ||
                  m.status == 'cancelled' ||
                  (m.status == 'member' && m.invitedBy != null)),
        )
        .toList();
  }

  List<TeamMember> get outgoingInvitations {
    final me = currentUser;
    if (me == null) return const [];
    final ledTeamIds = {
      for (final team in _teams)
        if (team.isLeader(me.id)) team.id,
    };
    return _teamMembers
        .where(
          (m) =>
              ledTeamIds.contains(m.teamId) &&
              m.studentId != me.id &&
              (m.invitedBy == me.id || m.status == 'requested' || m.status != 'member'),
        )
        .toList();
  }

  int get pendingIncomingInvitationCount => incomingInvitations
      .where((m) => m.status == 'invited')
      .length;

  List<MatchResult> recommendedTeammatesForTeam(String teamId) {
    final me = currentUser;
    if (me == null) return const [];
    final activeIds = {
      for (final m in membersForTeam(teamId, activeOnly: true)) m.studentId,
    };
    final candidates = _students
        .where((student) => !activeIds.contains(student.id) && student.id != me.id)
        .toList();
    return MatchingService.rankMatches(me, candidates);
  }

  String generateInviteCode() {
    final raw = DateTime.now().microsecondsSinceEpoch.toRadixString(36).toUpperCase();
    final suffix = raw.length >= 6 ? raw.substring(raw.length - 6) : raw.padLeft(6, '0');
    return 'HM-$suffix';
  }

  Future<void> createTeam({
    required String hackathonId,
    required String name,
    required String targetTrack,
    required String ideaSummary,
    required int maxMembers,
    String? leaderRole,
  }) async {
    final me = currentUser;
    if (me == null) throw StateError('No active student profile.');
    final now = DateTime.now().toUtc().toIso8601String();
    final team = Team(
      id: 'team_${DateTime.now().microsecondsSinceEpoch}',
      hackathonId: hackathonId,
      name: name.trim(),
      targetTrack: targetTrack.trim(),
      ideaSummary: ideaSummary.trim(),
      inviteCode: generateInviteCode(),
      maxMembers: maxMembers.clamp(2, 8),
      createdBy: me.id,
      leaderId: me.id,
      createdAt: now,
    );
    await _repository.createTeamWithLeader(
      team: team,
      leaderRole: leaderRole ?? me.primaryRole,
    );
    await _reloadFromDb();
  }

  Future<void> updateTeamDetails(Team team) async {
    await _repository.updateTeam(team);
    await _reloadFromDb();
  }

  Future<void> deleteTeam(String teamId) async {
    await _repository.deleteTeam(teamId);
    await _reloadFromDb();
  }

  Future<void> joinTeam(String teamId, {String? role}) async {
    final me = currentUser;
    if (me == null) throw StateError('No active student profile.');
    await _repository.joinTeam(
      teamId: teamId,
      studentId: me.id,
      role: role ?? me.primaryRole,
    );
    await _reloadFromDb();
  }

  Future<void> inviteStudentToTeam({
    required String teamId,
    required String studentId,
    String? role,
  }) async {
    final me = currentUser;
    final peer = studentById(studentId);
    if (me == null) throw StateError('No active student profile.');
    if (peer == null) throw StateError('Student not found.');
    await _repository.inviteStudent(
      teamId: teamId,
      studentId: studentId,
      invitedBy: me.id,
      role: role ?? peer.primaryRole,
    );
    await _reloadFromDb();
  }

  Future<void> acceptTeamInvitation(String memberId) async {
    await _repository.acceptInvitation(memberId);
    await _reloadFromDb();
  }

  Future<void> rejectTeamInvitation(String memberId) async {
    await _repository.rejectInvitation(memberId);
    await _reloadFromDb();
  }

  Future<void> cancelTeamInvitation(String memberId) async {
    final me = currentUser;
    if (me == null) throw StateError('No active student profile.');
    await _repository.cancelInvitation(memberId: memberId, requestedBy: me.id);
    await _reloadFromDb();
  }

  Future<void> updateTeamMemberRole(String memberId, String role) async {
    await _repository.updateMemberRole(memberId: memberId, newRole: role);
    await _reloadFromDb();
  }

  Future<void> transferTeamLeadership({
    required String teamId,
    required String newLeaderId,
  }) async {
    final me = currentUser;
    if (me == null) throw StateError('No active student profile.');
    await _repository.transferLeadership(
      teamId: teamId,
      currentLeaderId: me.id,
      newLeaderId: newLeaderId,
    );
    await _reloadFromDb();
  }

  Future<void> removeTeamMember({
    required String teamId,
    required String studentId,
  }) async {
    final me = currentUser;
    if (me == null) throw StateError('No active student profile.');
    await _repository.removeMember(
      teamId: teamId,
      studentId: studentId,
      requestedBy: me.id,
    );
    await _reloadFromDb();
  }

  Future<void> leaveTeam(String teamId) async {
    final me = currentUser;
    if (me == null) throw StateError('No active student profile.');
    await _repository.leaveTeam(teamId: teamId, studentId: me.id);
    await _reloadFromDb();
  }

  List<HackathonRecommendation> recommendedHackathons({
    String? mode,
    bool excludeRegistered = false,
    DateTime? now,
  }) =>
      RecommendationService.recommendHackathons(
        currentUser,
        _hackathons,
        mode: mode,
        excludeRegistered: excludeRegistered,
        now: now,
      );

  List<TaskRecommendation> recommendedTasks({
    bool unassignedOnly = false,
    DateTime? now,
  }) =>
      RecommendationService.recommendTasks(
        currentUser,
        _tasks,
        _teams,
        _hackathons,
        unassignedOnly: unassignedOnly,
        now: now,
      );

  List<CalendarEvent> get calendarEvents => CalendarService.aggregateEvents(
        hackathons: _hackathons,
        tasks: _tasks,
      );

  List<TaskItem> get tasksDueSoon {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming = _tasks.where((task) {
      if (task.isDone || task.dueDate == null) return false;
      final parsed = DateTime.tryParse(task.dueDate!);
      if (parsed == null) return false;
      final day = DateTime(parsed.year, parsed.month, parsed.day);
      final diff = day.difference(today).inDays;
      return diff >= 0 && diff <= 14;
    }).toList();
    upcoming.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    return upcoming;
  }

  /// Derives real recent activity items strictly from persisted SQLite rows.
  List<RecentActivityItem> get recentActivity {
    final items = <RecentActivityItem>[];
    for (final result in _pastResults.take(2)) {
      items.add(
        RecentActivityItem(
          title: '${result.placement}: ${result.projectTitle}',
          subtitle: result.eventTitle,
          timestamp: result.eventDate,
          targetType: 'profile',
          targetId: result.id,
        ),
      );
    }
    final me = currentUser;
    if (me != null) {
      for (final member in _teamMembers.where(
        (m) => m.studentId == me.id && m.status == 'invited',
      )) {
        final team = teamById(member.teamId);
        if (team == null) continue;
        items.add(
          RecentActivityItem(
            title: 'Invitation from ${team.name}',
            subtitle: 'Role: ${member.role}',
            timestamp: member.updatedAt ?? member.createdAt,
            targetType: 'team',
            targetId: team.id,
          ),
        );
      }
    }
    for (final task in _tasks.where((t) => t.isDone).take(2)) {
      items.add(
        RecentActivityItem(
          title: 'Completed: ${task.title}',
          subtitle: hackathonTitle(task.hackathonId),
          timestamp: task.dueDate ?? task.createdAt,
          targetType: 'task',
          targetId: task.id,
        ),
      );
    }
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items.take(5).toList();
  }

  Future<void> initialize({void Function(String? payload)? onNotificationTap}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _loadPreferences();
      await _notificationService.initialize(onTap: onNotificationTap);
      final snapshot = await _repository.loadAll();
      _applySnapshot(snapshot);
      await _syncReminders();
    } catch (error) {
      _errorMessage = 'Failed to load local database: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_prefThemeMode);
      if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      } else if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (savedTheme == 'system') {
        _themeMode = ThemeMode.system;
      }
      _notificationSettings = NotificationSettings.fromJsonString(
        prefs.getString(_prefNotificationSettings),
      );
    } catch (_) {
      // Safe fallback in environments where SharedPreferences is unavailable.
    }
  }

  Future<void> _syncReminders() async {
    final me = currentUser;
    if (me == null) {
      _plannedReminders = const [];
      return;
    }
    _plannedReminders = await _notificationService.syncReminders(
      settings: _notificationSettings,
      currentStudentId: me.id,
      hackathons: _hackathons,
      tasks: _tasks,
      teams: _teams,
      teamMembers: _teamMembers,
    );
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _notificationService.requestPermissions();
    await _syncReminders();
    notifyListeners();
    return granted;
  }

  Future<void> updateNotificationSettings(NotificationSettings settings) async {
    _notificationSettings = settings;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefNotificationSettings,
        settings.toJsonString(),
      );
    } catch (_) {
      // Ignore preference storage errors in headless tests.
    }
    await _syncReminders();
    notifyListeners();
  }

  Future<String> exportBackupJson() => _backupService.exportToJson();

  Future<ValidatedBackup> restoreBackupJson(String rawJson) async {
    final backup = await _backupService.restoreFromJson(rawJson);
    await _reloadFromDb();
    return backup;
  }

  Future<void> _reloadFromDb() async {
    final snapshot = await _repository.loadAll();
    _applySnapshot(snapshot);
    await _syncReminders();
    notifyListeners();
  }

  Future<void> addHackathon(Hackathon hackathon) async {
    await _repository.insertHackathon(hackathon);
    await _reloadFromDb();
  }

  Future<void> updateHackathon(Hackathon hackathon) async {
    await _repository.updateHackathon(hackathon);
    await _reloadFromDb();
  }

  Future<void> toggleHackathonBookmark(String id) async {
    final current = hackathonById(id);
    if (current == null) return;
    await _repository.setHackathonBookmarked(id, !current.isBookmarked);
    await _reloadFromDb();
  }

  Future<void> updateHackathonRegistration(String id, String status) async {
    await _repository.setHackathonRegistrationStatus(id, status);
    await _reloadFromDb();
  }

  Future<void> updateHackathonNotes(String id, String notes) async {
    await _repository.updateHackathonNotes(id, notes.trim());
    await _reloadFromDb();
  }

  Future<void> deleteHackathon(String id) async {
    await _repository.deleteHackathon(id);
    await _reloadFromDb();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setString(
        _prefThemeMode,
        switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          ThemeMode.system => 'system',
        },
      ),
      onError: (_) {},
    );
  }

  TaskItem? taskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  SubmissionItem? submissionItemById(String id) {
    for (final item in _submissionItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  int get totalTaskCount => _tasks.length;
  int get completedTaskCount => _tasks.where((t) => t.isDone).length;
  int get inProgressTaskCount => _tasks.where((t) => t.isInProgress).length;
  int get pendingTaskCount => _tasks.where((t) => t.isPending).length;
  int overdueTaskCount({DateTime? now}) =>
      _tasks.where((t) => t.isOverdue(now: now)).length;
  double get overallTaskCompletion =>
      totalTaskCount == 0 ? 0 : completedTaskCount / totalTaskCount;

  List<TeamTaskProgress> get teamTaskProgressList {
    final result = <TeamTaskProgress>[];
    for (final team in _teams) {
      final teamTasks = _tasks.where((t) => t.teamId == team.id).toList();
      result.add(
        TeamTaskProgress(
          team: team,
          total: teamTasks.length,
          completed: teamTasks.where((t) => t.isDone).length,
          inProgress: teamTasks.where((t) => t.isInProgress).length,
          pending: teamTasks.where((t) => t.isPending).length,
          overdue: teamTasks.where((t) => t.isOverdue()).length,
        ),
      );
    }
    return result;
  }

  List<MemberTaskProgress> get memberTaskProgressList {
    final byStudent = <String, List<TaskItem>>{};
    for (final task in _tasks) {
      final assigneeId = task.assigneeId;
      if (assigneeId == null) continue;
      byStudent.putIfAbsent(assigneeId, () => []).add(task);
    }
    final result = <MemberTaskProgress>[];
    for (final entry in byStudent.entries) {
      final student = studentById(entry.key);
      if (student == null) continue;
      final list = entry.value;
      result.add(
        MemberTaskProgress(
          student: student,
          total: list.length,
          completed: list.where((t) => t.isDone).length,
          inProgress: list.where((t) => t.isInProgress).length,
          pending: list.where((t) => t.isPending).length,
          overdue: list.where((t) => t.isOverdue()).length,
        ),
      );
    }
    result.sort((a, b) => b.total.compareTo(a.total));
    return result;
  }

  List<Student> assignableStudentsForTeam(String? teamId) {
    if (teamId == null) return _students;
    final activeIds = {
      for (final member in membersForTeam(teamId, activeOnly: true))
        member.studentId,
    };
    return _students.where((s) => activeIds.contains(s.id)).toList();
  }

  List<TaskItem> filterTasks({
    String? teamId,
    String? assigneeId,
    String? priority,
    String? status,
    bool overdueOnly = false,
    bool sortByDueDate = true,
    DateTime? now,
  }) {
    final filtered = _tasks.where((task) {
      if (teamId != null && teamId.isNotEmpty && task.teamId != teamId) {
        return false;
      }
      if (assigneeId != null &&
          assigneeId.isNotEmpty &&
          task.assigneeId != assigneeId) {
        return false;
      }
      if (priority != null &&
          priority.isNotEmpty &&
          task.priority != priority) {
        return false;
      }
      if (status != null && status.isNotEmpty && task.status != status) {
        return false;
      }
      if (overdueOnly && !task.isOverdue(now: now)) return false;
      return true;
    }).toList();

    filtered.sort((a, b) {
      if (sortByDueDate) {
        final aDate = a.dueDate != null ? DateTime.tryParse(a.dueDate!) : null;
        final bDate = b.dueDate != null ? DateTime.tryParse(b.dueDate!) : null;
        if (aDate != null && bDate != null) {
          final cmp = aDate.compareTo(bDate);
          if (cmp != 0) return cmp;
        } else if (aDate != null) {
          return -1;
        } else if (bDate != null) {
          return 1;
        }
      }
      final prioCmp = b.priorityRank.compareTo(a.priorityRank);
      if (prioCmp != 0) return prioCmp;
      return a.title.compareTo(b.title);
    });
    return filtered;
  }

  Future<void> addTask(TaskItem task) async {
    await _repository.insertTask(task);
    await _reloadFromDb();
  }

  Future<void> updateTask(TaskItem task) async {
    await _repository.updateTask(task);
    await _reloadFromDb();
  }

  Future<void> setTaskStatus(String id, String status) async {
    await _repository.updateTaskStatus(id, status);
    await _reloadFromDb();
  }

  Future<void> toggleTaskDone(String id) async {
    final task = taskById(id);
    if (task == null) return;
    await _repository.updateTaskStatus(id, task.isDone ? 'todo' : 'done');
    await _reloadFromDb();
  }

  Future<void> deleteTask(String id) async {
    await _repository.deleteTask(id);
    await _reloadFromDb();
  }

  Future<void> addSubmissionItem(SubmissionItem item) async {
    await _repository.insertSubmissionItem(item);
    await _reloadFromDb();
  }

  Future<void> updateSubmissionItem(SubmissionItem item) async {
    await _repository.updateSubmissionItem(item);
    await _reloadFromDb();
  }

  Future<void> toggleSubmissionItem(String id) async {
    final item = submissionItemById(id);
    if (item == null) return;
    await _repository.setSubmissionItemCompleted(id, !item.isCompleted);
    await _reloadFromDb();
  }

  Future<void> deleteSubmissionItem(String id) async {
    await _repository.deleteSubmissionItem(id);
    await _reloadFromDb();
  }

  Future<void> resetDemoData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.resetDemoData();
      final snapshot = await _repository.loadAll();
      _applySnapshot(snapshot);
    } catch (error) {
      _errorMessage = 'Failed to reset database: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applySnapshot(HackMatchSnapshot snapshot) {
    _students = snapshot.students;
    _hackathons = snapshot.hackathons;
    _teams = snapshot.teams;
    _teamMembers = snapshot.teamMembers;
    _tasks = snapshot.tasks;
    _submissionItems = snapshot.submissionItems;
    _pastResults = snapshot.pastResults;
  }
}

class HackMatchScope extends InheritedNotifier<HackMatchStore> {
  const HackMatchScope({
    super.key,
    required HackMatchStore store,
    required super.child,
  }) : super(notifier: store);

  static HackMatchStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HackMatchScope>();
    assert(scope != null, 'HackMatchScope not found in widget tree.');
    return scope!.notifier!;
  }
}
