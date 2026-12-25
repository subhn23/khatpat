import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'brut.dart';
import 'flip_card.dart';
import 'focus.dart';
import 'native.dart';
import 'palette.dart';
import 'reminder.dart';
import 'reminder_page.dart';
import 'settings.dart';
import 'settings_panel.dart';
import 'sounds.dart';
import 'store.dart';
import 'time.dart';
import 'timer_page.dart';
import 'type.dart';
import 'world_page.dart';

/// The pages, and the windows that open over them.
enum AppPage { clock, world, timer, reminders }

enum _Window { settings, city, tag, reminder, sounds }

class ClockScreen extends StatefulWidget {
  const ClockScreen({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.store,
    required this.onRestored,
    this.now = DateTime.now,
  });

  final Settings settings;
  final ValueChanged<Settings> onChanged;
  final Store store;
  final VoidCallback onRestored;
  final DateTime Function() now;

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen> with WidgetsBindingObserver {
  late DateTime _time = widget.now();
  Timer? _timer;
  AppPage _page = AppPage.clock;
  _Window? _window;
  String? _notice;
  Reminder? _editing;

  /// The noise playing, if any.
  String? _noise;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.store.addListener(_changed);
    fullScreen.addListener(_redraw);
    _check();
    scheduleAlarms(widget.store);
    _wait();
  }

