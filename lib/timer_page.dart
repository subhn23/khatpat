import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'brut.dart';
import 'focus.dart';
import 'palette.dart';
import 'store.dart';
import 'type.dart';

String phaseName(FocusState f) => f.mode == FocusMode.timer
    ? 'Timer'
    : switch (f.phase) {
        Phase.focus => 'Focus',
        Phase.shortBreak => 'Short break',
        Phase.longBreak => 'Long break',
      };

class TimerPage extends StatefulWidget {
  const TimerPage({
    super.key,
    required this.palette,
    required this.store,
    required this.now,
    required this.onNewTag,
  });

  final VoidCallback onNewTag;
  final Palette palette;
  final Store store;
  final DateTime Function() now;

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  Palette get p => widget.palette;
  Store get store => widget.store;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < 520) {
        return SingleChildScrollView(
          padding: const EdgeInsets.only(right: 4, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _countdown(),
              const SizedBox(height: SuSpace.s5),
              _options(),
            ],
          ),
        );
      }
      return Row(
        children: [
          Expanded(
            child: Center(child: SingleChildScrollView(child: _countdown())),
          ),
          const SizedBox(width: SuSpace.s5),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(right: 4, bottom: 4),
              child: _options(),
            ),
          ),
        ],
      );
    },
  );

  Widget _countdown() {
    final f = store.focus;
    final now = widget.now();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SuSegmented<FocusMode>(
          options: const {
            FocusMode.timer: 'Timer',
            FocusMode.pomodoro: 'Pomodoro',
          },
          value: f.mode,
          onChanged: (m) {
            if (m != f.mode) store.focus = f.edit(mode: m);
          },
        ),
        const SizedBox(height: SuSpace.s3),
        Text(
          f.mode == FocusMode.timer
              ? phaseName(f)
              : '${phaseName(f)}  ·  ${f.done} done',
          style: SuType.subtle(p.su),
        ),
        SizedBox(
          height: 112,
          child: FittedBox(
            child: Text(
              countdown(f.remaining(now)),
              key: const ValueKey('countdown'),
              style: clockType(100, p.ink),
            ),
          ),
        ),
        const SizedBox(height: SuSpace.s3),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: SuSpace.s3,
          runSpacing: SuSpace.s3,
          children: [
            SuButton(
              label: f.running ? 'Pause' : (f.idle ? 'Start' : 'Resume'),
              icon: f.running ? LucideIcons.pause : LucideIcons.play,
              onPressed: () => store.focus = f.running
                  ? f.pause(widget.now())
                  : f.start(widget.now()),
            ),
            SuButton(
              label: 'Reset',
              kind: SuButtonKind.tertiary,
              onPressed: f.idle ? null : () => store.focus = f.reset(),
            ),
            if (f.mode == FocusMode.pomodoro)
              SuButton(
                label: 'Skip',
                kind: SuButtonKind.ghost,
                onPressed: () => store.focus = f.next(completed: false),
              ),
          ],
        ),
      ],
    );
  }

  Widget _options() {
    final f = store.focus;
    final now = widget.now();
    final untagged = store.minutesToday(now, null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (f.mode == FocusMode.timer) ...[
          _stepper('Minutes', f.timerMinutes, (v) => f.edit(timerMinutes: v)),
          const SizedBox(height: SuSpace.s2),
          Wrap(
            spacing: SuSpace.s3,
            runSpacing: SuSpace.s3,
            children: [
              for (final m in const [1, 5, 10, 30, 60])
                BrutChip(
                  palette: p,
                  label: '$m min',
                  selected: f.timerMinutes == m,
                  onTap: () => store.focus = f.edit(timerMinutes: m),
                ),
            ],
          ),
        ] else ...[
          _stepper('Focus', f.focusMinutes, (v) => f.edit(focusMinutes: v)),
          _stepper(
            'Short break',
            f.shortMinutes,
            (v) => f.edit(shortMinutes: v),
          ),
          _stepper('Long break', f.longMinutes, (v) => f.edit(longMinutes: v)),
        ],
        const SizedBox(height: SuSpace.s5),
        Text('Tag', style: monoTitle(p)),
        const SizedBox(height: SuSpace.s2),
        Wrap(
          spacing: SuSpace.s3,
          runSpacing: SuSpace.s3,
          children: [
            for (final t in store.tags)
              BrutChip(
                palette: p,
                label: _withTotal(t, store.minutesToday(now, t)),
                selected: f.tag == t,
                onTap: () => store.focus = f.tagged(f.tag == t ? null : t),
              ),
            BrutChip(palette: p, label: '+ New tag', onTap: widget.onNewTag),
          ],
        ),
        if (f.tag != null) ...[
          const SizedBox(height: SuSpace.s2),
          Align(
            alignment: Alignment.centerLeft,
            child: SuButton(
              label: 'Delete tag "${f.tag}"',
              kind: SuButtonKind.ghost,
              onPressed: () => store.removeTag(f.tag!),
            ),
          ),
        ],
        if (untagged > 0) ...[
          const SizedBox(height: SuSpace.s3),
          Text(
            'Today without a tag: $untagged min',
            style: SuType.subtle(p.su),
          ),
        ],
      ],
    );
  }

  String _withTotal(String tag, int minutes) =>
      minutes == 0 ? tag : '$tag  $minutes min';

  Widget _stepper(String label, int value, FocusState Function(int) set) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        SuIconButton(
          icon: LucideIcons.minus,
          semanticLabel: 'Less $label',
          onPressed: () => store.focus = set(value - 1),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: clockType(22, p.ink, weight: 600),
          ),
        ),
        SuIconButton(
          icon: LucideIcons.plus,
          semanticLabel: 'More $label',
          onPressed: () => store.focus = set(value + 1),
        ),
      ],
    );
  }
}

/// Typing a new tag, or the name of one to pick.
class AddTag extends StatefulWidget {
  const AddTag({
    super.key,
    required this.palette,
    required this.store,
    required this.onClose,
  });

  final Palette palette;
  final Store store;
  final VoidCallback onClose;

  @override
  State<AddTag> createState() => _AddTagState();
}

class _AddTagState extends State<AddTag> {
  String _name = '';

  void _add() {
    widget.store.addTag(_name);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) => TypingWindow(
    palette: widget.palette,
    onClose: widget.onClose,
    field: SuTextField(
      hint: 'New tag',
      autofocus: true,
      textInputAction: TextInputAction.done,
      onChanged: (v) => _name = v,
      onSubmitted: (_) => _add(),
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: SuSpace.s2, bottom: 2),
      child: Align(
        alignment: Alignment.centerLeft,
        child: BrutChip(palette: widget.palette, label: 'Add tag', onTap: _add),
      ),
    ),
  );
}
