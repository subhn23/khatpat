// Regenerates the launcher icons: flutter test tool/make_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Also `ic_launcher_background` in res/values/colors.xml.
const amber = Color(0xFFC97B00);
const white = Color(0xFFFFFFFF);

/// A flip card as three plates, the cuts dipping like a falling flap. Drawn on
/// a 1024 square.
Path mark() {
  Path cut(double y) => Path()
    ..moveTo(200, y)
    ..cubicTo(334, y + 4, 424, y + 28, 512, y + 82)
    ..cubicTo(600, y + 28, 690, y + 4, 824, y)
    ..lineTo(824, y + 52)
    ..cubicTo(690, y + 56, 600, y + 80, 512, y + 134)
    ..cubicTo(424, y + 80, 334, y + 56, 200, y + 52)
    ..close();
  var path = Path()
    ..addRRect(RRect.fromLTRBR(234, 210, 790, 828, const Radius.circular(110)));
  for (final y in [344.0, 548.0]) {
    path = Path.combine(PathOperation.difference, path, cut(y));
  }
  return path;
}

void paintMark(Canvas canvas, double height) {
  final path = mark();
  final bounds = path.getBounds();
  canvas
    ..save()
    ..translate(512, 512)
    ..scale(height / bounds.height)
    ..translate(-bounds.center.dx, -bounds.center.dy)
    ..drawPath(path, Paint()..color = white)
    ..restore();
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
        await png(
          '$dir/ic_launcher_foreground.png',
          (108 * value).round(),
          (c) => paintMark(c, 440),
        );
      }
      // The web app: a rounded square, and full-bleed ones to be masked.
      void tile(Canvas c) {
        c.drawRRect(
          RRect.fromLTRBR(32, 32, 992, 992, const Radius.circular(215)),
          Paint()..color = amber,
        );
        paintMark(c, 620);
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
      final preview = Platform.environment['ICON_PREVIEW'];
      if (preview != null) {
        await png(preview, 512, (c) {
          c.drawRRect(
            RRect.fromLTRBR(100, 100, 924, 924, const Radius.circular(185)),
            Paint()..color = amber,
          );
          paintMark(c, 540);
        });
      }
    });
  });
}
