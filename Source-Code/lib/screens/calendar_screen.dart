import 'package:material_ui/material_ui.dart';

import '../models/calendar_event.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../services/calendar_service.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

enum _CalendarMode { month, week }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late DateTime _focusedMonth;
  late DateTime _selectedDay;
  _CalendarMode _mode = _CalendarMode.month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDay = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Color _colorForType(ColorScheme colors, CalendarEventType type) {
    switch (type) {
      case CalendarEventType.hackathon:
        return colors.primary;
      case CalendarEventType.registrationDeadline:
        return Colors.orange.shade800;
      case CalendarEventType.taskDue:
        return colors.secondary;
      case CalendarEventType.submissionDeadline:
        return colors.error;
    }
  }

  void _shiftPeriod(int delta) {
    setState(() {
      if (_mode == _CalendarMode.month) {
        _focusedMonth = DateTime(
          _focusedMonth.year,
          _focusedMonth.month + delta,
          1,
        );
      } else {
        _selectedDay = _selectedDay.add(Duration(days: delta * 7));
        _focusedMonth = DateTime(_selectedDay.year, _selectedDay.month, 1);
      }
    });
  }

  void _openEvent(BuildContext context, CalendarEvent event) {
    if (event.targetType == 'hackathon') {
      AppRoutes.openHackathonDetail(context, event.targetId);
    } else {
      AppRoutes.openTaskDetail(context, event.targetId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final allEvents = store.calendarEvents;
    final grouped = CalendarService.groupByDay(allEvents);
    final selectedEvents = CalendarService.eventsForDay(allEvents, _selectedDay);

    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final leadingBlanks = _focusedMonth.weekday - 1;
    final weekStart = _selectedDay.subtract(
      Duration(days: _selectedDay.weekday - 1),
    );
    final weekDays = [
      for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar & Schedule'),
        actions: [
          TextButton(
            onPressed: () {
              final today = _today;
              setState(() {
                _selectedDay = today;
                _focusedMonth = DateTime(today.year, today.month, 1);
              });
            },
            child: const Text('Today'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous',
                  onPressed: () => _shiftPeriod(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  tooltip: 'Next',
                  onPressed: () => _shiftPeriod(1),
                  icon: const Icon(Icons.chevron_right),
                ),
                SegmentedButton<_CalendarMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: _CalendarMode.month, label: Text('M')),
                    ButtonSegment(value: _CalendarMode.week, label: Text('W')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (sel) =>
                      setState(() => _mode = sel.first),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final label in _weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (_mode == _CalendarMode.month)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  mainAxisExtent: 46,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < leadingBlanks) return const SizedBox.shrink();
                  final day = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month,
                    index - leadingBlanks + 1,
                  );
                  return _DayCell(
                    day: day,
                    events: grouped[day] ?? const [],
                    isToday: day == _today,
                    isSelected: day == _selectedDay,
                    colorForType: (t) => _colorForType(colors, t),
                    onTap: () => setState(() => _selectedDay = day),
                  );
                },
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final day in weekDays)
                    Expanded(
                      child: SizedBox(
                        height: 54,
                        child: _DayCell(
                          day: day,
                          events: grouped[day] ?? const [],
                          isToday: day == _today,
                          isSelected: day == _selectedDay,
                          colorForType: (t) => _colorForType(colors, t),
                          onTap: () => setState(() => _selectedDay = day),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            height: 28,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final type in CalendarEventType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _colorForType(colors, type),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          switch (type) {
                            CalendarEventType.hackathon => 'Hackathon',
                            CalendarEventType.registrationDeadline =>
                              'Registration',
                            CalendarEventType.taskDue => 'Task',
                            CalendarEventType.submissionDeadline => 'Submission',
                          },
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  Formatters.fullDate(Formatters.toIsoDate(_selectedDay)),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${selectedEvents.length} ${selectedEvents.length == 1 ? 'item' : 'items'}',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (selectedEvents.isEmpty)
            const EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Nothing scheduled',
              message: 'No deadlines or events fall on this date.',
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                children: [
                  for (final event in selectedEvents)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Builder(
                        builder: (context) {
                          final color = event.isOverdue
                              ? colors.error
                              : _colorForType(colors, event.type);
                          return Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              onTap: () => _openEvent(context, event),
                              leading: Container(
                                width: 10,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              title: Text(
                                event.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  decoration: event.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: Text(event.subtitle),
                              trailing: StatusBadge(
                                label: event.isOverdue
                                    ? 'Overdue'
                                    : event.isCompleted
                                        ? 'Done'
                                        : event.categoryLabel,
                                color: event.isCompleted
                                    ? Colors.green.shade700
                                    : color,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.events,
    required this.isToday,
    required this.isSelected,
    required this.colorForType,
    required this.onTap,
  });

  final DateTime day;
  final List<CalendarEvent> events;
  final bool isToday;
  final bool isSelected;
  final Color Function(CalendarEventType) colorForType;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasOverdue = events.any((e) => e.isOverdue);
    final dots = events.take(3).toList();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primaryContainer
              : hasOverdue
                  ? colors.errorContainer.withValues(alpha: 0.45)
                  : null,
          borderRadius: BorderRadius.circular(12),
          border: isToday
              ? Border.all(color: colors.primary, width: 1.5)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected || isToday
                    ? FontWeight.w800
                    : FontWeight.w500,
                color: isSelected ? colors.onPrimaryContainer : colors.onSurface,
              ),
            ),
            if (dots.isNotEmpty) ...[
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final ev in dots)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1.2),
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: ev.isOverdue
                            ? colors.error
                            : colorForType(ev.type),
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
