import 'package:material_ui/material_ui.dart';

import '../screens/backup_restore_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/hackathon_detail_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/recommendations_screen.dart';
import '../screens/skill_matching_screen.dart';
import '../screens/student_profile_screen.dart';
import '../screens/task_detail_screen.dart';
import '../screens/team_detail_screen.dart';

abstract final class AppRoutes {
  static Future<void> openHackathonDetail(
    BuildContext context,
    String hackathonId,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HackathonDetailScreen(hackathonId: hackathonId),
      ),
    );
  }

  static Future<void> openStudentProfile(
    BuildContext context,
    String studentId, {
    String? inviteTeamId,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentProfileScreen(
          studentId: studentId,
          inviteTeamId: inviteTeamId,
        ),
      ),
    );
  }

  static Future<void> openSkillMatching(
    BuildContext context, {
    String? teamId,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SkillMatchingScreen(teamId: teamId),
      ),
    );
  }

  static Future<void> openTeamDetail(
    BuildContext context,
    String teamId,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeamDetailScreen(teamId: teamId),
      ),
    );
  }

  static Future<void> openTaskDetail(
    BuildContext context,
    String taskId,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailScreen(taskId: taskId),
      ),
    );
  }

  static Future<void> openRecommendations(
    BuildContext context, {
    int initialTab = 0,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecommendationsScreen(initialTab: initialTab),
      ),
    );
  }

  static Future<void> openCalendar(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CalendarScreen(),
      ),
    );
  }

  static Future<void> openNotifications(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const NotificationsScreen(),
      ),
    );
  }

  static Future<void> openBackupRestore(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const BackupRestoreScreen(),
      ),
    );
  }
}
