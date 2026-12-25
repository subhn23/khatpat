// Regenerates the launcher and web icons: flutter test tool/make_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Also `ic_launcher_background` in res/values/colors.xml.
const amber = Color(0xFFC97B00);
const white = Color(0xFFFFFFFF);
const ink = Color(0xFF3F372F);

/// A flip card showing 12, with its split line and a hinge at each side, drawn
/// about the middle of a 1024 square. The card is 640 tall; [height] scales it.
///
/// With [mono] the digits and split are holes, for themed icons, which keep
/// only the shape.
void paintMark(Canvas c, double height, {bool mono = false}) {
  const card = Rect.fromLTRB(222, 192, 802, 832);
  const middle = Offset(512, 512);
  final hole = Paint()..blendMode = BlendMode.dstOut;
  c
    ..save()
    ..translate(middle.dx, middle.dy)
    ..scale(height / card.height)
    ..translate(-middle.dx, -middle.dy);
  if (mono) c.saveLayer(null, Paint());
  c.drawRRect(
    RRect.fromRectAndRadius(card, const Radius.circular(60)),
    Paint()..color = white,
  );
  final digits = TextPainter(
    text: TextSpan(
      text: '12',
      style: TextStyle(
        fontFamily: 'Oswald',
        fontSize: 430,
        height: 1,
        color: mono ? null : ink,
        foreground: mono ? hole : null,
        fontVariations: const [FontVariation('wght', 700)],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  // Oswald's digits sit high in their line; bring them to the middle.
  digits.paint(c, middle - Offset(digits.width / 2, digits.height / 2 - 43));
  c.drawRect(
    Rect.fromLTRB(card.left, 503, card.right, 521),
    mono ? hole : (Paint()..color = amber),
  );
  for (final x in [card.left, card.right]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, 512), width: 34, height: 100),
        const Radius.circular(17),
      ),
      Paint()..color = mono ? white : ink,
    );
  }
  if (mono) c.restore();
  c.restore();
}

Future<void> png(String path, int size, void Function(Canvas) draw) async {
  final rec = ui.PictureRecorder();
  draw(Canvas(rec)..scale(size / 1024));
  final image = await rec.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('write icons', (t) async {
    await t.runAsync(() async {
      final font = File('assets/fonts/Oswald.ttf').readAsBytesSync();
      await (FontLoader(
        'Oswald',
      )..addFont(Future.value(ByteData.sublistView(font)))).load();

      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final MapEntry(:key, :value) in densities.entries) {
        final dir = 'android/app/src/main/res/mipmap-$key';
        // Android 7 and older draw this as it is.
        await png('$dir/ic_launcher.png', (48 * value).round(), (c) {
          c.drawCircle(
            const Offset(512, 512),
            1024 * .46,
            Paint()..color = amber,
          );
          paintMark(c, 540);
        });
        // Android 8+: the launcher masks the background itself. The mark stays
        // inside the 66/108 safe circle.
        final size = (108 * value).round();
        await png(
          '$dir/ic_launcher_foreground.png',
          size,
          (c) => paintMark(c, 440),
        );
        await png(
          '$dir/ic_launcher_monochrome.png',
          size,
          (c) => paintMark(c, 440, mono: true),
        );
      }

      // The web app: a rounded square, and full-bleed ones to be masked.
      void tile(Canvas c) {
        c.drawRRect(
          RRect.fromLTRBR(32, 32, 992, 992, const Radius.circular(215)),
          Paint()..color = amber,
        );
        paintMark(c, 640);
      }

      await png('web/favicon.png', 48, tile);
      for (final s in [192, 512]) {
        await png('web/icons/Icon-$s.png', s, tile);
        await png('web/icons/Icon-maskable-$s.png', s, (c) {
          c.drawRect(
            const Rect.fromLTWH(0, 0, 1024, 1024),
            Paint()..color = amber,
          );
          paintMark(c, 520);
        });
      }
    });
  });
}
