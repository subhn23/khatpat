import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'focus.dart';
import 'reminder.dart';
import 'world.dart';

/// Cities, tags, reminders, the countdown and the sessions it recorded.
class Store extends ChangeNotifier {
  Store(this.prefs, {DateTime? now}) : _checked = now ?? DateTime.now() {
    load();
  }

  void load() {
    _focus = const FocusState();
    log = [];
    reminders = [];
    cities = [
      for (final c in prefs.getStringList('cities') ?? const <String>[])
        ?City.parse(c),
    ];
    tags = [...?prefs.getStringList('tags')];
    try {
      final f = prefs.getString('focus');
      if (f != null) _focus = FocusState.fromJson(jsonDecode(f));
      log = [
        for (final s in jsonDecode(prefs.getString('log') ?? '[]') as List)
          Session.fromJson(s),
      ];
      reminders = [
        for (final r
            in jsonDecode(prefs.getString('reminders') ?? '[]') as List)
          Reminder.fromJson(r),
      ];
    } catch (e) {
      debugPrint('Could not read what was saved: $e');
    }
  }

  final SharedPreferences prefs;

  /// Old sessions are dropped beyond this many.
  static const logLimit = 1000;

  late List<City> cities;
  late List<String> tags;
  List<Session> log = [];
  FocusState _focus = const FocusState();

  late List<Reminder> reminders;
  DateTime _checked;

  FocusState get focus => _focus;

  set focus(FocusState f) {
    _focus = f;
    prefs.setString('focus', jsonEncode(f.toJson()));
    notifyListeners();
  }

  void addCity(City c) {
    if (cities.contains(c)) return;
    cities = [...cities, c];
    _saveCities();
  }

  void removeCity(City c) {
    cities = [...cities]..remove(c);
    _saveCities();
  }

  void _saveCities() {
    prefs.setStringList('cities', [for (final c in cities) '$c']);
    notifyListeners();
  }

  /// Adds a tag, or picks the one already there, and selects it.
  void addTag(String name) {
    final tag = name.trim();
    if (tag.isEmpty) return;
    if (!tags.contains(tag)) {
      tags = [...tags, tag];
      prefs.setStringList('tags', tags);
    }
    focus = focus.tagged(tag);
  }

  void removeTag(String tag) {
    tags = [...tags]..remove(tag);
    prefs.setStringList('tags', tags);
    focus = focus.tag == tag ? focus.tagged(null) : focus;
  }

  /// Adds [r], or replaces the one with its id.
  void saveReminder(Reminder r) {
    reminders = [...reminders.where((o) => o.id != r.id), r]
      ..sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute));
    _saveReminders();
  }

  void removeReminder(Reminder r) {
    reminders = [...reminders.where((o) => o.id != r.id)];
    _saveReminders();
  }

  int get nextReminderId =>
      reminders.fold(0, (top, r) => r.id > top ? r.id : top) + 1;

  void _saveReminders() {
    prefs.setString(
      'reminders',
      jsonEncode([for (final r in reminders) r.toJson()]),
    );
    notifyListeners();
  }

  /// The reminders that came due since the last look. One-offs whose time has
  /// passed are switched off.
  List<Reminder> dueReminders(DateTime now) {
    final since = _checked;
    _checked = now;
    final due = <Reminder>[];
    for (final r in [...reminders]) {
      if (!r.on) continue;
      final next = r.nextAfter(since);
      final rang = next != null && !next.isAfter(now);
      // A repeating one missed by more than a minute is left unsaid.
      if (rang && now.difference(next) < const Duration(minutes: 1)) due.add(r);
      if (r.days.isEmpty && (r.at == null || !r.at!.isAfter(now))) {
        saveReminder(r.turned(false, now));
      }
    }
    return due;
  }

  /// Minutes recorded on the day of [now] with [tag]; null means untagged.
  int minutesToday(DateTime now, String? tag) => log
      .where(
        (s) =>
            s.tag == tag &&
            s.at.year == now.year &&
            s.at.month == now.month &&
            s.at.day == now.day,
      )
      .fold(0, (sum, s) => sum + s.minutes);

  /// Ends a countdown that has run out. Returns what to tell the person, or
  /// null if nothing ended.
  String? tick(DateTime now) {
    final f = focus;
    if (!f.finished(now)) return null;
    final session = f.session();
    if (session != null) {
      log = [...log, session];
      if (log.length > logLimit) log = log.sublist(log.length - logLimit);
      prefs.setString('log', jsonEncode([for (final s in log) s.toJson()]));
    }
    final next = f.next(completed: true);
    focus = next;
    if (f.mode == FocusMode.timer) return 'Time is up.';
    return switch (next.phase) {
      Phase.focus => 'Break over. Back to focus.',
      Phase.shortBreak => 'Focus done. Take a short break.',
      Phase.longBreak => 'Focus done. Take a long break.',
    };
  }
}
