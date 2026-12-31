import 'dart:math' as math;

import '../models/match_result.dart';
import '../models/student.dart';

abstract final class MatchingService {
  static const int maxComplementaryPoints = 45;
  static const int maxRolePoints = 20;
  static const int maxOverlapPoints = 20;
  static const int maxAvailabilityPoints = 15;

  /// Ranks peer students against [current] using complementary skills (45%),
  /// role diversity (20%), shared skills/interests overlap (20%), and
  /// availability (15%).
  static List<MatchResult> rankMatches(
    Student? current,
    List<Student> peers,
  ) {
    if (current == null) return const [];
    final results = <MatchResult>[];
    for (final peer in peers) {
      if (peer.id == current.id || peer.isCurrentUser) continue;
      results.add(evaluate(current, peer));
    }
    results.sort((a, b) {
      final scoreDiff = b.score.compareTo(a.score);
      if (scoreDiff != 0) return scoreDiff;
      final availDiff =
          _availabilityRank(b.student.availability).compareTo(
        _availabilityRank(a.student.availability),
      );
      if (availDiff != 0) return availDiff;
      return a.student.name.compareTo(b.student.name);
    });
    return results;
  }

  static MatchResult evaluate(Student current, Student peer) {
    final currentSkillsByName = {
      for (final skill in current.skills)
        skill.name.trim().toLowerCase(): skill,
    };
    final currentInterestsLower = {
      for (final interest in current.interests)
        interest.trim().toLowerCase(),
    };

    final complementarySkills = <StudentSkill>[];
    final sharedSkills = <StudentSkill>[];

    for (final peerSkill in peer.skills) {
      final key = peerSkill.name.trim().toLowerCase();
      final mine = currentSkillsByName[key];
      if (mine == null) {
        complementarySkills.add(peerSkill);
      } else {
        sharedSkills.add(peerSkill);
        if (peerSkill.proficiency - mine.proficiency >= 2) {
          complementarySkills.add(peerSkill);
        }
      }
    }

    // Sort strongest complementary skills first for clearer explanations.
    complementarySkills.sort((a, b) {
      final profDiff = b.proficiency.compareTo(a.proficiency);
      if (profDiff != 0) return profDiff;
      return a.name.compareTo(b.name);
    });

    final sharedInterests = peer.interests
        .where((i) => currentInterestsLower.contains(i.trim().toLowerCase()))
        .toList();

    // 1. Complementary skill coverage (0..45)
    final double complementaryStrength = complementarySkills.fold<double>(
      0,
      (sum, skill) => sum + (skill.proficiency / 5.0),
    );
    final int complementaryScore = peer.skills.isEmpty
        ? 0
        : (math.min(complementaryStrength / 2.6, 1.0) * maxComplementaryPoints)
            .round();

    // 2. Role diversity / fit (0..20)
    final roleGapFilled = peer.primaryRole.trim().toLowerCase() !=
        current.primaryRole.trim().toLowerCase();
    final int roleScore = roleGapFilled ? maxRolePoints : 6;

    // 3. Shared skill & interest collaboration overlap (0..20)
    final int skillOverlapScore;
    if (sharedSkills.isEmpty) {
      skillOverlapScore = peer.skills.isEmpty ? 0 : 4;
    } else if (sharedSkills.length == 1) {
      skillOverlapScore = 12;
    } else if (sharedSkills.length == 2) {
      skillOverlapScore = 10;
    } else {
      skillOverlapScore = 7;
    }
    final int interestOverlapScore = math.min(sharedInterests.length * 4, 8);
    final int overlapScore =
        math.min(skillOverlapScore + interestOverlapScore, maxOverlapPoints);

    // 4. Availability (0..15)
    final int availabilityScore = switch (peer.availability) {
      'available' => maxAvailabilityPoints,
      'open_to_invites' => 9,
      _ => 3,
    };

    final totalScore =
        (complementaryScore + roleScore + overlapScore + availabilityScore)
            .clamp(0, 100);

    final reasons = <String>[];
    if (complementarySkills.isNotEmpty) {
      final top = complementarySkills
          .take(3)
          .map((s) => '${s.name} (${s.proficiency}/5)')
          .join(', ');
      reasons.add('Brings $top');
    } else if (peer.skills.isEmpty) {
      reasons.add('No technical skills added yet');
    } else {
      reasons.add('Shares a similar technical skill set');
    }

    if (roleGapFilled) {
      reasons.add('Covers ${peer.primaryRole} role');
    } else {
      reasons.add('Pairs with your ${peer.primaryRole} focus');
    }

    if (sharedInterests.isNotEmpty) {
      reasons.add(
        'Shared interests: ${sharedInterests.take(2).join(', ')}',
      );
    } else if (sharedSkills.isNotEmpty) {
      reasons.add(
        'Shared foundation in ${sharedSkills.take(2).map((s) => s.name).join(', ')}',
      );
    }

    if (peer.availability == 'available') {
      reasons.add('Available now for a team');
    } else if (peer.availability == 'open_to_invites') {
      reasons.add('Open to team invites');
    }

    return MatchResult(
      student: peer,
      score: totalScore,
      complementaryScore: complementaryScore,
      roleScore: roleScore,
      overlapScore: overlapScore,
      availabilityScore: availabilityScore,
      complementarySkills: complementarySkills,
      sharedSkills: sharedSkills,
      sharedInterests: sharedInterests,
      roleGapFilled: roleGapFilled,
      reasons: reasons,
    );
  }

  static int _availabilityRank(String availability) {
    switch (availability) {
      case 'available':
        return 3;
      case 'open_to_invites':
        return 2;
      default:
        return 1;
    }
  }
}
