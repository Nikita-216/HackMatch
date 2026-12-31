import 'package:material_ui/material_ui.dart';

import '../screens/hackathon_detail_screen.dart';
import '../screens/skill_matching_screen.dart';
import '../screens/student_profile_screen.dart';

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
    String studentId,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentProfileScreen(studentId: studentId),
      ),
    );
  }

  static Future<void> openSkillMatching(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SkillMatchingScreen(),
      ),
    );
  }
}
