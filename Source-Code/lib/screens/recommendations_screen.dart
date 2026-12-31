import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/match_card.dart';
import '../widgets/status_badge.dart';

enum _RecSection { teammates, hackathons, tasks }

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  late _RecSection _section;
  String? _hackMode;
  bool _unassignedTasksOnly = false;
  int _minMatchScore = 0;

  @override
  void initState() {
    super.initState();
    _section = _RecSection.values[widget.initialTab.clamp(0, 2)];
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Recommendations')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_RecSection>(
                segments: const [
                  ButtonSegment(
                    value: _RecSection.teammates,
                    label: Text('Teammates'),
                  ),
                  ButtonSegment(
                    value: _RecSection.hackathons,
                    label: Text('Hackathons'),
                  ),
                  ButtonSegment(
                    value: _RecSection.tasks,
                    label: Text('Tasks'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (sel) =>
                    setState(() => _section = sel.first),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              'Deterministic rule-based rankings using your profile skills, interests, roles, and deadlines.',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: switch (_section) {
              _RecSection.teammates => _buildTeammates(context, store),
              _RecSection.hackathons => _buildHackathons(context, store),
              _RecSection.tasks => _buildTasks(context, store),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTeammates(BuildContext context, HackMatchStore store) {
    final matches = store.matchedStudents
        .where((m) => m.score >= _minMatchScore)
        .toList();

    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final threshold in const [0, 50, 70]) ...[
                ChoiceChip(
                  label: Text(threshold == 0 ? 'All' : '$threshold%+ match'),
                  selected: _minMatchScore == threshold,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) =>
                      setState(() => _minMatchScore = threshold),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: matches.isEmpty
              ? EmptyState(
                  icon: Icons.person_search_outlined,
                  title: 'No teammate matches',
                  message: 'Lower the minimum match filter or add skills on your Profile.',
                  actionLabel: _minMatchScore > 0 ? 'Show all' : null,
                  onAction: _minMatchScore > 0
                      ? () => setState(() => _minMatchScore = 0)
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: matches.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final match = matches[index];
                    return MatchCard(
                      match: match,
                      onTap: () => AppRoutes.openStudentProfile(
                        context,
                        match.student.id,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHackathons(BuildContext context, HackMatchStore store) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final recs = store.recommendedHackathons(mode: _hackMode);

    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              ChoiceChip(
                label: const Text('All modes'),
                selected: _hackMode == null,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _hackMode = null),
              ),
              const SizedBox(width: 6),
              for (final mode in AppConstants.hackathonModes) ...[
                ChoiceChip(
                  label: Text(Formatters.modeLabel(mode)),
                  selected: _hackMode == mode,
                  visualDensity: VisualDensity.compact,
                  onSelected: (selected) =>
                      setState(() => _hackMode = selected ? mode : null),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: recs.isEmpty
              ? EmptyState(
                  icon: Icons.explore_off_outlined,
                  title: 'No hackathon recommendations',
                  message: 'Try clearing the mode filter or updating your profile interests.',
                  actionLabel: _hackMode != null ? 'Show all modes' : null,
                  onAction: _hackMode != null
                      ? () => setState(() => _hackMode = null)
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: recs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final rec = recs[index];
                    final hack = rec.hackathon;
                    final scoreColor = rec.score >= 75
                        ? Colors.green.shade700
                        : colors.primary;
                    return Card(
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          hack.title,
                                          style: textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${hack.organizer} • ${Formatters.modeLabel(hack.mode)}',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusBadge(
                                    label: '${rec.score}% • ${rec.fitLabel}',
                                    color: scoreColor,
                                    icon: Icons.auto_awesome,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              for (final reason in rec.reasons.take(3))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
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
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTasks(BuildContext context, HackMatchStore store) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final recs = store.recommendedTasks(unassignedOnly: _unassignedTasksOnly);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: const Text('Unassigned only'),
              selected: _unassignedTasksOnly,
              visualDensity: VisualDensity.compact,
              onSelected: (selected) =>
                  setState(() => _unassignedTasksOnly = selected),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: recs.isEmpty
              ? EmptyState(
                  icon: Icons.task_alt,
                  title: 'No task recommendations',
                  message: 'All matching tasks are completed or filtered out.',
                  actionLabel: _unassignedTasksOnly ? 'Show all open tasks' : null,
                  onAction: _unassignedTasksOnly
                      ? () => setState(() => _unassignedTasksOnly = false)
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: recs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final rec = recs[index];
                    final task = rec.task;
                    final scoreColor = rec.score >= 75
                        ? Colors.green.shade700
                        : colors.primary;
                    return Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => AppRoutes.openTaskDetail(context, task.id),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          task.title,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          [
                                            rec.hackathonTitle,
                                            ?rec.teamName,
                                          ].join(' • '),
                                          style: textTheme.bodySmall?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusBadge(
                                    label: '${rec.score}% • ${rec.fitLabel}',
                                    color: scoreColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              for (final reason in rec.reasons.take(3))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.arrow_right,
                                        size: 16,
                                        color: colors.secondary,
                                      ),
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
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
