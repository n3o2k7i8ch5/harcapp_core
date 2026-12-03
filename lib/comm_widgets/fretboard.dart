import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/values/dimen.dart';

import 'chord.dart';

/// How many frets a diagram shows.
const int _fretsShown = 4;

/// The chord's name and the fret numbers, engraved on the wood.
const Color _onWood = Color(0xFFD2BFAE);

/// A chord's diagram as a guitar neck: strings across, frets down, the fingers
/// in dots. Draw it with [Fretboard.new], which shifts the chord to the frets
/// it is played at.
class Fretboard extends StatelessWidget {
  static const fingerColor = Color.fromARGB(255, 40, 184, 166);

  final double height;
  final int stringCount;

  /// The chord as drawn: its first pressed fret in the first column.
  final Chord chord;

  /// The number of the fret in the first column.
  final int firstFret;

  /// Per string, in the order of [Chord.strings]: true when it is not played.
  final List<bool>? mutedStrings;

  /// Strings drawn as sounding right now.
  final Set<int> litStrings;

  /// Called for each string the finger crosses, with a velocity 0..1.
  final void Function(int string, double velocity)? onStringStrummed;

  /// Square and edge to edge, without margins or shadow: for a neck that
  /// fills the width of what holds it.
  final bool flush;

  const Fretboard._({
    required this.height,
    required this.stringCount,
    required this.chord,
    required this.firstFret,
    required this.mutedStrings,
    required this.litStrings,
    required this.onStringStrummed,
    required this.flush,
    super.key,
  });

  /// A neck with [chord] on it (an empty one without).
  factory Fretboard({
    required double height,
    required int stringCount,
    Chord? chord,
    List<bool>? mutedStrings,
    Set<int> litStrings = const {},
    void Function(int string, double velocity)? onStringStrummed,
    bool flush = false,
    Key? key,
  }) {
    final shifted = chord?.shiftToFirstDot();
    return Fretboard._(
      height: height,
      stringCount: stringCount,
      chord: shifted ?? const EmptyChord(),
      firstFret: chord?.nearestDotPosition ?? 0,
      mutedStrings: mutedStrings,
      litStrings: litStrings,
      onStringStrummed: onStringStrummed,
      flush: flush,
      key: key,
    );
  }

  /// The strings, from the top of the neck down: the last of the chord first.
  Widget _stringRow(int row, double rowHeight) {
    final s = stringCount - 1 - row;
    return Stack(
      children: [
        _FretString(
          rowHeight: rowHeight,
          thickness: (row + 1).toDouble(),
          // The bass strings of a guitar are wound gold, the rest steel.
          wound: stringCount >= 6 && s < 3,
          lit: litStrings.contains(s),
          muted: mutedStrings?[s] == true,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _neckMargin),
          child: Row(
            children: [
              for (int fret = 1; fret <= _fretsShown; fret++)
                Expanded(
                  child:
                      chord.strings[s] == fret
                          ? FingerDot(
                            rowHeight,
                            color: fingerColor,
                            text: '${chord.fingers[s]}',
                          )
                          : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// The index finger laid across all the strings at the barre's fret.
  Widget get _barre => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _neckMargin),
    child: SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int fret = 1; fret <= _fretsShown; fret++)
            Expanded(
              child:
                  chord.bar == fret
                      ? FingerDot(
                        height,
                        width: height / stringCount,
                        color: fingerColor,
                        text: '1',
                      )
                      : const SizedBox.shrink(),
            ),
        ],
      ),
    ),
  );

