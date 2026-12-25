import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'store.dart';

const _channel = MethodChannel('khatpat/native');

Future<T?> _call<T>(String method, [Object? args]) async {
  try {
    return await _channel.invokeMethod<T>(method, args);
  } catch (e) {
    debugPrint('$method failed: $e');
    return null;
  }
}

/// Everything the system should ring for, so that it can do so while the app is
/// closed.
List<Map<String, Object?>> alarms(Store store) {
  final f = store.focus;
  return [
    if (f.running)
      {
        'id': 1,
        'at': f.endsAt!.millisecondsSinceEpoch,
        'text': f.mode.name == 'timer'
            ? 'Time is up.'
            : (f.phase.name == 'focus' ? 'Focus done.' : 'Break over.'),
      },
    for (final r in store.reminders)
      if (r.on && (r.days.isNotEmpty || r.at != null))
        {
          'id': 100 + r.id,
          'at': r.days.isEmpty ? r.at!.millisecondsSinceEpoch : null,
          'hour': r.hour,
          'minute': r.minute,
          'days': r.days.toList()..sort(),
          'text': r.label.isEmpty ? 'Reminder' : r.label,
        },
  ];
}

Future<void> scheduleAlarms(Store store) => _call('schedule', alarms(store));

/// Asks to show notifications if need be; false if they are blocked.
Future<bool> allowNotifications() async => await _call<bool>('notify') ?? true;

/// Plays generated noise, or stops it if [kind] is null.
Future<void> playNoise(String? kind) => _call('noise', kind);

/// Lets the person choose where to save [text]; false if they did not.
Future<bool> saveFile(String name, String text) async =>
    await _call<bool>('save', {'name': name, 'text': text}) ?? false;

/// The contents of a file the person picks, or null.
Future<String?> openFile() => _call<String>('open');
