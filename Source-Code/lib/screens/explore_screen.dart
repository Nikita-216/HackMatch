import 'package:material_ui/material_ui.dart';

import '../providers/hackmatch_store.dart';
import '../utils/formatters.dart';
import '../widgets/status_badge.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Explore Hackathons')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            '${store.hackathons.length} events synced offline in SQLite • Search, filters & detail view arrive in Milestone M2.',
            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          for (final hack in store.hackathons)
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
                              hack.title,
                              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Icon(
                            hack.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                            size: 20,
                            color: hack.isBookmarked ? colors.primary : colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${hack.organizer} • ${hack.location}',
                        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: Formatters.modeLabel(hack.mode),
                            color: colors.primary,
                          ),
                          StatusBadge(
                            label: Formatters.registrationLabel(hack.registrationStatus),
                            color: colors.secondary,
                          ),
                          StatusBadge(
                            label: 'Due ${Formatters.shortDate(hack.registrationDeadline)}',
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
