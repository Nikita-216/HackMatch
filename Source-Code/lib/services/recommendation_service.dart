import 'dart:math' as math;

import '../models/hackathon.dart';
import '../models/recommendation.dart';
import '../models/student.dart';
import '../models/task_item.dart';
import '../models/team.dart';

/// Deterministic, explainable, offline recommendation engine.
/// Uses keyword/category overlap, role alignment, deadlines, and priority
/// rules — no external APIs or machine-learning claims.
abstract final class RecommendationService {
  static List<HackathonRecommendation> recommendHackathons(
    Student? student,
    List<Hackathon> hackathons, {
    String? mode,
    bool excludeRegistered = false,
    DateTime? now,
  }) {
    if (student == null || hackathons.isEmpty) return const [];
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);

    final interestsLower = student.interests
        .map((i) => i.trim().toLowerCase())
        .where((i) => i.isNotEmpty)
        .toList();
    final skills = student.skills;

    final results = <HackathonRecommendation>[];
    for (final hack in hackathons) {
      if (mode != null && mode.isNotEmpty && hack.mode != mode) continue;
      if (hack.registrationStatus == 'submitted') continue;
      if (excludeRegistered && hack.registrationStatus == 'registered') {
        continue;
      }

      final deadline = DateTime.tryParse(hack.registrationDeadline);
      final daysUntil = deadline != null
          ? DateTime(deadline.year, deadline.month, deadline.day)
              .difference(today)
              .inDays
          : null;
      if (daysUntil != null && daysUntil < 0) continue;

      final tracksText = hack.tracks.map((t) => t.toLowerCase()).toList();
      final bodyText =
          '${hack.title} ${hack.description} ${hack.tracks.join(' ')}'
              .toLowerCase();

      // 1. Track & interest alignment (0..35)
      final matchedTracks = <String>[];
      for (final track in hack.tracks) {
        final tLower = track.toLowerCase();
        final matchesInterest = interestsLower.any(
          (interest) => tLower.contains(interest) || interest.contains(tLower),
        );
        if (matchesInterest && !matchedTracks.contains(track)) {
          matchedTracks.add(track);
        }
      }
      final interestScore = math.min(matchedTracks.length * 16 + 3, 35);

      // 2. Skill & category alignment (0..30)
      final matchedSkills = <String>[];
      for (final skill in skills) {
        final sName = skill.name.toLowerCase();
        final sCat = skill.category.toLowerCase();
        if (bodyText.contains(sName) ||
            tracksText.any((t) => t.contains(sCat) || t.contains(sName)) ||
            (sCat == 'mobile' && bodyText.contains('android')) ||
            (sCat == 'mobile' && bodyText.contains('flutter')) ||
            (sCat == 'ai/ml' && bodyText.contains('ai')) ||
            (sCat == 'design' && bodyText.contains('accessibility')) ||
            (sCat == 'hardware' && bodyText.contains('iot'))) {
          matchedSkills.add(skill.name);
        }
      }
      final skillScore = math.min(matchedSkills.length * 12, 30);

      // 3. Deadline readiness / urgency (0..20)
      final int deadlineScore;
      if (daysUntil == null) {
        deadlineScore = 8;
      } else if (daysUntil <= 10) {
        deadlineScore = 20;
      } else if (daysUntil <= 28) {
        deadlineScore = 16;
      } else if (daysUntil <= 50) {
        deadlineScore = 12;
      } else {
        deadlineScore = 8;
      }

      // 4. Engagement signal (0..15)
      int signalScore = 4;
      if (hack.isBookmarked) signalScore += 6;
      if (hack.registrationStatus == 'interested') signalScore += 5;
      if (hack.registrationStatus == 'registered') signalScore += 3;
      if (hack.prizePool.trim().isNotEmpty) signalScore += 2;
      signalScore = math.min(signalScore, 15);

      final total = (interestScore + skillScore + deadlineScore + signalScore)
          .clamp(0, 100);

      final reasons = <String>[];
      if (matchedTracks.isNotEmpty) {
        reasons.add('Matches interests: ${matchedTracks.take(2).join(', ')}');
      }
      if (matchedSkills.isNotEmpty) {
        reasons.add('Fits your skills: ${matchedSkills.take(3).join(', ')}');
      }
      if (daysUntil != null) {
        if (daysUntil == 0) {
          reasons.add('Registration closes today');
        } else if (daysUntil <= 10) {
          reasons.add('Closing soon ($daysUntil days left)');
        } else {
          reasons.add('Open registration ($daysUntil days left)');
        }
      }
      if (hack.isBookmarked) {
        reasons.add('Saved in your bookmarks');
      }
      if (reasons.isEmpty) {
        reasons.add('Upcoming student hackathon matching your timeline');
      }

      results.add(
        HackathonRecommendation(
          hackathon: hack,
          score: total,
          matchedTracks: matchedTracks,
          matchedSkills: matchedSkills,
          reasons: reasons,
        ),
      );
    }

