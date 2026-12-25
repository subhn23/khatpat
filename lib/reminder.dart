const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// A time of day to be told about, once or on chosen weekdays.
class Reminder {
  const Reminder({
    required this.id,
    required this.hour,
    required this.minute,
    this.days = const {},
    this.label = '',
    this.on = true,
    this.at,
  });

  final int id;
  final int hour, minute;

  /// Weekdays as in [DateTime.weekday]; empty means once.
  final Set<int> days;
  final String label;
  final bool on;

  /// When a one-off reminder rings.
  final DateTime? at;

  /// Switched on or off. A one-off switched on rings at its next time.
  Reminder turned(bool on, DateTime now) => Reminder(
    id: id,
    hour: hour,
    minute: minute,
    days: days,
    label: label,
    on: on,
    at: on && days.isEmpty ? _next(now, const {}) : null,
  );

  DateTime _next(DateTime after, Set<int> days) {
    for (var d = 0; d <= 7; d++) {
      final t = DateTime(after.year, after.month, after.day + d, hour, minute);
      if (t.isAfter(after) && (days.isEmpty || days.contains(t.weekday))) {
        return t;
      }
    }
    throw StateError('No day of the week matches $days');
  }

  /// The first time after [after] that it rings, or null if it will not.
  DateTime? nextAfter(DateTime after) {
    if (!on) return null;
    if (days.isNotEmpty) return _next(after, days);
    return at != null && at!.isAfter(after) ? at : null;
  }

  String get repeats {
    if (days.isEmpty) return 'Once';
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && !days.contains(6) && !days.contains(7)) {
      return 'Weekdays';
    }
    return [
      for (var d = 1; d <= 7; d++)
        if (days.contains(d)) dayNames[d - 1],
    ].join(', ');
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'hour': hour,
    'minute': minute,
    'days': days.toList()..sort(),
    'label': label,
    'on': on,
    'at': at?.toIso8601String(),
  };

  /// Throws if [j] is not a reminder.
  static Reminder fromJson(Map<String, Object?> j) {
    final r = Reminder(
      id: j['id']! as int,
      hour: j['hour']! as int,
      minute: j['minute']! as int,
      days: {...(j['days']! as List).cast<int>()},
      label: j['label']! as String,
      on: j['on']! as bool,
      at: j['at'] == null ? null : DateTime.parse(j['at']! as String),
    );
    if (r.hour < 0 ||
        r.hour > 23 ||
        r.minute < 0 ||
        r.minute > 59 ||
        r.days.any((d) => d < 1 || d > 7)) {
      throw const FormatException('Not a time of day');
    }
    return r;
  }
}
