import 'package:material_ui/material_ui.dart';

import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../widgets/status_badge.dart';

class TeamsScreen extends StatelessWidget {
  const TeamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teams & Matching'),
        actions: [
          TextButton.icon(
            onPressed: () => AppRoutes.openSkillMatching(context),
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Match'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            '${store.teams.length} teams, ${store.teamMembers.length} member records & ${store.peerStudents.length} peers ready for matching (M3–M4).',
            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          for (final team in store.teams)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              team.name,
                              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          StatusBadge(
                            label: team.inviteCode,
                            color: colors.primary,
                            icon: Icons.key_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        store.hackathonTitle(team.hackathonId),
                        style: textTheme.bodySmall?.copyWith(color: colors.secondary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        team.ideaSummary,
                        style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          StatusBadge(
                            label:
                                '${store.teamMembers.where((m) => m.teamId == team.id && m.status == 'member').length}/${team.maxMembers} members',
                            color: colors.secondary,
                          ),
                          StatusBadge(
                            label:
                                '${store.teamMembers.where((m) => m.teamId == team.id && m.status != 'member').length} pending',
                            color: Colors.orange.shade700,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
