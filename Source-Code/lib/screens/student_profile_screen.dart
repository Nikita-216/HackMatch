import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/student.dart';
import '../providers/hackmatch_store.dart';
import '../services/matching_service.dart';
import '../utils/formatters.dart';
import '../widgets/skill_chip.dart';
import '../widgets/status_badge.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({
    super.key,
    required this.studentId,
    this.inviteTeamId,
  });

  final String studentId;
  final String? inviteTeamId;

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final student = store.studentById(studentId);

    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Student Profile')),
        body: const Center(child: Text('Student profile not found.')),
      );
    }

    final match = student.isCurrentUser ? null : store.matchForStudent(student.id);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final complementaryNames = {
      if (match != null)
        for (final skill in match.complementarySkills) skill.name.toLowerCase(),
    };
    final inviteTeam =
        inviteTeamId != null ? store.teamById(inviteTeamId!) : null;
    final canInviteToTeam = inviteTeam != null &&
        !student.isCurrentUser &&
        store.isCurrentUserLeaderOf(inviteTeam.id);
    final inviteRecord =
        canInviteToTeam ? store.membershipFor(inviteTeam.id, student.id) : null;
    final inviteTeamFull = canInviteToTeam &&
        store.memberCountForTeam(inviteTeam.id) >= inviteTeam.maxMembers;

    return Scaffold(
      appBar: AppBar(title: const Text('Student Profile')),
      bottomNavigationBar: canInviteToTeam && (inviteRecord == null || !inviteRecord.isActiveMember)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: (inviteRecord != null && inviteRecord.isPending) || inviteTeamFull
                      ? null
                      : () async {
                          try {
                            await store.inviteStudentToTeam(
                              teamId: inviteTeam.id,
                              studentId: student.id,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Invited ${student.name} to ${inviteTeam.name}.',
                                  ),
                                ),
                              );
                            }
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '$error'.replaceFirst('Bad state: ', ''),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  icon: Icon(
                    inviteRecord != null && inviteRecord.isPending
                        ? Icons.schedule
                        : Icons.person_add_alt_1,
                  ),
                  label: Text(
                    inviteRecord != null && inviteRecord.isPending
                        ? 'Invitation Pending'
                        : inviteTeamFull
                            ? '${inviteTeam.name} is Full'
                            : 'Invite to ${inviteTeam.name}',
                  ),
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.primary, colors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      child: Text(
                        student.name.isNotEmpty ? student.name[0] : '?',
                        style: textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student.name,
                            style: textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${student.primaryRole} • Year ${student.yearOfStudy}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                          Text(
                            student.college,
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeroTag(label: Formatters.availabilityLabel(student.availability)),
                    if (match != null)
                      _HeroTag(label: '${match.score}% • ${match.fitLabel}'),
                  ],
                ),
              ],
            ),
          ),
          if (match != null) ...[
            const SizedBox(height: 14),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, color: colors.primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Why Recommended',
                          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        StatusBadge(
                          label: '${match.score}/100',
                          color: colors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final reason in match.reasons)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.check_circle, size: 16, color: colors.secondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(reason, style: textTheme.bodyMedium),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 22),
                    _ScoreBar(
                      label: 'Complementary skills',
                      value: match.complementaryScore,
                      max: MatchingService.maxComplementaryPoints,
                      color: colors.secondary,
                    ),
                    const SizedBox(height: 8),
                    _ScoreBar(
                      label: 'Role diversity',
                      value: match.roleScore,
                      max: MatchingService.maxRolePoints,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 8),
                    _ScoreBar(
                      label: 'Shared overlap & interests',
                      value: match.overlapScore,
                      max: MatchingService.maxOverlapPoints,
                      color: Colors.indigo.shade400,
                    ),
                    const SizedBox(height: 8),
                    _ScoreBar(
                      label: 'Availability',
                      value: match.availabilityScore,
                      max: MatchingService.maxAvailabilityPoints,
                      color: Colors.green.shade700,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (student.bio.isNotEmpty || student.githubUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (student.bio.isNotEmpty) ...[
                      Text(
                        'About',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(student.bio, style: textTheme.bodyMedium),
                    ],
                    if (student.bio.isNotEmpty && student.githubUrl.isNotEmpty)
                      const Divider(height: 22),
                    if (student.githubUrl.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.code, color: colors.primary, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              student.githubUrl,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy GitHub URL',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: student.githubUrl));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('GitHub URL copied.')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 18),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (student.interests.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Interests',
                      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final interest in student.interests)
                          Chip(
                            label: Text(interest),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Technical Skills (${student.skills.length})',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  if (student.skills.isEmpty)
                    Text(
                      'No technical skills listed yet.',
                      style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    )
                  else ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final skill in student.skills)
                          SkillChip(
                            skill: skill,
                            highlighted: complementaryNames
                                .contains(skill.name.toLowerCase()),
                          ),
                      ],
                    ),
                    const Divider(height: 22),
                    for (final skill in student.skills)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${skill.name} (${skill.category})',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${skill.proficiency}/5 • ${StudentSkill.proficiencyLabel(skill.proficiency)}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: skill.proficiency / 5.0,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(999),
                              color: complementaryNames.contains(skill.name.toLowerCase())
                                  ? colors.secondary
                                  : colors.primary,
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
  });

  final String label;
  final int value;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = max == 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Text(
              '$value / $max',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: ratio,
          minHeight: 6,
          borderRadius: BorderRadius.circular(999),
          color: color,
        ),
      ],
    );
  }
}