  /// The chord's name, turned along the neck: always whole.
  Widget get _name => Positioned(
    bottom: 6,
    right: 8,
    child: IgnorePointer(
      child: RotatedBox(
        quarterTurns: 3,
        child: SizedBox(
          width: height - 12,
          child: AutoSizeText(
            chord.name,
            maxLines: 1,
            minFontSize: 10,
            textAlign: TextAlign.start,
            style: const AppTextStyle(
              fontSize: 72.0,
              // Solid, with a dark edge: it must not melt into the pearl dots
              // under it.
              color: _onWood,
              fontWeight: weightBold,
            ).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0x99000000),
                  blurRadius: 3,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final rowHeight = height / stringCount;

    return AppCard(
      radius: flush ? 0 : AppCard.defRadius,
      padding: EdgeInsets.zero,
      color: _woodDark,
      elevation: flush ? 0 : AppCard.bigElevation,
      margin: flush ? EdgeInsets.zero : _boardMargin,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_woodLight, _woodDark],
          ),
        ),
        child: CustomPaint(
          painter: const _WoodGrainPainter(),
          // The strings run across the whole neck; the frets keep a margin at
          // both sides and reach its top and bottom edge.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StringStrumDetector(
                stringCount: stringCount,
                height: height,
                onStringStrummed: onStringStrummed,
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _neckMargin,
                      ),
                      child: SizedBox(
                        height: height,
                        child: Row(
                          children: [
                            for (int k = 0; k < _fretsShown; k++)
                              const Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _FretWire(),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Pearl dots on the frets a real neck marks.
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: _neckMargin,
                        ),
                        child: CustomPaint(
                          painter: _InlayPainter(
                            firstFret: firstFret,
                            size: rowHeight * .3,
                          ),
                        ),
                      ),
                    ),

                    // The last fret, so the strings run from fret to fret.
                    const Positioned(
                      top: 0,
                      bottom: 0,
                      right: _neckMargin,
                      child: _FretWire(),
                    ),

                    // Under the strings and fingers.
                    _name,

                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int row = 0; row < stringCount; row++)
                          _stringRow(row, rowHeight),
                      ],
                    ),

                    _barre,
                  ],
                ),
              ),
              _FretRuler(firstFret: firstFret),
            ],
          ),
        ),
      ),
    );
  }
}

/// The margin around a neck that is not [Fretboard.flush].
const EdgeInsets _boardMargin = EdgeInsets.only(
  left: AppCard.normMargVal,
  right: AppCard.normMargVal,
  bottom: AppCard.normMargVal,
);

/// One string of the neck: bass strings golden and wound, treble ones
/// silver, with a soft shadow on the wood. A string that is hit glows and
/// vibrates for a moment, the swing fading away.
class _FretString extends StatefulWidget {
  final double rowHeight;
  final double thickness;
  final bool wound;
  final bool lit;
  final bool muted;

  const _FretString({
    required this.rowHeight,
    required this.thickness,
    required this.wound,
    required this.lit,
    required this.muted,
  });

  @override
  State<_FretString> createState() => _FretStringState();
}

class _FretStringState extends State<_FretString>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );

  @override
  void didUpdateWidget(_FretString old) {
    super.didUpdateWidget(old);
    if (widget.lit && !old.lit) _swing.forward(from: 0);
  }

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.rowHeight,
    width: double.infinity,
    child: CustomPaint(
      painter: _StringPainter(
        swing: _swing,
        thickness: widget.thickness,
        wound: widget.wound,
        lit: widget.lit,
        muted: widget.muted,
      ),
    ),
  );
}

class _StringPainter extends CustomPainter {
  final Animation<double> swing;
  final double thickness;
  final bool wound;
  final bool lit;
  final bool muted;

  _StringPainter({
    required this.swing,
    required this.thickness,
    required this.wound,
    required this.lit,
    required this.muted,
  }) : super(repaint: swing);

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final t = swing.value;
    final moving = swing.isAnimating;

    // Fixed at both ends, swinging in between, the swing dying down.
    final amplitude = moving ? 3.2 * pow(1 - t, 2) : 0.0;
    final path = Path()..moveTo(0, y);
    if (amplitude < .05)
      path.lineTo(size.width, y);
    else {
      final phase = sin(2 * pi * 11 * t);
      for (double x = 4; x <= size.width; x += 4)
        path.lineTo(x, y + amplitude * phase * sin(pi * x / size.width));
    }

