import 'dart:ui' show Offset;

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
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

String two(int n) => n.toString().padLeft(2, '0');

/// Hours as shown on the card, and "AM" or "PM" for the 12 hour clock.
(String, String?) hours(DateTime t, {required bool hour24}) => hour24
    ? (two(t.hour), null)
    : ('${(t.hour + 11) % 12 + 1}', t.hour < 12 ? 'AM' : 'PM');

String weekday(DateTime t) => _days[t.weekday - 1];

String date(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';

/// Where to nudge the clock during this minute, to spare the screen.
Offset shiftAt(DateTime t) {
  const steps = [-6.0, -3.0, 0.0, 3.0, 6.0];
  final minute = t.hour * 60 + t.minute;
  // Five steps across, five down: a new place every minute for 25 minutes.
  return Offset(steps[minute % 5], steps[minute ~/ 5 % 5]);
}
