import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'brut.dart';
import 'palette.dart';

/// The noises the phone can make, by the name the native code knows.
const noises = {
  'white': 'White noise',
  'pink': 'Pink noise',
  'brown': 'Brown noise',
  'rain': 'Rain',
};

class SoundsPanel extends StatelessWidget {
  const SoundsPanel({
    super.key,
    required this.palette,
    required this.playing,
    required this.onPlay,
    required this.onClose,
  });

  final Palette palette;
  final String? playing;
  final ValueChanged<String?> onPlay;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return BrutWindow(
      palette: p,
      title: 'Sounds',
      onClose: onClose,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SuSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: SuSpace.s3,
              runSpacing: SuSpace.s3,
              children: [
                for (final MapEntry(:key, :value) in noises.entries)
                  BrutChip(
                    palette: p,
                    label: value,
                    selected: playing == key,
                    onTap: () => onPlay(playing == key ? null : key),
                  ),
              ],
            ),
            const SizedBox(height: SuSpace.s4),
            Text(
              kIsWeb
                  ? 'Made in your browser. Plays while this page is open.'
                  : 'Made on the phone. Plays while Khatpat is in front; use '
                        'the volume keys to set how loud.',
              style: SuType.subtle(p.su),
            ),
          ],
        ),
      ),
    );
  }
}
