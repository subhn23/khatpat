import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

/// visilearn's retro, soft-brutalist colours: paper, thick warm-grey outlines,
/// hard shadows and muted pastels.
class Palette {
  const Palette._({
    required this.paper,
    required this.card,
    required this.card2,
    required this.ink,
    required this.inkSoft,
    required this.stroke,
    required this.shadow,
    required this.grid,
    required this.onSwatch,
    required this.swatches,
    required this.brightness,
  });

  static const light = Palette._(
    brightness: Brightness.light,
    paper: Color(0xFFEFE7D6),
    card: Color(0xFFF8F2E5),
    card2: Color(0xFFE8DFCB),
    ink: Color(0xFF4A4239),
    inkSoft: Color(0xFF7D7366),
    stroke: Color(0xFF5C5249),
    shadow: Color(0xFF5C5249),
    grid: Color(0xFFDDD2BC),
    onSwatch: Color(0xFF3F3831),
    swatches: {
      Swatch.mustard: Color(0xFFE3C27A),
      Swatch.mint: Color(0xFFA9CDB3),
      Swatch.lilac: Color(0xFFC6B7DC),
      Swatch.peach: Color(0xFFE9B79C),
      Swatch.sky: Color(0xFFA9C4D8),
      Swatch.rose: Color(0xFFE2ADB5),
    },
  );

  static const dark = Palette._(
    brightness: Brightness.dark,
    paper: Color(0xFF25221E),
    card: Color(0xFF2F2B26),
    card2: Color(0xFF3A352F),
    ink: Color(0xFFE0D6C4),
    inkSoft: Color(0xFFA69C8D),
    stroke: Color(0xFF8A8071),
    shadow: Color(0xFF12100E),
    grid: Color(0xFF34302A),
    onSwatch: Color(0xFF1F1C18),
    swatches: {
      Swatch.mustard: Color(0xFFB99A55),
      Swatch.mint: Color(0xFF73A283),
      Swatch.lilac: Color(0xFF9283B3),
      Swatch.peach: Color(0xFFBB8A6F),
      Swatch.sky: Color(0xFF7397B1),
      Swatch.rose: Color(0xFFB4818A),
    },
  );

  final Brightness brightness;
  final Color paper, card, card2, ink, inkSoft, stroke, shadow, grid, onSwatch;
  final Map<Swatch, Color> swatches;

  Color face(Swatch s) => swatches[s] ?? card;
  Color digits(Swatch s) => s == Swatch.cream ? ink : onSwatch;

  /// The same colours for sutra_ui's widgets.
  SuColors get su => SuColors(
    background: paper,
    layer: card,
    layerRaised: card2,
    border: stroke,
    borderStrong: stroke,
    text: ink,
    textSubtle: inkSoft,
    accent: ink,
    onAccent: paper,
    accentText: ink,
    focus: ink,
    secondary: stroke,
    onSecondary: paper,
    positive: ink,
    notice: ink,
    negative: ink,
  );

  /// visilearn's "brut" box: thick outline and a hard shadow.
  BoxDecoration brut({Color? color, double radius = 12, double depth = 4}) =>
      BoxDecoration(
        color: color ?? card,
        border: Border.all(color: stroke, width: 2),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: shadow, offset: Offset(depth, depth))],
      );
}

/// Flip card colours. [cream] is the plain card colour.
enum Swatch { cream, mustard, mint, lilac, peach, sky, rose }
