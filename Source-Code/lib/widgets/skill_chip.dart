import 'package:material_ui/material_ui.dart';

import '../models/student.dart';

class SkillChip extends StatelessWidget {
  const SkillChip({
    super.key,
    required this.skill,
    this.highlighted = false,
    this.onTap,
    this.onDeleted,
  });

  final StudentSkill skill;
  final bool highlighted;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = highlighted
        ? colors.secondaryContainer
        : colors.surfaceContainerHighest.withValues(alpha: 0.65);
    final foreground =
        highlighted ? colors.onSecondaryContainer : colors.onSurface;

    return InputChip(
      label: Text(
        '${skill.name} • ${skill.proficiency}/5',
        style: TextStyle(
          color: foreground,
          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      backgroundColor: background,
      side: highlighted
          ? BorderSide(color: colors.secondary.withValues(alpha: 0.5))
          : BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
      onDeleted: onDeleted,
      deleteButtonTooltipMessage: 'Remove ${skill.name}',
    );
  }
}
