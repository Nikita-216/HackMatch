import 'hackathon.dart';
import 'task_item.dart';

class HackathonRecommendation {
  const HackathonRecommendation({
    required this.hackathon,
    required this.score,
    required this.matchedTracks,
    required this.matchedSkills,
    required this.reasons,
  });

  final Hackathon hackathon;
  final int score;
  final List<String> matchedTracks;
  final List<String> matchedSkills;
  final List<String> reasons;

  String get fitLabel {
    if (score >= 75) return 'Top Pick';
    if (score >= 55) return 'Good Fit';
    return 'Worth Exploring';
  }
}

class TaskRecommendation {
  const TaskRecommendation({
    required this.task,
    required this.hackathonTitle,
    this.teamName,
    required this.score,
    required this.reasons,
  });

  final TaskItem task;
  final String hackathonTitle;
  final String? teamName;
  final int score;
  final List<String> reasons;

  String get fitLabel {
    if (score >= 75) return 'Best Next';
    if (score >= 55) return 'Good Fit';
    return 'Suggested';
  }
}
