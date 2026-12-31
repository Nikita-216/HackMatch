import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../providers/hackmatch_store.dart';
import '../utils/formatters.dart';
import '../widgets/status_badge.dart';
import 'add_hackathon_sheet.dart';

class HackathonDetailScreen extends StatefulWidget {
  const HackathonDetailScreen({super.key, required this.hackathonId});

  final String hackathonId;

  @override
  State<HackathonDetailScreen> createState() => _HackathonDetailScreenState();
}

class _HackathonDetailScreenState extends State<HackathonDetailScreen> {
  final _notesController = TextEditingController();
  bool _notesInitialized = false;
  bool _savingNotes = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveNotes(HackMatchStore store, String id) async {
    setState(() => _savingNotes = true);
    await store.updateHackathonNotes(id, _notesController.text);
    if (!mounted) return;
    setState(() => _savingNotes = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notes saved offline.')),
    );
  }

  Future<void> _confirmDelete(HackMatchStore store, String id, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete hackathon?'),
        content: Text(
          'Remove "$title"? Any linked teams, tasks, and submission items will also be deleted. Past results stay preserved.',
        ),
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
    if (confirmed != true || !mounted) return;
    await store.deleteHackathon(id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final hackathon = store.hackathonById(widget.hackathonId);

    if (hackathon == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Details')),
        body: const Center(child: Text('This hackathon is no longer available.')),
      );
    }

    if (!_notesInitialized) {
      _notesController.text = hackathon.userNotes;
      _notesInitialized = true;
    }

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final teams = store.teamsForHackathon(hackathon.id);
    final tasks = store.tasksForHackathon(hackathon.id);
    final doneTasks = tasks.where((t) => t.isDone).length;
    final submissions = store.submissionItemsForHackathon(hackathon.id);
    final completedSubs = submissions.where((s) => s.isCompleted).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Details'),
        actions: [
          IconButton(
            tooltip: hackathon.isBookmarked ? 'Remove bookmark' : 'Bookmark event',
            onPressed: () => store.toggleHackathonBookmark(hackathon.id),
            icon: Icon(
              hackathon.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              color: hackathon.isBookmarked ? colors.primary : null,
            ),
          ),
          IconButton(
            tooltip: 'Edit hackathon',
            onPressed: () => AddHackathonSheet.show(context, existing: hackathon),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete hackathon',
            onPressed: () => _confirmDelete(store, hackathon.id, hackathon.title),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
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
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeroPill(label: Formatters.modeLabel(hackathon.mode)),
                    _HeroPill(label: Formatters.countdownLabel(hackathon.registrationDeadline)),
                    if (hackathon.isCustom) const _HeroPill(label: 'Custom'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  hackathon.title,
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${hackathon.organizer} • ${hackathon.location}',
                  style: textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
                if (hackathon.prizePool.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.emoji_events_outlined, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Prize Pool: ${hackathon.prizePool}',
                        style: textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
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
                    'Registration Status',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final status in AppConstants.registrationStatuses)
                        ChoiceChip(
                          label: Text(Formatters.registrationLabel(status)),
                          selected: hackathon.registrationStatus == status,
                          onSelected: (_) =>
                              store.updateHackathonRegistration(hackathon.id, status),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Timeline',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  _TimelineRow(
                    icon: Icons.event_busy_outlined,
                    label: 'Registration deadline',
                    value: Formatters.fullDate(hackathon.registrationDeadline),
                  ),
                  const SizedBox(height: 8),
                  _TimelineRow(
                    icon: Icons.play_circle_outline,
                    label: 'Hackathon dates',
                    value:
                        '${Formatters.fullDate(hackathon.startDate)} – ${Formatters.fullDate(hackathon.endDate)}',
                  ),
                ],
              ),
            ),
          ),
          if (hackathon.tracks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tracks',
                      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final track in hackathon.tracks)
                          Chip(
                            label: Text(track),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (hackathon.description.isNotEmpty || hackathon.rules.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hackathon.description.isNotEmpty) ...[
                      Text(
                        'About',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(hackathon.description, style: textTheme.bodyMedium),
                    ],
                    if (hackathon.description.isNotEmpty && hackathon.rules.isNotEmpty)
                      const Divider(height: 24),
                    if (hackathon.rules.isNotEmpty) ...[
                      Text(
                        'Rules & Guidelines',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hackathon.rules,
                        style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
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
                    'Teams & Readiness',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniMetric(
                          label: 'Teams',
                          value: '${teams.length}',
                          color: colors.primary,
                        ),
                      ),
                      Expanded(
                        child: _MiniMetric(
                          label: 'Tasks Done',
                          value: '$doneTasks/${tasks.length}',
                          color: colors.secondary,
                        ),
                      ),
                      Expanded(
                        child: _MiniMetric(
                          label: 'Deliverables',
                          value: '$completedSubs/${submissions.length}',
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  if (teams.isNotEmpty) ...[
                    const Divider(height: 20),
                    for (final team in teams)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(Icons.groups_outlined, size: 18, color: colors.secondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${team.name} (${store.memberCountForTeam(team.id)}/${team.maxMembers})',
                                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            StatusBadge(label: team.inviteCode, color: colors.primary),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personal Notes',
                    style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Ideas, teammate contacts, mentor tips, or reminders...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: _savingNotes ? null : () => _saveNotes(store, hackathon.id),
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Save Notes'),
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

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label});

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

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
