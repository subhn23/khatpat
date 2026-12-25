import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'focus.dart';
import 'reminder.dart';

/// What a backup holds. The running countdown is left out.
const _strings = ['look', 'swatch'];
const _bools = ['hour24', 'seconds', 'shift'];
const _lists = ['cities', 'tags'];
const _json = ['log', 'reminders'];

String writeBackup(SharedPreferences p) => jsonEncode({
  'khatpat': 1,
  for (final k in _strings) k: ?p.getString(k),
  for (final k in _bools) k: ?p.getBool(k),
  for (final k in _lists) k: ?p.getStringList(k),
  for (final k in _json)
    if (p.getString(k) case final v?) k: jsonDecode(v),
});

/// Replaces what is saved with the backup in [text]. Throws a
/// [FormatException], changing nothing, if it is not a Khatpat backup.
Future<void> readBackup(SharedPreferences p, String text) async {
  final Map<String, Object?> data;
  final strings = <String, String>{};
  final bools = <String, bool>{};
  final lists = <String, List<String>>{};
  try {
    data = jsonDecode(text) as Map<String, Object?>;
    if (data['khatpat'] != 1) throw const FormatException('Not a backup');
    for (final k in _strings) {
      if (data[k] != null) strings[k] = data[k]! as String;
    }
    for (final k in _bools) {
      if (data[k] != null) bools[k] = data[k]! as bool;
    }
    for (final k in _lists) {
      if (data[k] != null) lists[k] = List<String>.from(data[k]! as List);
    }
    for (final r in (data['reminders'] ?? const []) as List) {
      Reminder.fromJson(r);
    }
    for (final s in (data['log'] ?? const []) as List) {
      Session.fromJson(s);
    }
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Not a backup');
  }
  for (final k in [..._strings, ..._bools, ..._lists, ..._json]) {
    await p.remove(k);
  }
  for (final e in strings.entries) {
    await p.setString(e.key, e.value);
  }
  for (final e in bools.entries) {
    await p.setBool(e.key, e.value);
  }
  for (final e in lists.entries) {
    await p.setStringList(e.key, e.value);
  }
  for (final k in _json) {
    if (data[k] != null) await p.setString(k, jsonEncode(data[k]));
  }
}