  /// Ticks just after each new second, so the clock never drifts.
  void _wait() {
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: 1000 - widget.now().millisecond),
      _tick,
    );
  }

  void _redraw() => setState(() {});

  void _changed() {
    scheduleAlarms(widget.store);
    setState(() {});
  }

  void _play(String? kind) {
    playNoise(kind);
    setState(() => _noise = kind);
  }

  void _edit(Reminder? r) => setState(() {
    _editing = r;
    _window = _Window.reminder;
  });

  void _tick() {
    _check();
    setState(() => _time = widget.now());
    _wait();
  }

  /// Says what has just ended or come due. The system does the ringing.
  void _check() {
    final now = widget.now();
    final ended = widget.store.tick(now);
    final due = widget.store.dueReminders(now);
    if (ended == null && due.isEmpty) return;
    _notice = [
      ?ended,
      for (final r in due) r.label.isEmpty ? 'Reminder' : r.label,
    ].join('\n');
    ring(_notice!);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
    } else if (!kIsWeb) {
      // A browser tab out of focus is often still in sight, and must go on
      // ticking to ring.
      _timer?.cancel();
      // Noise plays only while the app is in front.
      if (state == AppLifecycleState.paused && _noise != null) _play(null);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.removeListener(_changed);
    fullScreen.removeListener(_redraw);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SuTheme.of(context).background == Palette.dark.paper
        ? Palette.dark
        : Palette.light;
    final s = widget.settings;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    void close() => setState(() => _window = null);
    return PopScope(
      // Back closes a window, then returns to the clock, then leaves.
      canPop: _window == null && _page == AppPage.clock,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        setState(() {
          if (_window != null) {
            _window = null;
          } else {
            _page = AppPage.clock;
          }
        });
      },
      child: CustomPaint(
        painter: _GridPaper(p),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: keyboard),
            child: Stack(
              children: [
                Positioned.fill(child: _withNav(p, s)),
                if (_window == _Window.settings)
                  Positioned.fill(
                    child: SettingsPanel(
                      palette: p,
                      settings: s,
                      onChanged: widget.onChanged,
                      store: widget.store,
                      onRestored: widget.onRestored,
                      onClose: close,
                    ),
                  ),
                if (_window == _Window.city)
                  Positioned.fill(
                    child: AddCity(
                      palette: p,
                      store: widget.store,
                      onClose: close,
                    ),
                  ),
                if (_window == _Window.tag)
                  Positioned.fill(
                    child: AddTag(
                      palette: p,
                      store: widget.store,
                      onClose: close,
                    ),
                  ),
                if (_window == _Window.reminder)
                  Positioned.fill(
                    child: EditReminder(
                      palette: p,
                      store: widget.store,
                      reminder: _editing,
                      now: widget.now,
                      hour24: s.hour24,
                      onClose: close,
                    ),
                  ),
                if (_window == _Window.sounds)
                  Positioned.fill(
                    child: SoundsPanel(
                      palette: p,
                      playing: _noise,
                      onPlay: _play,
                      onClose: close,
                    ),
                  ),
                if (_notice != null)
                  Positioned.fill(
                    child: BrutWindow(
                      palette: p,
                      title: 'Khatpat',
                      onClose: () => setState(() => _notice = null),
                      child: Padding(
                        padding: const EdgeInsets.all(SuSpace.s5),
                        child: Text(_notice!, style: SuType.heading(p.su)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The page with its buttons beside it on a wide screen, else below it, so
  /// they never cover anything.
  Widget _withNav(Palette p, Settings s) => LayoutBuilder(
    builder: (context, box) {
      // Judged without the keyboard, which makes any screen look wide.
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final wide = box.maxWidth >= box.maxHeight + keyboard;
      Widget button(
        IconData icon,
        String label,
        AppPage? page, [
        _Window? window,
      ]) {
        final selected = page == _page;
        return Padding(
          padding: const EdgeInsets.all(SuSpace.s1),
          child: Semantics(
            selected: selected,
            child: DecoratedBox(
              decoration: p.brut(
                color: selected ? p.card2 : p.card,
                radius: 8,
                depth: selected ? 0 : 2,
              ),
              child: SuIconButton(
                icon: icon,
                semanticLabel: label,
                onPressed: () => setState(() {
                  if (page == null) {
                    _window = window;
                  } else {
                    _page = page;
                  }
                }),
              ),
            ),
          ),
        );
      }

      final buttons = [
        button(LucideIcons.clock, 'Clock', AppPage.clock),
        button(LucideIcons.globe, 'World clock', AppPage.world),
        button(LucideIcons.timer, 'Timer', AppPage.timer),
        button(LucideIcons.bell, 'Reminders', AppPage.reminders),
        button(LucideIcons.music, 'Sounds', null, _Window.sounds),
        button(LucideIcons.settings, 'Settings', null, _Window.settings),
        if (canFullScreen)
          Padding(
            padding: const EdgeInsets.all(SuSpace.s1),
            child: DecoratedBox(
              decoration: p.brut(radius: 8, depth: 2),
              child: SuIconButton(
                icon: fullScreen.value
                    ? LucideIcons.minimize
                    : LucideIcons.maximize,
                semanticLabel: fullScreen.value
                    ? 'Leave full screen'
                    : 'Full screen',
                onPressed: toggleFullScreen,
              ),
            ),
          ),
      ];
      final page = Padding(
        padding: const EdgeInsets.all(SuSpace.s4),
        child: switch (_page) {
          AppPage.clock => Transform.translate(
            offset: s.shift ? shiftAt(_time) : Offset.zero,
            child: _clock(p, s),
          ),
          AppPage.world => WorldPage(
            palette: p,
            store: widget.store,
            now: _time,
            hour24: s.hour24,
            onAdd: () => setState(() => _window = _Window.city),
          ),
          AppPage.timer => TimerPage(
            palette: p,
            store: widget.store,
            now: widget.now,
            onNewTag: () => setState(() => _window = _Window.tag),
          ),
          AppPage.reminders => ReminderPage(
            palette: p,
            store: widget.store,
            now: widget.now,
            hour24: s.hour24,
            onEdit: _edit,
          ),
        },
      );
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        children: [
          Expanded(child: page),
          // No room for the buttons while typing.
          if (keyboard == 0)
            Padding(
              padding: const EdgeInsets.all(SuSpace.s1),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Flex(
                  direction: wide ? Axis.vertical : Axis.horizontal,
                  mainAxisSize: MainAxisSize.min,
                  children: buttons,
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _clock(Palette p, Settings s) {
    final (hh, half) = hours(_time, hour24: s.hour24);
    return LayoutBuilder(
      builder: (context, box) {
        const gap = SuSpace.s5;
        final wide = box.maxWidth >= box.maxHeight;
        // Room kept for the date line, and for seconds under the cards.
        const header = 48.0;
        final f = widget.store.focus;
        final counting = f.idle
            ? null
            : '${phaseName(f)} ${countdown(f.remaining(widget.now()))}';
        final under = [
          ?half,
          if (s.seconds) two(_time.second),
          ?counting,
        ].join('   ');
        final footer = under.isEmpty ? 0.0 : 48.0;
        final free = box.maxHeight - header - footer - 2 * gap;
        const ratio = 1.1; // height to width
        final width = max(
          40.0,
          wide
              ? min((box.maxWidth - gap) / 2, free / ratio)
              : min(box.maxWidth, (free - gap) / 2 / ratio),
        );
        final size = Size(width, width * ratio);
        FlipCard card(String key, String value) => FlipCard(
          key: ValueKey(key),
          value: value,
          size: size,
          palette: p,
          swatch: s.swatch,
        );
        final cards = [
          card('hours', hh),
          const SizedBox.square(dimension: gap),
          card('minutes', two(_time.minute)),
        ];
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: header,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${weekday(_time)}  ·  ${date(_time)}',
                  style: clockType(26, p.ink, weight: 500),
                ),
              ),
            ),
            const SizedBox(height: gap),
            wide
                ? Row(mainAxisSize: MainAxisSize.min, children: cards)
                : Column(mainAxisSize: MainAxisSize.min, children: cards),
            const SizedBox(height: gap),
            if (footer > 0)
              SizedBox(
                height: footer,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    under,
                    key: const ValueKey('footer'),
                    style: clockType(34, p.ink, weight: 600),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// visilearn's squared paper.
class _GridPaper extends CustomPainter {
  const _GridPaper(this.palette);
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.paper);
    final line = Paint()..color = palette.grid;
    for (var x = 0.0; x < size.width; x += 24) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), line);
    }
    for (var y = 0.0; y < size.height; y += 24) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
  }

  @override
  bool shouldRepaint(_GridPaper old) => old.palette != palette;
}
