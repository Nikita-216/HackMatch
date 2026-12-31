import 'package:material_ui/material_ui.dart';

import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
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
    final readinessPercent = (store.submissionReadiness * 100).round();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $firstName',
                      style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.primaryRole ?? 'HackMatch student hub',
                      style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => onNavigateTab(4),
                tooltip: 'Profile',
                icon: const Icon(Icons.person_outline),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    style: textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.88)),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => onNavigateTab(1),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: colors.primary,
                        ),
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('Explore events'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => onNavigateTab(2),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        icon: const Icon(Icons.group_add_outlined, size: 18),
                        label: const Text('Find teammates'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.38,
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
                value: '${store.teams.length}',
                accentColor: colors.secondary,
                onTap: () => onNavigateTab(2),
              ),
              StatTile(
                icon: Icons.checklist_outlined,
                label: 'Open Tasks',
                value: '${store.openTasks.length}',
                accentColor: Colors.orange.shade700,
                onTap: () => onNavigateTab(3),
              ),
              StatTile(
                icon: Icons.rocket_launch_outlined,
                label: 'Submission Ready',
                value: '$readinessPercent%',
                accentColor: Colors.green.shade700,
                onTap: () => onNavigateTab(3),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SectionHeader(
            title: 'Upcoming Hackathons',
            actionLabel: 'See all',
            onAction: () => onNavigateTab(1),
          ),
          const SizedBox(height: 8),
          for (final hack in store.hackathons.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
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
                                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            StatusBadge(
                              label: Formatters.registrationLabel(hack.registrationStatus),
                              color: hack.registrationStatus == 'registered'
                                  ? colors.secondary
                                  : colors.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${hack.organizer} • ${Formatters.modeLabel(hack.mode)}',
                          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.schedule, size: 15, color: colors.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              'Deadline ${Formatters.shortDate(hack.registrationDeadline)}',
                              style: textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
                            ),
                            const Spacer(),
                            if (hack.prizePool.isNotEmpty)
                              Text(
                                hack.prizePool,
                                style: textTheme.labelLarge?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          _SectionHeader(
            title: 'Recent Achievements',
            actionLabel: 'Profile',
            onAction: () => onNavigateTab(4),
          ),
          const SizedBox(height: 8),
          if (store.pastResults.isNotEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.emoji_events_outlined, color: Colors.amber.shade800),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${store.pastResults.first.placement} • ${store.pastResults.first.projectTitle}',
                            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${store.pastResults.first.eventTitle} (${store.pastResults.length} recorded)',
                            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
