import 'dart:math';

import 'package:flutter/widgets.dart';

import 'palette.dart';
import 'type.dart';

/// A split-flap card. When [value] changes the top half folds down over the
/// bottom half.
class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.value,
    required this.size,
    required this.palette,
    required this.swatch,
  });

  final String value;
  final Size size;
  final Palette palette;
  final Swatch swatch;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  late String _before = widget.value;

  @override
  void didUpdateWidget(FlipCard old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    _before = old.value;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _flip.value = 1;
    } else {
      _flip.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  double get _radius => min(20, widget.size.height * 0.07);

  Widget _face(String value) {
    final p = widget.palette;
    return Container(
      width: widget.size.width,
      height: widget.size.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.face(widget.swatch),
        border: Border.all(color: p.stroke, width: 3),
        borderRadius: BorderRadius.circular(_radius),
      ),
      // Oswald's figures sit a little low in their line.
      child: Transform.translate(
        offset: Offset(0, -widget.size.height * 0.03),
        child: Text(
          value,
          maxLines: 1,
          softWrap: false,
          textScaler: TextScaler.noScaling,
          style: clockType(widget.size.height * 0.74, p.digits(widget.swatch)),
        ),
      ),
    );
  }

  Widget _half(String value, {required bool top}) => ClipRect(
    child: Align(
      alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
      heightFactor: 0.5,
      child: _face(value),
    ),
  );

  /// The moving flap, [angle] radians out of the plane about the hinge.
  Widget _flap(String value, double angle, {required bool top}) => Transform(
    alignment: top ? Alignment.bottomCenter : Alignment.topCenter,
    transform: Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateX(angle),
    child: _half(value, top: top),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final half = widget.size.height / 2;
    return Semantics(
      label: widget.value,
      excludeSemantics: true,
      child: Container(
        width: widget.size.width,
        height: widget.size.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: [BoxShadow(color: p.shadow, offset: const Offset(6, 6))],
        ),
        child: AnimatedBuilder(
          animation: _flip,
          builder: (context, _) {
            final t = _flip.value;
            return Stack(
              children: [
                Positioned(top: 0, child: _half(widget.value, top: true)),
                Positioned(
                  top: half,
                  child: _half(t < 1 ? _before : widget.value, top: false),
                ),
                if (t < 0.5)
                  Positioned(top: 0, child: _flap(_before, t * pi, top: true))
                else if (t < 1)
                  Positioned(
                    top: half,
                    child: _flap(widget.value, (t - 1) * pi, top: false),
                  ),
                Positioned(
                  top: half - 2,
                  left: 0,
                  right: 0,
                  height: 4,
                  child: ColoredBox(color: p.stroke),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
