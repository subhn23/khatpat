import 'dart:async';
import 'dart:js_interop';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

web.AudioContext? _context;

/// Browsers allow sound only after a tap or key, so the context is made (or
/// woken) on one.
web.AudioContext _audio() {
  final c = _context ??= web.AudioContext();
  if (c.state == 'suspended') c.resume();
  return c;
}

/// Keeps the screen on, where the browser can.
Future<void> _stayAwake() async {
  if (web.document.visibilityState != 'visible') return;
  try {
    await web.window.navigator.wakeLock.request('screen').toDart;
  } catch (e) {
    debugPrint('wake lock failed: $e');
  }
}

void start() {
  final wake = ((web.Event _) => _audio()).toJS;
  web.document.addEventListener('pointerdown', wake);
  web.document.addEventListener('keydown', wake);
  // The lock is dropped when the page is hidden.
  web.document.addEventListener(
    'visibilitychange',
    ((web.Event _) {
      _stayAwake();
    }).toJS,
  );
  web.document.addEventListener(
    'fullscreenchange',
    ((web.Event _) {
      _fullScreen.value = web.document.fullscreenElement != null;
    }).toJS,
  );
  _stayAwake();
}

/// A closed page cannot ring, so there is nothing to schedule.
Future<void> schedule(List<Map<String, Object?>> alarms) async {}

Future<bool> notify() async {
  try {
    if (web.Notification.permission == 'default') {
      await web.Notification.requestPermission().toDart;
    }
    return web.Notification.permission == 'granted';
  } catch (e) {
    return false;
  }
}

/// Three beeps, and a notification if the page is out of sight.
void ring(String text) {
  try {
    final c = _audio();
    for (var i = 0; i < 3; i++) {
      final at = c.currentTime + i * 0.35;
      final gain = c.createGain()..connect(c.destination);
      gain.gain.value = 0.25;
      c.createOscillator()
        ..frequency.value = 880
        ..connect(gain)
        ..start(at)
        ..stop(at + 0.2);
    }
    if (web.document.visibilityState != 'visible' &&
        web.Notification.permission == 'granted') {
      web.Notification('Khatpat', web.NotificationOptions(body: text));
    }
  } catch (e) {
    debugPrint('ring failed: $e');
  }
}

const _rate = 44100;

/// Ten seconds of noise that joins up with itself when looped. The same sounds
/// as Noise.kt makes on Android.
Float32List _make(String kind) {
  const length = _rate * 10, fade = _rate ~/ 2;
  final random = Random();
  var b0 = 0.0, b1 = 0.0, b2 = 0.0, brown = 0.0, hiss = 0.0, drop = 0.0;
  final raw = Float32List(length + fade);
  for (var i = 0; i < raw.length; i++) {
    final white = random.nextDouble() * 2 - 1;
    final double sample;
    switch (kind) {
      case 'pink':
        b0 = 0.99765 * b0 + white * 0.0990460;
        b1 = 0.96300 * b1 + white * 0.2965164;
        b2 = 0.57000 * b2 + white * 1.0526913;
        sample = (b0 + b1 + b2 + white * 0.1848) * 0.08;
      case 'brown':
        brown = (brown + white * 0.02) / 1.02;
        sample = brown * 2.5;
      case 'rain':
        hiss += 0.35 * (white - hiss);
        if (random.nextInt(900) == 0) drop = random.nextDouble() * 0.6;
        drop *= 0.992;
        sample = hiss * 0.25 + white * drop * 0.5;
      default:
        sample = white * 0.2;
    }
    raw[i] = sample.clamp(-1.0, 1.0);
  }
  // Fade the spare tail into the start.
  for (var i = 0; i < fade; i++) {
    final t = i / fade;
    raw[i] = raw[i] * t + raw[length + i] * (1 - t);
  }
  return Float32List.sublistView(raw, 0, length);
}

web.AudioBufferSourceNode? _playing;

Future<void> noise(String? kind) async {
  _playing?.stop();
  _playing = null;
  if (kind == null) return;
  final c = _audio();
  final samples = _make(kind);
  final buffer = c.createBuffer(1, samples.length, _rate)
    ..copyToChannel(samples.toJS, 0);
  _playing = c.createBufferSource()
    ..buffer = buffer
    ..loop = true
    ..connect(c.destination)
    ..start();
}

/// Downloads [text] as a file.
Future<bool> save(String name, String text) async {
  final blob = web.Blob(
    [text.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json'),
  );
  final url = web.URL.createObjectURL(blob);
  web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..click();
  Timer(const Duration(seconds: 10), () => web.URL.revokeObjectURL(url));
  return true;
}

Future<String?> open() {
  final done = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.json,application/json';
  input.addEventListener(
    'change',
    ((web.Event _) {
      final file = input.files?.item(0);
      if (file == null || file.size > 5 * 1024 * 1024) {
        done.complete(null);
      } else {
        done.complete(file.text().toDart.then((t) => t.toDart));
      }
    }).toJS,
  );
  input.addEventListener('cancel', ((web.Event _) => done.complete(null)).toJS);
  input.click();
  return done.future;
}

void openLink(String url) => web.window.open(url, '_blank', 'noopener');

/// False on browsers without it, such as Safari on iPhone.
bool get canFullScreen => web.document.fullscreenEnabled;

final _fullScreen = ValueNotifier(false);
ValueListenable<bool> get fullScreen => _fullScreen;

void toggleFullScreen() {
  if (web.document.fullscreenElement == null) {
    web.document.documentElement!.requestFullscreen();
  } else {
    web.document.exitFullscreen();
  }
}
