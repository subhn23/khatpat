import 'package:timezone/data/latest_10y.dart' as data;
import 'package:timezone/timezone.dart' as tz;

/// A place with a clock: what to call it and its IANA time zone.
class City {
  const City(this.name, this.zone);
  final String name;
  final String zone;

  static City? parse(String s) {
    final i = s.indexOf('|');
    if (i < 0) return null;
    final city = City(s.substring(0, i), s.substring(i + 1));
    return _zones().containsKey(city.zone) ? city : null;
  }

  @override
  String toString() => '$name|$zone';

  @override
  bool operator ==(Object other) =>
      other is City && other.name == name && other.zone == zone;

  @override
  int get hashCode => Object.hash(name, zone);
}

/// Cities people look for that the time zone list does not name.
const _extra = [
  City('Mumbai', 'Asia/Kolkata'),
  City('Delhi', 'Asia/Kolkata'),
  City('Bengaluru', 'Asia/Kolkata'),
  City('Chennai', 'Asia/Kolkata'),
  City('Hyderabad', 'Asia/Kolkata'),
  City('Pune', 'Asia/Kolkata'),
  City('Bhubaneswar', 'Asia/Kolkata'),
  City('Raipur', 'Asia/Kolkata'),
  City('Beijing', 'Asia/Shanghai'),
  City('Abu Dhabi', 'Asia/Dubai'),
  City('San Francisco', 'America/Los_Angeles'),
  City('Washington', 'America/New_York'),
  City('Boston', 'America/New_York'),
];

bool _ready = false;

Map<String, tz.Location> _zones() {
  if (!_ready) {
    data.initializeTimeZones();
    _ready = true;
  }
  return tz.timeZoneDatabase.locations;
}

/// Cities whose name starts with, or else contains, [query].
List<City> searchCities(String query, {int limit = 20}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final all = [
    ..._extra,
    for (final id in _zones().keys)
      if (id.contains('/') && !id.startsWith('Etc/'))
        City(id.split('/').last.replaceAll('_', ' '), id),
  ];
  int rank(City c) => c.name.toLowerCase().startsWith(q) ? 0 : 1;
  final found = all.where((c) => c.name.toLowerCase().contains(q)).toList()
    ..sort((a, b) {
      final r = rank(a) - rank(b);
      return r != 0 ? r : a.name.compareTo(b.name);
    });
  return found.take(limit).toList();
}

/// The wall clock in [city] at [now], and how it compares with here.
({DateTime time, String day, String ahead}) timeIn(City city, DateTime now) {
  final there = tz.TZDateTime.from(now, _zones()[city.zone]!);
  final days = DateTime.utc(
    there.year,
    there.month,
    there.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  final diff = there.timeZoneOffset - now.timeZoneOffset;
  final m = diff.inMinutes.abs();
  return (
    time: there,
    day: days == 0 ? 'Today' : (days > 0 ? 'Tomorrow' : 'Yesterday'),
    ahead: m == 0
        ? 'same time'
        : '${m ~/ 60}h${m % 60 == 0 ? '' : ' ${m % 60}m'} '
              '${diff.isNegative ? 'behind' : 'ahead'}',
  );
}
