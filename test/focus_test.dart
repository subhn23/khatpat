import 'package:flutter_test/flutter_test.dart';
import 'package:khatpat/focus.dart';
import 'package:khatpat/store.dart';
import 'package:khatpat/world.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t = DateTime(2026, 12, 25, 10);

void main() {
  test('pause keeps the time left, and a saved countdown carries on', () {
    var f = const FocusState(timerMinutes: 10).start(_t);
    f = f.pause(_t.add(const Duration(minutes: 3)));
    expect(f.remaining(_t.add(const Duration(hours: 1))).inMinutes, 7);
    f = f.start(_t.add(const Duration(hours: 1)));
    final back = FocusState.fromJson(f.toJson());
    expect(back.remaining(_t.add(const Duration(minutes: 62))).inMinutes, 5);
    expect(back.finished(_t.add(const Duration(minutes: 67))), isTrue);
  });

  test('every fourth focus round earns a long break', () {
    var f = const FocusState(mode: FocusMode.pomodoro);
    final phases = <Phase>[];
    for (var i = 0; i < 8; i++) {
      f = f.next(completed: true);
      phases.add(f.phase);
    }
    expect(phases, [
      Phase.shortBreak,
      Phase.focus,
      Phase.shortBreak,
      Phase.focus,
      Phase.shortBreak,
      Phase.focus,
      Phase.longBreak,
      Phase.focus,
    ]);
    expect(f.done, 4);
  });

  test('a skipped round is not counted', () {
    final f = const FocusState(mode: FocusMode.pomodoro).next(completed: false);
    expect((f.done, f.phase), (0, Phase.shortBreak));
  });

  test('countdown text rounds up', () {
    expect(countdown(const Duration(milliseconds: 1)), '00:01');
    expect(countdown(const Duration(minutes: 25)), '25:00');
    expect(countdown(const Duration(hours: 1)), '1:00:00');
  });

  test(
    'finished focus time is recorded under its tag, breaks are not',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = Store(prefs)..addTag('Study');
      store.focus = store.focus.edit(mode: FocusMode.pomodoro).start(_t);
      final end = _t.add(const Duration(minutes: 25));
      expect(store.tick(end.subtract(const Duration(seconds: 1))), isNull);
      expect(store.tick(end), 'Focus done. Take a short break.');
      store.focus = store.focus.start(end);
      expect(store.tick(end.add(const Duration(minutes: 5))), isNotNull);
      final again = Store(prefs);
      expect(again.minutesToday(end, 'Study'), 25);
      expect(again.log, hasLength(1));
      again.removeTag('Study');
      expect(Store(prefs).tags, isEmpty);
      expect(Store(prefs).focus.tag, isNull);
    },
  );

  test('cities are found and compared with here', () {
    expect(searchCities('lond').first, const City('London', 'Europe/London'));
    expect(searchCities('mumbai').single.zone, 'Asia/Kolkata');
    expect(searchCities('zzzz'), isEmpty);
    final now = DateTime.utc(2026, 12, 25, 20);
    final tokyo = timeIn(const City('Tokyo', 'Asia/Tokyo'), now);
    expect(
      (tokyo.time.hour, tokyo.day, tokyo.ahead),
      (5, 'Tomorrow', '9h ahead'),
    );
    final india = timeIn(const City('Delhi', 'Asia/Kolkata'), now);
    expect(india.ahead, '5h 30m ahead');
  });
}
