import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'clock_screen.dart';
import 'native.dart';
import 'palette.dart';
import 'settings.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Full screen; a swipe brings the system bars back for a moment.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  start();
  runApp(KhatpatApp(prefs: await SharedPreferences.getInstance()));
}

class KhatpatApp extends StatefulWidget {
  const KhatpatApp({super.key, required this.prefs, this.now = DateTime.now});

  final SharedPreferences prefs;
  final DateTime Function() now;

  @override
  State<KhatpatApp> createState() => _KhatpatAppState();
}

class _KhatpatAppState extends State<KhatpatApp> {
  late Settings _settings = Settings.read(widget.prefs);
  late final _store = Store(widget.prefs, now: widget.now());

  /// Reads everything again after a backup has been restored.
  void _restored() {
    _store.load();
    _store.focus = _store.focus;
    setState(() => _settings = Settings.read(widget.prefs));
  }

  void _change(Settings s) {
    setState(() => _settings = s);
    s.write(widget.prefs);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = switch (_settings.look) {
      Look.auto => null,
      Look.light => Brightness.light,
      Look.dark => Brightness.dark,
    };
    return SuApp(
      title: 'Khatpat',
      brightness: brightness,
      home: Builder(
        builder: (context) {
          final dark =
              (brightness ?? MediaQuery.platformBrightnessOf(context)) ==
              Brightness.dark;
          final colors = (dark ? Palette.dark : Palette.light).su;
          return SuTheme(
            colors: colors,
            child: DefaultTextStyle(
              style: SuType.body(colors),
              child: ClockScreen(
                settings: _settings,
                onChanged: _change,
                store: _store,
                onRestored: _restored,
                now: widget.now,
              ),
            ),
          );
        },
      ),
    );
  }
}
