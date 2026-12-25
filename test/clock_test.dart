import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khatpat/flip_card.dart';
import 'package:khatpat/main.dart';
import 'package:khatpat/palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _now = DateTime(2026, 12, 25, 15, 5, 18);

Future<SharedPreferences> _start(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(KhatpatApp(prefs: prefs, now: () => _now));
  return prefs;
}

List<String> _cards(WidgetTester tester) => [
  for (final c in tester.widgetList<FlipCard>(find.byType(FlipCard))) c.value,
];

void main() {
  setUp(() => _now = DateTime(2026, 12, 25, 15, 5, 18));

  // Phone, small phone and tablet, both ways round.
  for (final size in const [
    Size(720, 360),
    Size(360, 720),
    Size(568, 320),
    Size(320, 568),
    Size(1280, 800),
  ]) {
    testWidgets('fits $size, with settings open', (tester) async {
      await _start(tester, size);
      expect(_cards(tester), ['15', '05']);
      expect(find.text('Friday  ·  25 December 2026'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump();
      expect(find.text('24 hour clock'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the cards follow the time', (tester) async {
    await _start(tester, const Size(720, 360));
    _now = DateTime(2026, 12, 25, 16, 0, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(_cards(tester), ['16', '00']);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings change the clock and are kept', (tester) async {
    final prefs = await _start(tester, const Size(720, 360));
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pump();
    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey(Swatch.mint)));
    await tester.pump();
    await tester.ensureVisible(find.text('24 hour clock'));
    await tester.tap(find.text('24 hour clock'));
    await tester.pump(const Duration(seconds: 1));
    expect(_cards(tester), ['3', '05']);
    expect(prefs.getString('look'), 'dark');
    expect(prefs.getString('swatch'), 'mint');
    expect(prefs.getBool('hour24'), false);
  });

  for (final size in const [Size(640, 360), Size(360, 720), Size(320, 568)]) {
    testWidgets('world clock and timer fit $size', (tester) async {
      await _start(tester, size);
      await tester.tap(find.bySemanticsLabel('World clock'));
      await tester.pump();
      await tester.tap(find.text('Add city'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'tokyo');
      await tester.pump();
      await tester.tap(find.text('Tokyo'));
      await tester.pump();
      expect(find.text('Tokyo'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Timer'));
      await tester.pump();
      await tester.tap(find.text('Pomodoro'));
      await tester.pump();
      expect(find.text('25:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a timer runs on under the clock and says when it ends', (
    tester,
  ) async {
    await _start(tester, const Size(640, 360));
    await tester.tap(find.bySemanticsLabel('Timer'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Clock'));
    await tester.pump();
    expect(find.textContaining('Timer 10:00'), findsOneWidget);
    _now = _now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Time is up.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    expect(find.text('Time is up.'), findsNothing);
  });

  testWidgets('city matches show above a sideways keyboard', (tester) async {
    await _start(tester, const Size(640, 360));
    await tester.tap(find.bySemanticsLabel('World clock'));
    await tester.pump();
    await tester.tap(find.text('Add city'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 228);
    await tester.pump();
    await tester.enterText(find.byType(EditableText), 'lond');
    await tester.pump();
    expect(tester.getRect(find.text('London')).bottom, lessThan(360 - 228));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('London'));
    await tester.pump();
    expect(find.text('London'), findsOneWidget);
  });

  testWidgets('a tag is typed above a sideways keyboard', (tester) async {
    final prefs = await _start(tester, const Size(640, 360));
    await tester.tap(find.bySemanticsLabel('Timer'));
    await tester.pump();
    await tester.ensureVisible(find.text('+ New tag'));
    await tester.pump();
    await tester.tap(find.text('+ New tag'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 228);
    await tester.pump();
    await tester.enterText(find.byType(EditableText), 'Study');
    expect(tester.getRect(find.byType(EditableText)).bottom, lessThan(132));
    expect(tester.getRect(find.text('Add tag')).bottom, lessThan(132));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Add tag'));
    await tester.pump();
    expect(prefs.getStringList('tags'), ['Study']);
  });

  for (final size in const [Size(640, 360), Size(320, 568), Size(568, 320)]) {
    testWidgets('reminders, sounds and backup fit $size', (tester) async {
      final prefs = await _start(tester, size);
      await tester.tap(find.bySemanticsLabel('Reminders'));
      await tester.pump();
      await tester.tap(find.text('Add reminder'));
      await tester.pump();
      await tester.ensureVisible(find.text('Save'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('16:00'), findsOneWidget);
      expect(prefs.getString('reminders'), contains('"hour":16'));
      await tester.tap(find.bySemanticsLabel('Sounds'));
      await tester.pump();
      expect(find.text('Rain'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump();
      await tester.ensureVisible(find.text('Back up to file'));
      expect(tester.takeException(), isNull);
    });
  }
}
