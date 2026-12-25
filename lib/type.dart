import 'package:flutter/widgets.dart';

/// The clock face's type: Oswald (SIL Open Font License), a narrow bold sans
/// close to the numerals on split-flap boards.
TextStyle clockType(double size, Color color, {double weight = 700}) =>
    TextStyle(
      fontFamily: 'Oswald',
      // Oswald is a variable font: the axis picks the weight.
      fontVariations: [FontVariation('wght', weight)],
      fontSize: size,
      height: 1,
      leadingDistribution: TextLeadingDistribution.even,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color,
      decoration: TextDecoration.none,
    );
