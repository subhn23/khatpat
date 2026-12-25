import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('khatpat/native');

Future<T?> _call<T>(String method, [Object? args]) async {
  try {
    return await _channel.invokeMethod<T>(method, args);
  } catch (e) {
    debugPrint('$method failed: $e');
    return null;
  }
}

void start() {}

Future<void> schedule(List<Map<String, Object?>> alarms) =>
    _call('schedule', alarms);

Future<bool> notify() async => await _call<bool>('notify') ?? true;

/// The system rings, from what was scheduled.
void ring(String text) {}

Future<void> noise(String? kind) => _call('noise', kind);

Future<bool> save(String name, String text) async =>
    await _call<bool>('save', {'name': name, 'text': text}) ?? false;

Future<String?> open() => _call<String>('open');

/// Only the web version links out.
void openLink(String url) {}

/// The app already fills the screen.
const canFullScreen = false;
final ValueListenable<bool> fullScreen = ValueNotifier(false);
void toggleFullScreen() {}
