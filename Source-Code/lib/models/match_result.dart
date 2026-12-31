import 'student.dart';

class MatchResult {
  const MatchResult({
    required this.student,
    required this.score,
    required this.complementaryScore,
    required this.roleScore,
    required this.overlapScore,
    required this.availabilityScore,
    required this.complementarySkills,
    required this.sharedSkills,
    required this.sharedInterests,
    required this.roleGapFilled,
    required this.reasons,
  });

  final Student student;
  final int score;
  final int complementaryScore;
  final int roleScore;
  final int overlapScore;
  final int availabilityScore;
  final List<StudentSkill> complementarySkills;
  final List<StudentSkill> sharedSkills;
  final List<String> sharedInterests;
  final bool roleGapFilled;
  final List<String> reasons;

  String get fitLabel {
    if (score >= 80) return 'Strong Match';
    if (score >= 60) return 'Good Match';
    if (score >= 40) return 'Decent Match';
    return 'Explore';
  }
}
