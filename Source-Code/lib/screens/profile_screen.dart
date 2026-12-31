import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/student.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/match_card.dart';
import '../widgets/status_badge.dart';
import 'edit_profile_sheet.dart';
import 'skill_form_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmDeleteSkill(
    BuildContext context,
    HackMatchStore store,
    StudentSkill skill,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove skill?'),
        content: Text('Delete "${skill.name}" from your profile?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.deleteCurrentUserSkill(skill.name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Removed ${skill.name}.')),
        );
      }
    }
  }

  Future<void> _confirmReset(BuildContext context, HackMatchStore store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
          'This restores the default seeded students, hackathons, teams, tasks, submission items, and past results.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.resetDemoData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final user = store.currentUser;
    final topMatches = store.matchedStudents.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Edit profile',
              onPressed: () => EditProfileSheet.show(context, student: user),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          if (user != null) ...[
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: colors.primaryContainer,
                          child: Text(
                            user.name.isNotEmpty ? user.name[0] : '?',
                            style: textTheme.titleLarge?.copyWith(
                              color: colors.onPrimaryContainer,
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
                                user.name,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${user.primaryRole} • Year ${user.yearOfStudy}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                user.college,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          label: Formatters.availabilityLabel(user.availability),
                          color: user.availability == 'available'
                              ? colors.secondary
                              : user.availability == 'open_to_invites'
                                  ? colors.primary
                                  : colors.outline,
                          icon: Icons.circle,
                        ),
                        Text(
                          user.email,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (user.bio.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(user.bio, style: textTheme.bodyMedium),
                    ],
                    if (user.githubUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.code, size: 18, color: colors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                user.githubUrl,
                                style: textTheme.bodySmall?.copyWith(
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
                                Clipboard.setData(
                                  ClipboardData(text: user.githubUrl),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('GitHub URL copied.'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy, size: 16),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (user.interests.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Interests',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final interest in user.interests)
                            Chip(
                              label: Text(interest),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            EditProfileSheet.show(context, student: user),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit Profile'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                        Text(
                          'Structured Skills (${user.skills.length})',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        FilledButton.tonalIcon(
                          onPressed: () => SkillFormSheet.show(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Skill'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (user.skills.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Add technical skills (1–5 proficiency) to improve teammate recommendations.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final skill in user.skills)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${skill.name} • ${skill.proficiency}/5',
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    skill.category,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit ${skill.name}',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => SkillFormSheet.show(
                                      context,
                                      existing: skill,
                                    ),
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete ${skill.name}',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _confirmDeleteSkill(
                                      context,
                                      store,
                                      skill,
                                    ),
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                  ),
                                ],
                              ),
                              LinearProgressIndicator(
                                value: skill.proficiency / 5.0,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Recommended Teammates',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => AppRoutes.openSkillMatching(context),
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final match in topMatches)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MatchCard(
                  match: match,
                  onTap: () =>
                      AppRoutes.openStudentProfile(context, match.student.id),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () => AppRoutes.openSkillMatching(context),
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  'Explore All ${store.peerStudents.length} Teammate Matches',
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.auto_awesome, color: colors.primary),
                  title: const Text('Smart Recommendations'),
                  subtitle: const Text('Teammates, hackathons & tasks'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => AppRoutes.openRecommendations(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.calendar_month_outlined, color: colors.secondary),
                  title: const Text('Calendar & Schedule'),
                  subtitle: const Text('Deadlines & event timeline'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => AppRoutes.openCalendar(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.notifications_outlined, color: colors.primary),
                  title: const Text('Notifications & Reminders'),
                  subtitle: const Text('Offline local reminder settings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => AppRoutes.openNotifications(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.backup_outlined, color: colors.secondary),
                  title: const Text('Backup & Restore'),
                  subtitle: const Text('Export or restore JSON snapshot'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => AppRoutes.openBackupRestore(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System')),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ],
                      selected: {store.themeMode},
                      onSelectionChanged: (selection) =>
                          store.setThemeMode(selection.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Past Results (${store.pastResults.length})',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final result in store.pastResults)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(
                    Icons.emoji_events_outlined,
                    color: Colors.amber.shade800,
                  ),
                  title: Text(
                    result.projectTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${result.eventTitle} • ${result.placement}'),
                  trailing: result.prizeWon.isNotEmpty
                      ? Text(
                          result.prizeWon,
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmReset(context, store),
              icon: const Icon(Icons.restore, size: 18),
              label: const Text('Reset Demo Data'),
            ),
          ),
        ],
      ),
    );
  }
}
