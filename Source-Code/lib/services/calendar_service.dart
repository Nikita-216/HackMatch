import '../models/calendar_event.dart';
import '../models/hackathon.dart';
import '../models/task_item.dart';

abstract final class CalendarService {
  static List<CalendarEvent> aggregateEvents({
    required List<Hackathon> hackathons,
    required List<TaskItem> tasks,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final hackMap = {for (final h in hackathons) h.id: h.title};
    final events = <CalendarEvent>[];

    for (final hack in hackathons) {
      final reg = _parseDay(hack.registrationDeadline);
      if (reg != null) {
        final isClosed = hack.registrationStatus != 'registered' &&
            hack.registrationStatus != 'submitted' &&
            reg.isBefore(today);
        events.add(
          CalendarEvent(
            id: 'reg_${hack.id}',
            date: reg,
            type: CalendarEventType.registrationDeadline,
            title: 'Reg Deadline: ${hack.title}',
            subtitle: hack.organizer,
            targetType: 'hackathon',
            targetId: hack.id,
            isOverdue: isClosed,
            isCompleted: hack.registrationStatus == 'registered' ||
                hack.registrationStatus == 'submitted',
          ),
        );
      }

      final start = _parseDay(hack.startDate);
      if (start != null) {
        events.add(
          CalendarEvent(
            id: 'start_${hack.id}',
            date: start,
            type: CalendarEventType.hackathon,
            title: 'Starts: ${hack.title}',
            subtitle: hack.location,
            targetType: 'hackathon',
            targetId: hack.id,
          ),
        );
      }

      final end = _parseDay(hack.endDate);
      if (end != null) {
        final isSubmitted = hack.registrationStatus == 'submitted';
        final overdue = !isSubmitted &&
            hack.registrationStatus == 'registered' &&
            end.isBefore(today);
        events.add(
          CalendarEvent(
            id: 'sub_${hack.id}',
            date: end,
            type: CalendarEventType.submissionDeadline,
            title: 'Submission: ${hack.title}',
            subtitle: isSubmitted ? 'Submitted' : 'Final deadline',
            targetType: 'hackathon',
            targetId: hack.id,
            isOverdue: overdue,
            isCompleted: isSubmitted,
          ),
        );
      }
    }

    for (final task in tasks) {
      final due = task.dueDate != null ? _parseDay(task.dueDate!) : null;
      if (due == null) continue;
      events.add(
        CalendarEvent(
          id: 'task_${task.id}',
          date: due,
          type: CalendarEventType.taskDue,
          title: task.title,
          subtitle: hackMap[task.hackathonId] ?? 'Hackathon task',
          targetType: 'task',
          targetId: task.id,
          isOverdue: task.isOverdue(now: ref),
          isCompleted: task.isDone,
        ),
      );
    }

    events.sort((a, b) {
      final dayCmp = a.dayKey.compareTo(b.dayKey);
      if (dayCmp != 0) return dayCmp;
      return a.title.compareTo(b.title);
    });
    return events;
  }

  static List<CalendarEvent> eventsForDay(
    List<CalendarEvent> allEvents,
    DateTime day,
  ) {
    final target = DateTime(day.year, day.month, day.day);
    return allEvents.where((e) => e.dayKey == target).toList();
  }

  static Map<DateTime, List<CalendarEvent>> groupByDay(
    List<CalendarEvent> allEvents,
  ) {
    final map = <DateTime, List<CalendarEvent>>{};
    for (final event in allEvents) {
      map.putIfAbsent(event.dayKey, () => []).add(event);
    }
    return map;
  }

  static DateTime? _parseDay(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}
