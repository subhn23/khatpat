import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'palette.dart';

TextStyle monoTitle(Palette p) =>
    SuType.body(p.su)
        .copyWith(fontFamily: SuType.mono, fontWeight: FontWeight.w600);

/// A retro "window" over the page: title bar, close button and contents. A tap
/// outside closes it.
class BrutWindow extends StatelessWidget {
  const BrutWindow({
    super.key,
    required this.palette,
    required this.title,
    required this.onClose,
    required this.child,
  });

  final Palette palette;
  final String title;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(color: p.shadow.withValues(alpha: 0.35)),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(SuSpace.s3),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: DecoratedBox(
                decoration: p.brut(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(title, style: monoTitle(p))),
                          SuIconButton(
                            icon: LucideIcons.x,
                            semanticLabel: 'Close',
                            onPressed: onClose,
                          ),
                        ],
                      ),
                    ),
                    ColoredBox(
                      color: p.stroke,
                      child: const SizedBox(height: 2),
                    ),
                    Flexible(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A tappable brutalist chip.
class BrutChip extends StatelessWidget {
  const BrutChip({
    super.key,
    required this.palette,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final Palette palette;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: p.brut(
            color: selected ? p.ink : p.card,
            radius: 8,
            depth: selected ? 0 : 2,
          ),
          child: Text(
            label,
            style: SuType.subtle(p.su).copyWith(
              fontFamily: SuType.mono,
              color: selected ? p.paper : p.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small box at the top of the screen for typing into, clear of the keyboard
/// even on a phone held sideways. [field] sits beside the close button and
/// [child] under them.
class TypingWindow extends StatelessWidget {
  const TypingWindow({
    super.key,
    required this.palette,
    required this.onClose,
    required this.field,
    this.child,
  });

  final Palette palette;
  final VoidCallback onClose;
  final Widget field;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(color: p.shadow.withValues(alpha: 0.35)),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(SuSpace.s2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                padding: const EdgeInsets.all(SuSpace.s2),
                decoration: p.brut(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: field),
                        SuIconButton(
                          icon: LucideIcons.x,
                          semanticLabel: 'Close',
                          onPressed: onClose,
                        ),
                      ],
                    ),
                    if (child != null) Flexible(child: child!),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
