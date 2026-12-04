import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';

import 'fretboard.dart';

/// [color] lighter (positive [by]) or darker (negative) by that much.
Color _shade(Color color, double by) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + by).clamp(0.0, 1.0)).toColor();
}

/// A finger on the neck: a shaded dot, or, taller than wide, a bar (a barre)
/// with the number of the finger in it.
class FingerDot extends StatelessWidget {
  /// The colour of the fingers on a [Fretboard].
  static const fingerColor = Color.fromARGB(255, 40, 184, 166);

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
