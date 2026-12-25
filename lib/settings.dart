import 'package:shared_preferences/shared_preferences.dart';

import 'palette.dart';

enum Look { auto, light, dark }

class Settings {
  const Settings({
    this.look = Look.auto,
    this.swatch = Swatch.mustard,
    this.hour24 = true,
    this.seconds = true,
    this.shift = true,
  });

  final Look look;
  final Swatch swatch;
  final bool hour24;
  final bool seconds;

  /// Move the clock a little every minute so nothing burns into the screen.
  final bool shift;

  Settings copyWith({
    Look? look,
    Swatch? swatch,
    bool? hour24,
    bool? seconds,
    bool? shift,
  }) => Settings(
    look: look ?? this.look,
    swatch: swatch ?? this.swatch,
    hour24: hour24 ?? this.hour24,
    seconds: seconds ?? this.seconds,
    shift: shift ?? this.shift,
  );

  static Settings read(SharedPreferences p) {
    const d = Settings();
    return Settings(
      look: Look.values.asNameMap()[p.getString('look')] ?? d.look,
      swatch: Swatch.values.asNameMap()[p.getString('swatch')] ?? d.swatch,
      hour24: p.getBool('hour24') ?? d.hour24,
      seconds: p.getBool('seconds') ?? d.seconds,
      shift: p.getBool('shift') ?? d.shift,
    );
  }

  Future<void> write(SharedPreferences p) async {
    await p.setString('look', look.name);
    await p.setString('swatch', swatch.name);
    await p.setBool('hour24', hour24);
    await p.setBool('seconds', seconds);
    await p.setBool('shift', shift);
  }
}
