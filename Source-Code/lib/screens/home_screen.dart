import 'package:material_ui/material_ui.dart';

import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/match_card.dart';
import '../widgets/stat_tile.dart';
import '../widgets/status_badge.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final user = store.currentUser;
    final nextHack = store.nextDeadlineHackathon;
    final firstName = (user?.name ?? 'Student').split(' ').first;
    final completionPercent = (store.overallTaskCompletion * 100).round();
    final overdueCount = store.overdueTaskCount();
    final dueSoonTasks = store.tasksDueSoon.take(3).toList();
    final activeTeams = store.myTeams.take(2).toList();
    final recTeammates = store.matchedStudents.take(2).toList();
    final recHackathons = store.recommendedHackathons().take(2).toList();
    final activity = store.recentActivity;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $firstName',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.primaryRole ?? 'HackMatch student hub',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => AppRoutes.openCalendar(context),
                tooltip: 'Calendar',
                icon: const Icon(Icons.calendar_month_outlined),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                onPressed: () => AppRoutes.openNotifications(context),
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_outlined),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (nextHack != null)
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
                      const Text(
                        'NEXT DEADLINE',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          Formatters.countdownLabel(nextHack.registrationDeadline),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    nextHack.title,
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${Formatters.modeLabel(nextHack.mode)} • Due ${Formatters.fullDate(nextHack.registrationDeadline)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () =>
                            AppRoutes.openHackathonDetail(context, nextHack.id),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: colors.primary,
                        ),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('View event'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => AppRoutes.openRecommendations(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('For You'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome, size: 16),
                  label: const Text('Recommendations'),
                  onPressed: () => AppRoutes.openRecommendations(context),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('Calendar'),
                  onPressed: () => AppRoutes.openCalendar(context),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.notifications_outlined, size: 16),
                  label: const Text('Reminders'),
                  onPressed: () => AppRoutes.openNotifications(context),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.backup_outlined, size: 16),
                  label: const Text('Backup'),
                  onPressed: () => AppRoutes.openBackupRestore(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.4,
            children: [
              StatTile(
                icon: Icons.event_available_outlined,
                label: 'Registered',
                value: '${store.registeredHackathons.length}',
                accentColor: colors.primary,
                onTap: () => onNavigateTab(1),
              ),
              StatTile(
                icon: Icons.groups_outlined,
                label: 'Active Teams',
                value: '${store.myTeams.length}',
                accentColor: colors.secondary,
                onTap: () => onNavigateTab(2),
              ),
              StatTile(
                icon: Icons.warning_amber_rounded,
                label: 'Overdue Tasks',
                value: '$overdueCount',
                accentColor: overdueCount > 0 ? colors.error : Colors.green.shade700,
                onTap: () => onNavigateTab(3),
              ),
              StatTile(
                icon: Icons.task_alt_outlined,
                label: 'Task Completion',
                value: '$completionPercent%',
                accentColor: Colors.green.shade700,
                onTap: () => onNavigateTab(3),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Overall Progress',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(
                        '${store.completedTaskCount}/${store.totalTaskCount} tasks',
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: store.overallTaskCompletion,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _SectionHeader(
            title: 'Upcoming Hackathons',
            actionLabel: 'See all',
            onAction: () => onNavigateTab(1),
          ),
          const SizedBox(height: 6),
          if (store.hackathons.isEmpty)
            _EmptyNote(text: 'No hackathons added yet. Tap Explore to add one.')
          else
            for (final hack in store.hackathons.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => AppRoutes.openHackathonDetail(context, hack.id),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  hack.title,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              StatusBadge(
                                label: Formatters.registrationLabel(
                                  hack.registrationStatus,
                                ),
                                color: hack.registrationStatus == 'registered'
                                    ? colors.secondary
                                    : colors.primary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${hack.organizer} • ${Formatters.modeLabel(hack.mode)} • Due ${Formatters.shortDate(hack.registrationDeadline)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 14),
          _SectionHeader(
            title: 'Active Teams',
            actionLabel: 'Manage',
            onAction: () => onNavigateTab(2),
          ),
          const SizedBox(height: 6),
          if (activeTeams.isEmpty)
            _EmptyNote(text: 'Join or create a team from the Teams tab.')
          else
            for (final team in activeTeams)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => AppRoutes.openTeamDetail(context, team.id),
                    leading: CircleAvatar(
                      backgroundColor: colors.secondaryContainer,
                      child: Icon(Icons.groups_outlined, color: colors.secondary),
                    ),
                    title: Text(
                      team.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(store.hackathonTitle(team.hackathonId)),
                    trailing: StatusBadge(
                      label:
                          '${store.memberCountForTeam(team.id)}/${team.maxMembers}',
                      color: colors.secondary,
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 14),
          _SectionHeader(
            title: 'Tasks Due Soon',
            actionLabel: 'Tasks',
            onAction: () => onNavigateTab(3),
          ),
          const SizedBox(height: 6),
          if (dueSoonTasks.isEmpty)
            _EmptyNote(text: 'No tasks due in the next 14 days.')
          else
            for (final task in dueSoonTasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => AppRoutes.openTaskDetail(context, task.id),
                    leading: Icon(
                      Icons.schedule,
                      color: task.priority == 'high'
                          ? Colors.red.shade600
                          : colors.primary,
                    ),
                    title: Text(
                      task.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(store.hackathonTitle(task.hackathonId)),
                    trailing: StatusBadge(
                      label: Formatters.shortDate(task.dueDate!),
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
          if (recHackathons.isNotEmpty) ...[
            const SizedBox(height: 14),
            _SectionHeader(
              title: 'Recommended Hackathons',
              actionLabel: 'More',
              onAction: () =>
                  AppRoutes.openRecommendations(context, initialTab: 1),
            ),
            const SizedBox(height: 6),
            for (final rec in recHackathons)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => AppRoutes.openHackathonDetail(
                      context,
                      rec.hackathon.id,
                    ),
                    leading: Icon(Icons.auto_awesome, color: colors.primary),
                    title: Text(
                      rec.hackathon.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(rec.reasons.first),
                    trailing: StatusBadge(
                      label: '${rec.score}%',
                      color: colors.secondary,
                    ),
                  ),
                ),
              ),
          ],
          if (recTeammates.isNotEmpty) ...[
            const SizedBox(height: 14),
            _SectionHeader(
              title: 'Recommended Teammates',
              actionLabel: 'More',
              onAction: () =>
                  AppRoutes.openRecommendations(context, initialTab: 0),
            ),
            const SizedBox(height: 6),
            for (final match in recTeammates)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MatchCard(
                  match: match,
                  onTap: () =>
                      AppRoutes.openStudentProfile(context, match.student.id),
                ),
              ),
          ],
          if (activity.isNotEmpty) ...[
            const SizedBox(height: 14),
            _SectionHeader(
              title: 'Recent Activity',
              actionLabel: 'Profile',
              onAction: () => onNavigateTab(4),
            ),
            const SizedBox(height: 6),
            for (final item in activity)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () {
                      switch (item.targetType) {
                        case 'task':
                          AppRoutes.openTaskDetail(context, item.targetId);
                        case 'team':
                          AppRoutes.openTeamDetail(context, item.targetId);
                        case 'hackathon':
                          AppRoutes.openHackathonDetail(context, item.targetId);
                        default:
                          onNavigateTab(4);
                      }
                    },
                    leading: Icon(
                      item.targetType == 'team'
                          ? Icons.mail_outline
                          : item.targetType == 'task'
                              ? Icons.check_circle_outline
                              : Icons.emoji_events_outlined,
                      color: colors.primary,
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(item.subtitle),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const Spacer(),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
