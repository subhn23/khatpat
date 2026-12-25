import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'backup.dart';
import 'brut.dart';
import 'native.dart';
import 'palette.dart';
import 'settings.dart';
import 'store.dart';
import 'time.dart';

/// Settings in a retro "window" over the clock.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.palette,
    required this.settings,
    required this.onChanged,
    required this.store,
    required this.onRestored,
    required this.onClose,
  });

  final Palette palette;
  final Settings settings;
  final ValueChanged<Settings> onChanged;
  final Store store;
  final VoidCallback onRestored;
  final VoidCallback onClose;

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  /// How the last backup or restore went.
  String? _said;

  Palette get palette => widget.palette;
  Settings get settings => widget.settings;
  ValueChanged<Settings> get onChanged => widget.onChanged;

  Future<void> _backUp() async {
    final now = DateTime.now();
    final ok = await saveFile(
      'khatpat-${now.year}-${two(now.month)}-${two(now.day)}.json',
      writeBackup(widget.store.prefs),
    );
    if (mounted) setState(() => _said = ok ? 'Backup saved.' : null);
  }

  Future<void> _restore() async {
    final text = await openFile();
    if (text == null) return;
    String said;
    try {
      await readBackup(widget.store.prefs, text);
      widget.onRestored();
      said = 'Restored.';
    } on FormatException {
      said = 'That file is not a Khatpat backup. Nothing was changed.';
    }
    if (mounted) setState(() => _said = said);
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = settings;
    return BrutWindow(
      palette: p,
      title: 'Settings',
      onClose: widget.onClose,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SuSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Theme', style: SuType.subtle(p.su)),
            const SizedBox(height: SuSpace.s2),
            SuSegmented<Look>(
              options: const {
                Look.auto: 'Auto',
                Look.light: 'Light',
                Look.dark: 'Dark',
              },
              value: s.look,
              onChanged: (v) => onChanged(s.copyWith(look: v)),
            ),
            const SizedBox(height: SuSpace.s4),
            Text('Card colour', style: SuType.subtle(p.su)),
            const SizedBox(height: SuSpace.s2),
            Wrap(
              spacing: SuSpace.s3,
              runSpacing: SuSpace.s3,
              children: [for (final w in Swatch.values) _dot(w)],
            ),
            const SizedBox(height: SuSpace.s4),
            SuSwitchTile(
              label: '24 hour clock',
              value: s.hour24,
              onChanged: (v) => onChanged(s.copyWith(hour24: v)),
            ),
            SuSwitchTile(
              label: 'Show seconds',
              value: s.seconds,
              onChanged: (v) => onChanged(s.copyWith(seconds: v)),
            ),
            SuSwitchTile(
              label: 'Protect screen',
              value: s.shift,
              onChanged: (v) => onChanged(s.copyWith(shift: v)),
            ),
            const SizedBox(height: SuSpace.s5),
            Text('Backup', style: SuType.subtle(p.su)),
            const SizedBox(height: SuSpace.s2),
            Wrap(
              spacing: SuSpace.s3,
              runSpacing: SuSpace.s3,
              children: [
                BrutChip(palette: p, label: 'Back up to file', onTap: _backUp),
                BrutChip(
                  palette: p,
                  label: 'Restore from file',
                  onTap: _restore,
                ),
              ],
            ),
            const SizedBox(height: SuSpace.s2),
            Text(
              _said ??
                  'Restoring replaces your settings, cities, tags, history and '
                      'reminders.',
              style: SuType.caption(p.su),
            ),
            if (kIsWeb) ...[
              const SizedBox(height: SuSpace.s5),
              Text('Author', style: SuType.subtle(p.su)),
              const SizedBox(height: SuSpace.s2),
              Text('Subhendra Satapathy', style: SuType.body(p.su)),
              const SizedBox(height: SuSpace.s2),
              Wrap(
                spacing: SuSpace.s3,
                runSpacing: SuSpace.s3,
                children: [
                  BrutChip(
                    palette: p,
                    label: 'subhendra.com',
                    onTap: () => openLink('https://subhendra.com'),
                  ),
                  BrutChip(
                    palette: p,
                    label: 'Source on GitHub',
                    onTap: () => openLink('https://github.com/subhn23/khatpat'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dot(Swatch w) {
    final chosen = w == settings.swatch;
    return Semantics(
      button: true,
      selected: chosen,
      label: w.name,
      child: GestureDetector(
        key: ValueKey(w),
        onTap: () => onChanged(settings.copyWith(swatch: w)),
        child: Container(
          width: 44,
          height: 44,
          decoration: palette.brut(
            color: palette.face(w),
            radius: 8,
            depth: chosen ? 0 : 3,
          ),
          child: chosen
              ? Icon(LucideIcons.check, color: palette.digits(w), size: 22)
              : null,
        ),
      ),
    );
  }
}
