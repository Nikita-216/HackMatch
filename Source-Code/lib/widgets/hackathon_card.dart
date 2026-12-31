import 'package:material_ui/material_ui.dart';

import '../models/hackathon.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

class HackathonCard extends StatelessWidget {
  const HackathonCard({
    super.key,
    required this.hackathon,
    required this.onTap,
    required this.onToggleBookmark,
  });

  final Hackathon hackathon;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final statusColor = _statusColor(colors, hackathon.registrationStatus);
    final countdown = Formatters.countdownLabel(hackathon.registrationDeadline);
    final visibleTracks = hackathon.tracks.take(3).toList();
    final extraTracks = hackathon.tracks.length - visibleTracks.length;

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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hackathon.title,
                          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${hackathon.organizer} • ${hackathon.location}',
                          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: hackathon.isBookmarked ? 'Remove bookmark' : 'Bookmark event',
                    onPressed: onToggleBookmark,
                    icon: Icon(
                      hackathon.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: hackathon.isBookmarked ? colors.primary : colors.onSurfaceVariant,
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
                    label: Formatters.registrationLabel(hackathon.registrationStatus),
                    color: statusColor,
                  ),
                  StatusBadge(
                    label: Formatters.modeLabel(hackathon.mode),
                    color: colors.primary,
                  ),
                  StatusBadge(
                    label: countdown,
                    color: countdown == 'Closed'
                        ? colors.outline
                        : Colors.orange.shade800,
                    icon: Icons.schedule,
                  ),
                ],
              ),
              if (visibleTracks.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final track in visibleTracks)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          track,
                          style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ),
                    if (extraTracks > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+$extraTracks',
                          style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 14, color: colors.onSurfaceVariant),
                  const SizedBox(width: 5),
                  Text(
                    '${Formatters.shortDate(hackathon.startDate)} – ${Formatters.shortDate(hackathon.endDate)}',
                    style: textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const Spacer(),
                  if (hackathon.prizePool.isNotEmpty)
                    Text(
                      hackathon.prizePool,
                      style: textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(ColorScheme colors, String status) {
    switch (status) {
      case 'registered':
        return colors.secondary;
      case 'submitted':
        return Colors.green.shade700;
      case 'interested':
        return Colors.indigo.shade500;
      default:
        return colors.outline;
    }
  }
}
