import 'package:material_ui/material_ui.dart';

import '../models/match_result.dart';
import '../utils/formatters.dart';
import 'skill_chip.dart';
import 'status_badge.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    required this.onTap,
    this.actionLabel,
    this.onAction,
    this.actionEnabled = true,
  });

  final MatchResult match;
  final VoidCallback onTap;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool actionEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final student = match.student;
    final scoreColor = match.score >= 75
        ? Colors.green.shade700
        : match.score >= 55
            ? colors.primary
            : Colors.orange.shade800;
    final availabilityColor = switch (student.availability) {
      'available' => colors.secondary,
      'open_to_invites' => colors.primary,
      _ => colors.outline,
    };

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: colors.primaryContainer,
                    child: Text(
                      student.name.isNotEmpty ? student.name[0] : '?',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${student.primaryRole} • Year ${student.yearOfStudy}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          student.college,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${match.score}%',
                          style: textTheme.titleMedium?.copyWith(
                            color: scoreColor,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'match',
                          style: textTheme.labelSmall?.copyWith(
                            color: scoreColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: match.fitLabel,
                    color: scoreColor,
                    icon: Icons.auto_awesome,
                  ),
                  StatusBadge(
                    label: Formatters.availabilityLabel(student.availability),
                    color: availabilityColor,
                  ),
                ],
              ),
              if (match.complementarySkills.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Complementary skills',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final skill in match.complementarySkills.take(3))
                      SkillChip(skill: skill, highlighted: true),
                  ],
                ),
              ],
              if (match.reasons.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final reason in match.reasons.take(2))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 14,
                          color: colors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            reason,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    onPressed: actionEnabled ? onAction : null,
                    icon: Icon(
                      actionEnabled ? Icons.person_add_alt_1 : Icons.schedule,
                      size: 16,
                    ),
                    label: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
