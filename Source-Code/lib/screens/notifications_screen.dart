import 'package:material_ui/material_ui.dart';

import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../services/notification_service.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _openReminderTarget(
    BuildContext context,
    PlannedReminder reminder,
  ) async {
    final parsed = NotificationPayload.tryParse(reminder.payload);
    if (parsed == null) return;
    switch (parsed.targetType) {
      case 'hackathon':
        await AppRoutes.openHackathonDetail(context, parsed.targetId);
      case 'task':
        await AppRoutes.openTaskDetail(context, parsed.targetId);
      case 'team':
        await AppRoutes.openTeamDetail(context, parsed.targetId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final settings = store.notificationSettings;
    final reminders = store.plannedReminders;
    final permissionGranted = store.notificationService.permissionGranted;
    final isAvailable = store.notificationService.isAvailable;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (reminders.isNotEmpty)
            TextButton(
              onPressed: () async {
                await store.updateNotificationSettings(
                  settings.copyWith(enabled: false),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All local reminders paused.')),
                  );
                }
              },
              child: const Text('Pause all'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    permissionGranted
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: permissionGranted ? colors.secondary : colors.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          permissionGranted
                              ? 'Local reminders enabled'
                              : isAvailable
                                  ? 'Notification permission needed'
                                  : 'Preview mode (offline planner)',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Offline-only local reminders (no remote push server).',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!permissionGranted && isAvailable)
                    FilledButton.tonal(
                      onPressed: () async {
                        final granted = await store.requestNotificationPermission();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                granted
                                    ? 'Notifications enabled and reminders synced.'
                                    : 'Permission denied. Reminders remain viewable here.',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Allow'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Enable local notifications',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Master toggle for all reminder categories'),
                  value: settings.enabled,
                  onChanged: (value) => store.updateNotificationSettings(
                    settings.copyWith(enabled: value),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Task deadlines'),
                  value: settings.taskDeadlines,
                  onChanged: settings.enabled
                      ? (value) => store.updateNotificationSettings(
                            settings.copyWith(taskDeadlines: value),
                          )
                      : null,
                ),
                SwitchListTile(
                  title: const Text('Overdue task reminders'),
                  value: settings.overdueTasks,
                  onChanged: settings.enabled
                      ? (value) => store.updateNotificationSettings(
                            settings.copyWith(overdueTasks: value),
                          )
                      : null,
                ),
                SwitchListTile(
                  title: const Text('Hackathon registration deadlines'),
                  value: settings.registrationDeadlines,
                  onChanged: settings.enabled
                      ? (value) => store.updateNotificationSettings(
                            settings.copyWith(registrationDeadlines: value),
                          )
                      : null,
                ),
                SwitchListTile(
                  title: const Text('Hackathon submission deadlines'),
                  value: settings.submissionDeadlines,
                  onChanged: settings.enabled
                      ? (value) => store.updateNotificationSettings(
                            settings.copyWith(submissionDeadlines: value),
                          )
                      : null,
                ),
                SwitchListTile(
                  title: const Text('Team invitations & updates'),
                  value: settings.teamInvitations,
                  onChanged: settings.enabled
                      ? (value) => store.updateNotificationSettings(
                            settings.copyWith(teamInvitations: value),
                          )
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Planned Reminders (${reminders.length})',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (reminders.isEmpty)
            const EmptyState(
              icon: Icons.notifications_none,
              title: 'No reminders scheduled',
              message: 'Enable categories above or add tasks/deadlines to see reminders here.',
            )
          else
            for (final reminder in reminders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => _openReminderTarget(context, reminder),
                    leading: Icon(
                      reminder.category == ReminderCategory.overdueTask
                          ? Icons.warning_amber_rounded
                          : Icons.notifications_outlined,
                      color: reminder.category == ReminderCategory.overdueTask
                          ? colors.error
                          : colors.primary,
                    ),
                    title: Text(
                      reminder.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${reminder.body}\n${Formatters.fullDate(Formatters.toIsoDate(reminder.scheduledAt))}',
                    ),
                    isThreeLine: true,
                    trailing: StatusBadge(
                      label: reminder.categoryLabel,
                      color: reminder.category == ReminderCategory.overdueTask
                          ? colors.error
                          : colors.secondary,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
