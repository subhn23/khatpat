import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'brut.dart';
import 'native.dart';
import 'palette.dart';
import 'reminder.dart';
import 'store.dart';
import 'time.dart';
import 'type.dart';

String _clock(int hour, int minute, bool hour24) {
  final (h, half) = hours(DateTime(2000, 1, 1, hour), hour24: hour24);
  return '$h:${two(minute)}${half == null ? '' : ' $half'}';
}

class ReminderPage extends StatefulWidget {
  const ReminderPage({
    super.key,
    required this.palette,
    required this.store,
    required this.now,
    required this.hour24,
    required this.onEdit,
  });

  final Palette palette;
  final Store store;
  final DateTime Function() now;
  final bool hour24;

  /// Opens the editor; null adds a new one.
  final ValueChanged<Reminder?> onEdit;

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  bool _allowed = true;

  @override
  void initState() {
    super.initState();
    allowNotifications().then((ok) {
      if (mounted) setState(() => _allowed = ok);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final reminders = widget.store.reminders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Reminders', style: monoTitle(p))),
            SuButton(
              label: 'Add reminder',
              icon: LucideIcons.plus,
              onPressed: () => widget.onEdit(null),
            ),
          ],
        ),
        if (kIsWeb || !_allowed)
          Padding(
            padding: const EdgeInsets.only(top: SuSpace.s2),
            child: Text(
              kIsWeb
                  ? 'Reminders ring only while this page is open. Allow '
                        'notifications to see them when it is out of sight.'
                  : 'Notifications are off, so nothing will ring while '
                        'Khatpat is closed. Turn them on in the phone\'s '
                        'settings.',
              style: SuType.subtle(p.su),
            ),
          ),
        const SizedBox(height: SuSpace.s4),
        Expanded(
          child: reminders.isEmpty
              ? Center(
                  child: Text('No reminders yet.', style: SuType.subtle(p.su)),
                )
              : ListView(
                  padding: const EdgeInsets.only(right: 6, bottom: 6),
                  children: [for (final r in reminders) _card(r)],
                ),
        ),
      ],
    );
  }

  Widget _card(Reminder r) {
    final p = widget.palette;
    final time = _clock(r.hour, r.minute, widget.hour24);
    return Padding(
      padding: const EdgeInsets.only(bottom: SuSpace.s3),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: p.brut(color: r.on ? p.card : p.card2),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onEdit(r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(time, style: clockType(32, r.on ? p.ink : p.inkSoft)),
                    Text(
                      [
                        if (r.label.isNotEmpty) r.label,
                        r.repeats,
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SuType.subtle(p.su),
                    ),
                  ],
                ),
              ),
            ),
            BrutChip(
              palette: p,
              label: r.on ? 'On' : 'Off',
              selected: r.on,
              onTap: () =>
                  widget.store.saveReminder(r.turned(!r.on, widget.now())),
            ),
            SuIconButton(
              icon: LucideIcons.trash2,
              semanticLabel: 'Delete $time',
              onPressed: () => widget.store.removeReminder(r),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sets a reminder's time, days and name.
class EditReminder extends StatefulWidget {
  const EditReminder({
    super.key,
    required this.palette,
    required this.store,
    required this.reminder,
    required this.now,
    required this.hour24,
    required this.onClose,
  });

  final Palette palette;
  final Store store;
  final Reminder? reminder;
  final DateTime Function() now;
  final bool hour24;
  final VoidCallback onClose;

  @override
  State<EditReminder> createState() => _EditReminderState();
}

class _EditReminderState extends State<EditReminder> {
  late final _label = TextEditingController(text: widget.reminder?.label);
  late final Set<int> _days = {...?widget.reminder?.days};

  /// Minutes past midnight.
  late int _time = widget.reminder == null
      ? (widget.now().hour + 1) % 24 * 60
      : widget.reminder!.hour * 60 + widget.reminder!.minute;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _save() {
    final r = Reminder(
      id: widget.reminder?.id ?? widget.store.nextReminderId,
      hour: _time ~/ 60,
      minute: _time % 60,
      days: _days,
      label: _label.text.trim(),
    );
    widget.store.saveReminder(r.turned(true, widget.now()));
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    Widget step(String label, int minutes) => BrutChip(
      palette: p,
      label: label,
      onTap: () => setState(() => _time = (_time + minutes) % 1440),
    );
    return TypingWindow(
      palette: p,
      onClose: widget.onClose,
      field: SuTextField(controller: _label, hint: 'Name (optional)'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: SuSpace.s2, right: 3, bottom: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              _clock(_time ~/ 60, _time % 60, widget.hour24),
              key: const ValueKey('reminder-time'),
              style: clockType(48, p.ink),
            ),
            const SizedBox(height: SuSpace.s2),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: SuSpace.s2,
              runSpacing: SuSpace.s2,
              children: [
                step('−1 h', -60),
                step('+1 h', 60),
                step('−10 m', -10),
                step('+10 m', 10),
                step('−1 m', -1),
                step('+1 m', 1),
              ],
            ),
            const SizedBox(height: SuSpace.s4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: SuSpace.s2,
              runSpacing: SuSpace.s2,
              children: [
                for (var d = 1; d <= 7; d++)
                  BrutChip(
                    palette: p,
                    label: dayNames[d - 1],
                    selected: _days.contains(d),
                    onTap: () => setState(
                      () => _days.contains(d) ? _days.remove(d) : _days.add(d),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: SuSpace.s2),
            Text(
              _days.isEmpty ? 'No day chosen: rings once.' : 'Repeats weekly.',
              style: SuType.caption(p.su),
            ),
            const SizedBox(height: SuSpace.s3),
            SuButton(label: 'Save', icon: LucideIcons.check, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
