import 'platform_android.dart'
    if (dart.library.js_interop) 'platform_web.dart'
    as platform;
import 'store.dart';

export 'platform_android.dart'
    if (dart.library.js_interop) 'platform_web.dart'
    show canFullScreen, fullScreen, openLink, ring, start, toggleFullScreen;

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

Future<void> scheduleAlarms(Store store) => platform.schedule(alarms(store));

/// Asks to show notifications if need be; false if they are blocked.
Future<bool> allowNotifications() => platform.notify();

/// Plays generated noise, or stops it if [kind] is null.
Future<void> playNoise(String? kind) => platform.noise(kind);

/// Lets the person choose where to save [text]; false if they did not.
Future<bool> saveFile(String name, String text) => platform.save(name, text);

/// The contents of a file the person picks, or null.
Future<String?> openFile() => platform.open();
