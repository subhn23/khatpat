import 'package:flutter_test/flutter_test.dart';
import 'package:khatpat/backup.dart';
import 'package:khatpat/native.dart';
import 'package:khatpat/reminder.dart';
import 'package:khatpat/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Friday.
final _t = DateTime(2026, 12, 25, 10);

Future<Store> _store() async {
  SharedPreferences.setMockInitialValues({});
  return Store(await SharedPreferences.getInstance(), now: _t);
}

void main() {
  test('once rings at the next such time, weekly on its days', () {
    final once = const Reminder(id: 1, hour: 9, minute: 30).turned(true, _t);
    expect(once.nextAfter(_t), DateTime(2026, 12, 26, 9, 30));
    const monday = Reminder(id: 2, hour: 9, minute: 0, days: {1});
    expect(monday.nextAfter(_t), DateTime(2026, 12, 28, 9));
    const friday = Reminder(id: 3, hour: 10, minute: 0, days: {5});
    expect(friday.nextAfter(_t), DateTime(2027, 1, 1, 10));
    expect(
      const Reminder(id: 4, hour: 1, minute: 0, on: false).nextAfter(_t),
      isNull,
    );
    expect(
      const Reminder(id: 5, hour: 1, minute: 0, days: {1, 2, 3, 4, 5}).repeats,
      'Weekdays',
    );
  });

  test(
    'a due reminder is said once, and a one-off then switches off',
    () async {
      final store = await _store();
      store.saveReminder(
        const Reminder(
          id: 1,
          hour: 10,
          minute: 1,
          label: 'Tea',
        ).turned(true, _t),
      );
      expect(store.dueReminders(_t.add(const Duration(seconds: 59))), isEmpty);
      final due = store.dueReminders(_t.add(const Duration(seconds: 60)));
      expect(due.single.label, 'Tea');
      expect(store.reminders.single.on, isFalse);
      expect(store.dueReminders(_t.add(const Duration(seconds: 61))), isEmpty);
    },
  );

  test(
    'the system is given the countdown and the reminders that are on',
    () async {
      final store = await _store();
      store.saveReminder(
        const Reminder(id: 1, hour: 8, minute: 0, days: {1, 3}, label: 'Gym'),
      );
      store.saveReminder(const Reminder(id: 2, hour: 9, minute: 0, on: false));
      store.focus = store.focus.start(_t);
      final list = alarms(store);
      expect([for (final a in list) a['id']], [1, 101]);
      expect(
        list.first['at'],
        _t.add(const Duration(minutes: 10)).millisecondsSinceEpoch,
      );
      expect(list.last, containsPair('days', [1, 3]));
      expect(list.last['at'], isNull);
    },
  );

  test(
    'a backup restores everything, and a bad file changes nothing',
    () async {
      final store = await _store();
      store.addTag('Study');
      store.saveReminder(const Reminder(id: 1, hour: 8, minute: 0, days: {1}));
      await store.prefs.setString('swatch', 'mint');
      final backup = writeBackup(store.prefs);

      store.removeTag('Study');
      store.removeReminder(store.reminders.single);
      for (final bad in [
        'nonsense',
        '[]',
        '{"khatpat": 2}',
        '{"khatpat": 1, "tags": [3]}',
        '{"khatpat": 1, "reminders": [{"hour": 99}]}',
      ]) {
        await expectLater(readBackup(store.prefs, bad), throwsFormatException);
      }
      expect(store.prefs.getString('swatch'), 'mint');

      await readBackup(store.prefs, backup);
      store.load();
      expect(store.tags, ['Study']);
      expect(store.reminders.single.days, {1});
    },
  );
}
