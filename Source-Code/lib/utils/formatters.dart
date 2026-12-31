abstract final class Formatters {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String shortDate(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return '${_months[parsed.month - 1]} ${parsed.day}';
  }

  static String fullDate(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return '${_months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }

  static String countdownLabel(String isoDate, {DateTime? now}) {
    final target = DateTime.tryParse(isoDate);
    if (target == null) return 'TBD';
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final targetDay = DateTime(target.year, target.month, target.day);
    final days = targetDay.difference(today).inDays;

    if (days < 0) return 'Closed';
    if (days == 0) return 'Due today';
    if (days == 1) return '1 day left';
    return '$days days left';
  }

  static String modeLabel(String mode) {
    switch (mode) {
      case 'online':
        return 'Online';
      case 'in_person':
        return 'In-Person';
      case 'hybrid':
        return 'Hybrid';
      default:
        return mode;
    }
  }

  static String registrationLabel(String status) {
    switch (status) {
      case 'interested':
        return 'Interested';
      case 'registered':
        return 'Registered';
      case 'submitted':
        return 'Submitted';
      default:
        return 'Open';
    }
  }

  static String availabilityLabel(String availability) {
    switch (availability) {
      case 'available':
        return 'Available now';
      case 'open_to_invites':
        return 'Open to invites';
      case 'busy':
        return 'Busy';
      default:
        return availability;
    }
  }

  static String taskDueLabel(
    String? isoDate, {
    required bool isDone,
    DateTime? now,
  }) {
    if (isDone) return 'Completed';
    if (isoDate == null || isoDate.trim().isEmpty) return 'No due date';
    final target = DateTime.tryParse(isoDate);
    if (target == null) return isoDate;
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final targetDay = DateTime(target.year, target.month, target.day);
    final days = targetDay.difference(today).inDays;

    if (days < 0) return 'Overdue • ${-days}d';
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return 'Due in ${days}d';
  }

  static String toIsoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static String? validateOptionalUrl(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      return 'Enter a valid http:// or https:// URL';
    }
    return null;
  }
}
