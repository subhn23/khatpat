/// The countdown behind the timer and the Pomodoro. It stores the moment the
/// countdown ends rather than counting ticks, so it stays right when the app
/// is in the background or has been closed.
library;

enum FocusMode { timer, pomodoro }

enum Phase { focus, shortBreak, longBreak }

/// Focus rounds before a long break.
const roundsPerSet = 4;

/// A finished timer or focus round.
class Session {
  const Session(this.at, this.minutes, this.tag);
  final DateTime at;
  final int minutes;
  final String? tag;

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'minutes': minutes,
    'tag': tag,
  };

  static Session fromJson(Map<String, Object?> j) => Session(
    DateTime.parse(j['at']! as String),
    j['minutes']! as int,
    j['tag'] as String?,
  );
}

class FocusState {
  const FocusState({
    this.mode = FocusMode.timer,
    this.phase = Phase.focus,
    this.done = 0,
    this.endsAt,
    this.left,
    this.timerMinutes = 10,
    this.focusMinutes = 25,
    this.shortMinutes = 5,
    this.longMinutes = 15,
    this.tag,
  });

  final FocusMode mode;
  final Phase phase;

  /// Focus rounds finished.
  final int done;

  /// Set while running.
  final DateTime? endsAt;

  /// Set while paused.
  final Duration? left;

  final int timerMinutes, focusMinutes, shortMinutes, longMinutes;
  final String? tag;

  bool get running => endsAt != null;
  bool get idle => endsAt == null && left == null;

  int get minutes => mode == FocusMode.timer
      ? timerMinutes
      : switch (phase) {
          Phase.focus => focusMinutes,
          Phase.shortBreak => shortMinutes,
          Phase.longBreak => longMinutes,
        };

  Duration remaining(DateTime now) {
    if (endsAt != null) {
      final d = endsAt!.difference(now);
      return d.isNegative ? Duration.zero : d;
    }
    return left ?? Duration(minutes: minutes);
  }

  bool finished(DateTime now) => endsAt != null && !now.isBefore(endsAt!);

  FocusState start(DateTime now) =>
      running ? this : _with(endsAt: now.add(remaining(now)));

  FocusState pause(DateTime now) =>
      running ? _with(left: remaining(now)) : this;

  FocusState reset() => _with();

  /// The state after this countdown ends or is skipped, idle and ready.
  FocusState next({required bool completed}) {
    if (mode == FocusMode.timer) return reset();
    if (phase != Phase.focus) return _with(phase: Phase.focus);
    final rounds = completed ? done + 1 : done;
    return _with(
      done: rounds,
      phase: completed && rounds % roundsPerSet == 0
          ? Phase.longBreak
          : Phase.shortBreak,
    );
  }

  /// What to record when this countdown ends: breaks are not recorded.
  Session? session() => mode == FocusMode.timer || phase == Phase.focus
      ? Session(endsAt!, minutes, tag)
      : null;

  /// New lengths, mode or tag. Changing the mode or a length starts over.
  FocusState edit({
    FocusMode? mode,
    int? timerMinutes,
    int? focusMinutes,
    int? shortMinutes,
    int? longMinutes,
  }) => FocusState(
    mode: mode ?? this.mode,
    done: done,
    phase: mode == null ? phase : Phase.focus,
    timerMinutes: _clamp(timerMinutes ?? this.timerMinutes),
    focusMinutes: _clamp(focusMinutes ?? this.focusMinutes),
    shortMinutes: _clamp(shortMinutes ?? this.shortMinutes),
    longMinutes: _clamp(longMinutes ?? this.longMinutes),
    tag: tag,
  );

  FocusState tagged(String? tag) =>
      _with(endsAt: endsAt, left: left, tag: () => tag);

  static int _clamp(int m) => m.clamp(1, 600);

  FocusState _with({
    Phase? phase,
    int? done,
    DateTime? endsAt,
    Duration? left,
    String? Function()? tag,
  }) => FocusState(
    mode: mode,
    phase: phase ?? this.phase,
    done: done ?? this.done,
    endsAt: endsAt,
    left: left,
    timerMinutes: timerMinutes,
    focusMinutes: focusMinutes,
    shortMinutes: shortMinutes,
    longMinutes: longMinutes,
    tag: tag == null ? this.tag : tag(),
  );

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'phase': phase.name,
    'done': done,
    'endsAt': endsAt?.toIso8601String(),
    'left': left?.inMilliseconds,
    'timer': timerMinutes,
    'focus': focusMinutes,
    'short': shortMinutes,
    'long': longMinutes,
    'tag': tag,
  };

  static FocusState fromJson(Map<String, Object?> j) => FocusState(
    mode: FocusMode.values.byName(j['mode']! as String),
    phase: Phase.values.byName(j['phase']! as String),
    done: j['done']! as int,
    endsAt: j['endsAt'] == null ? null : DateTime.parse(j['endsAt']! as String),
    left: j['left'] == null ? null : Duration(milliseconds: j['left']! as int),
    timerMinutes: j['timer']! as int,
    focusMinutes: j['focus']! as int,
    shortMinutes: j['short']! as int,
    longMinutes: j['long']! as int,
    tag: j['tag'] as String?,
  );
}

/// "24:05", or "1:00:00" from an hour up. Rounds up, so "0:00" means done.
String countdown(Duration d) {
  final s = (d.inMilliseconds + 999) ~/ 1000;
  String two(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}'
      : '${two(s ~/ 60)}:${two(s % 60)}';
}