    // The shadow on the wood.
    canvas.drawPath(
      path.shift(const Offset(0, 3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = Colors.black.withValues(alpha: muted ? .12 : .3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    if (lit)
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 4
          ..color = Colors.white.withValues(alpha: .4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

    final colors =
        lit
            ? const [Colors.white, Color(0xFFE6E6E6)]
            : wound
            ? const [Color(0xFFFFE680), Color(0xFFE0A91A)]
            : const [Color(0xFFF4F4F4), Color(0xFF9C9C9C)];
    final fade = muted && !lit ? .3 : 1.0;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [for (final c in colors) c.withValues(alpha: fade)],
        ).createShader(
          Rect.fromLTWH(0, y - thickness, size.width, thickness * 2),
        ),
    );

    if (!muted || lit) {
      // Round, not flat: a bright streak along the top, a shade below.
      canvas.drawPath(
        path.shift(Offset(0, -thickness * .22)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(.8, thickness * .22)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: .55),
      );
      canvas.drawPath(
        path.shift(Offset(0, thickness * .3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(.8, thickness * .24)
          ..color = Colors.black.withValues(alpha: .2),
      );
    }

    // The winding of a gold string: each coil a slanted, bulging band, dark
    // on one side and lit on the other, so it reads as a wire wrapped round.
    if (wound && !muted) {
      final step = 2.4 + thickness * .75;
      final slant = thickness * .55;
      final dark =
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = const Color(0xFF6B4700).withValues(alpha: .55);
      final light =
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .9
            ..color = Colors.white.withValues(alpha: .6);
      final top = y - thickness / 2, bottom = y + thickness / 2;
      for (double x = 2; x < size.width; x += step) {
        Path coil(double dx) =>
            Path()
              ..moveTo(x + dx, top)
              ..quadraticBezierTo(
                x + dx + slant * .5 + thickness * .18,
                y,
                x + dx + slant,
                bottom,
              );
        canvas.drawPath(coil(0), dark);
        canvas.drawPath(coil(1.4), light);
      }
    }
  }

  @override
  bool shouldRepaint(_StringPainter old) =>
      old.thickness != thickness ||
      old.wound != wound ||
      old.lit != lit ||
      old.muted != muted;
}

/// The margin of the frets from the sides of the neck.
const double _neckMargin = Dimen.defMarg / 2;

/// Height of the strip under the strings that numbers the frets.
const double fretRulerHeight = 18;

/// The numbers of the four frets shown, under the strings.
class _FretRuler extends StatelessWidget {
  final int firstFret;

  const _FretRuler({required this.firstFret});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _neckMargin),
    child: SizedBox(
      height: fretRulerHeight,
      child: Row(
        children: [
          for (int k = 0; k < _fretsShown; k++)
            Expanded(
              child: Center(
                child:
                    firstFret <= 0
                        ? null
                        : Text(
                          '${firstFret + k}',
                          style: const AppTextStyle(
                            fontSize: 12,
                            fontWeight: weightBold,
                            color: _onWood,
                          ),
                        ),
              ),
            ),
        ],
      ),
    ),
  );
}

const Color _woodLight = Color(0xFF8A624B);
const Color _woodDark = Color(0xFF5E4031);

/// A metal fret: lit along its middle, with a soft shadow on the wood.
class _FretWire extends StatelessWidget {
  const _FretWire();

  @override
  Widget build(BuildContext context) => Container(
    width: 5,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF9A9A9A), Color(0xFFF0F0F0), Color(0xFF858585)],
      ),
      boxShadow: [
        BoxShadow(color: Colors.black45, blurRadius: 2, offset: Offset(1.5, 0)),
      ],
    ),
  );
}

