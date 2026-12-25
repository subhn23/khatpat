import 'package:flutter_test/flutter_test.dart';
import 'package:khatpat/time.dart';

void main() {
  test('12 and 24 hour clocks', () {
    DateTime at(int h) => DateTime(2026, 12, 25, h);
    expect(hours(at(0), hour24: true), ('00', null));
    expect(hours(at(0), hour24: false), ('12', 'AM'));
    expect(hours(at(12), hour24: false), ('12', 'PM'));
    expect(hours(at(15), hour24: false), ('3', 'PM'));
  });

  test('day and date in words', () {
    final t = DateTime(2026, 12, 25);
    expect(weekday(t), 'Friday');
    expect(date(t), '25 December 2026');
  });

  test('the screen shift stays small and moves every minute', () {
    final seen = <Object>{};
    for (var m = 0; m < 25; m++) {
      final o = shiftAt(DateTime(2026, 1, 1, 10, m));
      expect(o.dx.abs() <= 6 && o.dy.abs() <= 6, isTrue);
      seen.add(o);
    }
    expect(seen.length, 25);
  });
}
