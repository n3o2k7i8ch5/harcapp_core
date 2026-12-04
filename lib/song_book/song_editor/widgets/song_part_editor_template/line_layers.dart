import 'dart:math';

import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_tooltip.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:provider/provider.dart';

import 'errors.dart';
import 'providers.dart';

/// The one line height of the part editor: the text, the chords, the stripes,
/// the line numbers and the error highlights all keep to it, so they stay
/// lined up however many lines there are.
class EditorLines{

  static const double fontSize = Dimen.textSizeNormal;
  static const double _factor = 1.2;

  /// In whole pixels: the text engine rounds a fractional line height, which
  /// would leave everything else drifting a bit further off with every line.
  static double height(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(fontSize*_factor).roundToDouble();

  /// [height] as a multiple of the (scaled) font size, as text styles take it.
  static double _heightFactor(BuildContext context) =>
      height(context)/MediaQuery.textScalerOf(context).scale(fontSize);

  /// Gives every line of a text field exactly [height], whatever its glyphs.
  static StrutStyle strut(BuildContext context) => StrutStyle(
    fontFamily: 'Roboto',
    fontSize: fontSize,
    height: _heightFactor(context),
    forceStrutHeight: true,
  );

  static TextStyle style(BuildContext context, {required Color color}) => TextStyle(
    fontFamily: 'Roboto',
    fontSize: fontSize,
    color: color,
    height: _heightFactor(context),
  );

  /// How many lines the editor has: the text and the chords are shown side by
  /// side, so as many as the longer of the two. Rebuilds the caller on change.
  static int count(BuildContext context) => max(
    context.watch<TextProvider>().text.split('\n').length,
    context.watch<ChordsProvider>().chords.split('\n').length,
  );

}

/// A field of the part editor with what is drawn for each of its lines:
/// stripes under [child] and highlights of the errors of type
/// [T] over it. Both span the whole width; [padding] only moves [child].
class EditorFieldLines<T extends SongEditError> extends StatelessWidget{

  final EdgeInsets padding;

  /// Which side of a highlighted line its error hint is lined up with.
  final bool hintAtEnd;

  final Widget child;

  const EditorFieldLines({
    this.padding = EdgeInsets.zero,
    this.hintAtEnd = false,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    int lines = EditorLines.count(context);
    double lineHeight = EditorLines.height(context);

    return Stack(
      children: [

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Column(
            children: List.generate(lines, (i) => Container(
              height: lineHeight,
              color: i.isEven?background_(context):cardEnab_(context),
            )),
          ),
        ),

        Padding(padding: padding, child: child),

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Consumer<ErrorProvider<T>>(
            builder: (context, errors, _) => Column(
              children: List.generate(lines, (i) => _LineHighlight(
                error: errors.errorAt(i),
                height: lineHeight,
                hintAtEnd: hintAtEnd,
              )),
            ),
          ),
        ),

      ],
    );
  }

}

/// A tint over a whole line that has an [error], which tells what is wrong
/// when the mouse is over it. Lets the taps through to the field under it.
class _LineHighlight extends StatelessWidget{

  final SongEditError? error;
  final double height;
  final bool hintAtEnd;

  const _LineHighlight({required this.error, required this.height, required this.hintAtEnd});

  @override
  Widget build(BuildContext context) {
    SongEditError? error = this.error;

    Widget tint = IgnorePointer(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutQuad,
        height: height,
        decoration: BoxDecoration(
          color: error?.color.withValues(alpha: .18)??Colors.transparent,
          border: Border(left: BorderSide(
            color: error?.color??Colors.transparent,
            width: 3,
          )),
        ),
      ),
    );

    if(error == null) return tint;

    return PassThroughTooltip(
      message: error.text,
      alignEnd: hintAtEnd,
      child: tint,
    );
  }

}

/// The numbers of the lines, one per line of the editor.
class EditorLineNumbers extends StatelessWidget{

  const EditorLineNumbers({super.key});

  @override
  Widget build(BuildContext context) {
    int lines = EditorLines.count(context);
    double lineHeight = EditorLines.height(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(lines, (i) => SizedBox(
        height: lineHeight,
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${i + 1}',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: Dimen.textSizeTiny,
              color: hintEnab_(context),
            ),
          ),
        ),
      )),
    );
  }

}