/// Faint grain of the wood: long, slightly wavy lines along the neck.
class _WoodGrainPainter extends CustomPainter {
  const _WoodGrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    for (int i = 0; i < 26; i++) {
      final y = rnd.nextDouble() * size.height;
      final x0 = rnd.nextDouble() * size.width * .4;
      final x1 = size.width * (.6 + .4 * rnd.nextDouble());
      final bend = (rnd.nextDouble() - .5) * 5;
      final paint =
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6 + rnd.nextDouble() * .8
            ..color = (i.isEven ? Colors.black : Colors.white).withValues(
              alpha: i.isEven ? .07 : .045,
            );
      canvas.drawPath(
        Path()
          ..moveTo(x0, y)
          ..quadraticBezierTo((x0 + x1) / 2, y + bend, x1, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WoodGrainPainter oldDelegate) => false;
}

/// Pearl dots in the middle of frets 3, 5, 7, 9 (and two on 12), as on a real
/// neck. [firstFret] is the number of the first of the frets shown.
class _InlayPainter extends CustomPainter {
  static const _single = {3, 5, 7, 9, 15, 17, 19, 21};
  static const _double = {12, 24};

  final int firstFret;
  final double size;

  const _InlayPainter({required this.firstFret, required this.size});

  @override
  void paint(Canvas canvas, Size area) {
    final paint = Paint()..color = const Color(0xFFA48771);
    final w = area.width / _fretsShown;
    for (int k = 0; k < _fretsShown; k++) {
      final fret = firstFret + k;
      final x = (k + .5) * w;
      if (_single.contains(fret))
        canvas.drawCircle(Offset(x, area.height / 2), size, paint);
      else if (_double.contains(fret)) {
        canvas.drawCircle(Offset(x, area.height / 3), size, paint);
        canvas.drawCircle(Offset(x, area.height * 2 / 3), size, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_InlayPainter old) =>
      old.firstFret != firstFret || old.size != size;
}

/// Detects a finger sliding across the strings of a [Fretboard] and reports
/// each string as it is crossed, so a slow slide picks them one by one and a
/// fast one strums. Taps pass through untouched. Without [onStringStrummed] it
/// does nothing (but keeps its place in the tree, so what is under it keeps
/// its state).
class StringStrumDetector extends StatefulWidget {
  final int stringCount;
  final double height;
  final void Function(int string, double velocity)? onStringStrummed;
  final Widget child;

  const StringStrumDetector({
    required this.stringCount,
    required this.height,
    required this.onStringStrummed,
    required this.child,
    super.key,
  });

  @override
  State<StringStrumDetector> createState() => _StringStrumDetectorState();
}

class _StringStrumDetectorState extends State<StringStrumDetector> {
  int? _pointer;
  double _lastY = 0;
  Offset _start = Offset.zero;

  /// Which way the finger goes, once it has moved enough to tell: only up and
  /// down strums.
  bool? _vertical;
  Duration _lastTime = Duration.zero;

  @override
  void didUpdateWidget(StringStrumDetector old) {
    super.didUpdateWidget(old);
    // A finger already down would never be seen leaving.
    if (widget.onStringStrummed == null) _pointer = null;
  }

  void _down(PointerDownEvent e) {
    if (widget.onStringStrummed == null || _pointer != null) return;
    _pointer = e.pointer;
    _start = e.localPosition;
    _vertical = null;
    _lastY = e.localPosition.dy;
    _lastTime = e.timeStamp;
  }

  void _move(PointerMoveEvent e) {
    final onStrummed = widget.onStringStrummed;
    if (onStrummed == null || e.pointer != _pointer) return;
    if (_vertical == null) {
      final moved = e.localPosition - _start;
      if (moved.distance < 8) return;
      _vertical = moved.dy.abs() >= moved.dx.abs();
    }
    if (_vertical == false) return;
    final y = e.localPosition.dy;
    final dt = (e.timeStamp - _lastTime).inMicroseconds / 1000.0;
    // A fast strum is louder: ~0.2 px/ms is a gentle pick, ~2 px/ms a hard strum.
    final speed = dt > 0 ? (y - _lastY).abs() / dt : 2.0;
    final velocity = (0.35 + 0.35 * speed).clamp(0.35, 1.0);

    final rowHeight = widget.height / widget.stringCount;
    final rows = List.generate(widget.stringCount, (i) => i);
    for (final row in y > _lastY ? rows : rows.reversed) {
      final c = (row + 0.5) * rowHeight;
      if ((_lastY < c && y >= c) || (_lastY > c && y <= c))
        // Row 0 is drawn at the top and is the last string of the chord.
        onStrummed(widget.stringCount - 1 - row, velocity);
    }
    _lastY = y;
    _lastTime = e.timeStamp;
  }

  void _up(PointerEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: widget.child,
  );
}

/// [color] lighter (positive [by]) or darker (negative) by that much.
Color _shade(Color color, double by) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + by).clamp(0.0, 1.0)).toColor();
}

/// A finger on the neck: a shaded dot, or, taller than wide, a bar (a barre)
/// with the number of the finger in it.
class FingerDot extends StatelessWidget {
  final double height;

  /// Square (the height) unless given.
  final double? width;
  final Color color;
  final String? text;

  const FingerDot(
    this.height, {
    this.width,
    this.color = Colors.black,
    this.text,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final width = this.width ?? height;
    final tall = height > width * 1.3;
    return Center(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          // Smooth light-to-dark shading, no spot: across a tall bar like a
          // cylinder, diagonally on a round finger.
          gradient: LinearGradient(
            begin: tall ? Alignment.centerLeft : Alignment.topLeft,
            end: tall ? Alignment.centerRight : Alignment.bottomRight,
            colors: [_shade(color, .12), color, _shade(color, -.1)],
          ),
          border: Border.all(color: _shade(color, .22), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Colors.black54,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child:
            text == null
                ? null
                : Center(
                  child: Text(
                    text!,
                    style: const AppTextStyle(
                      color: Colors.white,
                      fontWeight: weightHalfBold,
                    ),
                  ),
                ),
      ),
    );
  }
}