    results.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return a.hackathon.registrationDeadline
          .compareTo(b.hackathon.registrationDeadline);
    });
    return results;
  }

  static List<TaskRecommendation> recommendTasks(
    Student? student,
    List<TaskItem> tasks,
    List<Team> teams,
    List<Hackathon> hackathons, {
    bool unassignedOnly = false,
    DateTime? now,
  }) {
    if (student == null || tasks.isEmpty) return const [];
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final roleLower = student.primaryRole.toLowerCase();
    final hackMap = {for (final h in hackathons) h.id: h.title};
    final teamMap = {for (final t in teams) t.id: t.name};
    final skillCategories = {
      for (final s in student.skills) s.category.toLowerCase(),
    };
    final skillNames = {
      for (final s in student.skills) s.name.toLowerCase(),
    };

    final results = <TaskRecommendation>[];
    for (final task in tasks) {
      if (task.isDone) continue;
      if (unassignedOnly && task.assigneeId != null) continue;

      final text = '${task.title} ${task.description}'.toLowerCase();

      // 1. Role & skill match (0..35)
      int roleSkillScore = 6;
      final reasons = <String>[];
      final cat = task.category.toLowerCase();

      final roleMatchesCategory =
          (cat == 'design' && roleLower.contains('design')) ||
          (cat == 'pitch' && roleLower.contains('pitch')) ||
          (cat == 'build' &&
              (roleLower.contains('developer') ||
                  roleLower.contains('engineer')));
      if (roleMatchesCategory) {
        roleSkillScore += 14;
        reasons.add('Matches your ${student.primaryRole} role');
      }

      String? matchedKeyword;
      for (final sName in skillNames) {
        if (text.contains(sName)) {
          matchedKeyword = sName;
          break;
        }
      }
      if (matchedKeyword != null) {
        roleSkillScore += 15;
        reasons.add('Relevant to your $matchedKeyword skill');
      } else if (cat == 'build' && skillCategories.contains('mobile')) {
        roleSkillScore += 8;
        reasons.add('Fits your Mobile build skills');
      } else if (cat == 'design' && skillCategories.contains('design')) {
        roleSkillScore += 8;
        reasons.add('Fits your Design skills');
      }
      roleSkillScore = math.min(roleSkillScore, 35);

      // 2. Priority (0..25)
      final priorityScore = switch (task.priority) {
        'high' => 25,
        'medium' => 15,
        _ => 7,
      };
      if (task.priority == 'high') {
        reasons.add('High priority item');
      }

      // 3. Deadline urgency (0..25)
      int dueScore = 5;
      if (task.dueDate != null) {
        final parsed = DateTime.tryParse(task.dueDate!);
        if (parsed != null) {
          final days = DateTime(parsed.year, parsed.month, parsed.day)
              .difference(today)
              .inDays;
          if (days < 0) {
            dueScore = 25;
            reasons.add('Overdue by ${-days} day${-days == 1 ? '' : 's'}');
          } else if (days <= 3) {
            dueScore = 22;
            reasons.add(days == 0 ? 'Due today' : 'Due in $days days');
          } else if (days <= 7) {
            dueScore = 16;
            reasons.add('Due this week');
          } else {
            dueScore = 10;
          }
        }
      }

      // 4. Ownership signal (0..15)
      int ownerScore = 5;
      if (task.assigneeId == student.id) {
        ownerScore = 15;
        reasons.add('Assigned to you');
      } else if (task.assigneeId == null) {
        ownerScore = 12;
        reasons.add('Unassigned and ready to pick up');
      }

      final total = (roleSkillScore + priorityScore + dueScore + ownerScore)
          .clamp(0, 100);
      if (reasons.isEmpty) {
        reasons.add('Active task in ${hackMap[task.hackathonId] ?? 'your events'}');
      }

      results.add(
        TaskRecommendation(
          task: task,
          hackathonTitle: hackMap[task.hackathonId] ?? 'Hackathon',
          teamName: task.teamId != null ? teamMap[task.teamId!] : null,
          score: total,
          reasons: reasons,
        ),
      );
    }

    results.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return b.task.priorityRank.compareTo(a.task.priorityRank);
    });
    return results;
  }
}
