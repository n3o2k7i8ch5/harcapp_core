import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../model/chord.dart';
import '../model/instrument.dart';

/// The grid of a [ChordDiagram]: the strings across, the frets down.
class _Grid extends StatelessWidget{

  final double size;
  final Color? color;

  final int? frets;
  final int? strings;

  const _Grid({
    this.size = ChordDiagram.defSize,
    this.color,
    this.frets,
    this.strings
  });

  @override
  Widget build(BuildContext context) {

    double sizePart = size/frets!;
    double heightFactor = .8;

    List<Widget> horLines = [SizedBox(
      height: heightFactor*sizePart,
      child: Center(child: Container(height: 2, width: size, color: color)),
    )];

    for(int i=0; i<strings!-1; i++)
      horLines.insert(0, SizedBox(
        height: heightFactor*sizePart,
        child: Center(child: Container(height: 1, width: size, color: color)),
      ));

    List<Widget> verLines = [];

    for(int i=0; i<frets!; i++)
      verLines.add(SizedBox(
        width: sizePart,
        child: Align(child: Container(height: heightFactor*sizePart*(strings!-1), width: 1, color: color), alignment: Alignment.centerLeft),
      ));

    return Stack(
      children: [
        Column(children: horLines),
        Positioned.fill(child: Center(child: Row(children: verLines)))
      ],
    );
  }

}

/// A chord's small diagram: the fingers on the grid of strings and frets,
/// the fret it starts at above, the chord's name under it.
class ChordDiagram extends StatelessWidget{

  static const double defSize = 32.0;
  static const double defPositionTextSize = 7.0;
  static const double defChordNameSize = Dimen.textSizeSmall;
  static const double defMarg = SimpleButton.defMargVal;
  static const double defPadding = SimpleButton.defPaddVal;

  static const int defFretCnt = 5;

  static double positionTextSize(double size) => defPositionTextSize * size/defSize;
  static double chordNameSize(double size) => defChordNameSize * size/defSize;
  static double marg(double size) => defMarg * size/defSize;
  static double padding(double size) => defPadding * size/defSize;
  
  
  /// The height of a diagram of [instrument]'s chords.
  static double height(InstrumentType instrument, {double size = defSize, int frets = defFretCnt}){
    return instrument.stringCount*frets + chordNameSize(size) + positionTextSize(size) + 2*marg(size) + 2*padding(size);
  }

  final Chord chord;
  final InstrumentType instrument;
  final double size;
  final Color? color;
  final double elevation;

  final int frets;

  final void Function()? onTap;
  final void Function()? onLongPress;

  const ChordDiagram({
    required this.chord,
    required this.instrument,
    this.size = defSize,
    this.color,
    this.elevation = 4.0,

    this.frets = defFretCnt,

    this.onTap,
    this.onLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context) {

    final strings = instrument.stringCount;
    Chord _chord = chord.shiftToFirstDot();
    int nearestDotPosition = chord.nearestDotPosition;

    double sizePart = size/frets;
    double heightFactor = .8;
    double barFactor = .7;

    List<Widget> dotsOnString = [];

    for(int pos in _chord.strings)
      dotsOnString.insert(0, 
        pos == 0?
        SizedBox(height: sizePart*heightFactor):
        Row(
          children: [
            SizedBox(
                width:
                nearestDotPosition == 1?
                sizePart*(pos-1) + (1-heightFactor)*sizePart:
                sizePart*(pos) + (1-heightFactor)*sizePart
            ),
            Container(
              width: sizePart*heightFactor,
              height: sizePart*heightFactor,
              child: Material(
                borderRadius: BorderRadius.circular(100),
                color: color??iconEnab_(context),
                elevation: elevation,
              ),
            )
          ],
        ),
      );

    return SimpleButton(
        onTap: onTap,
        onLongPress: onLongPress,
        margin: EdgeInsets.all(marg(size)),
        padding: EdgeInsets.all(padding(size)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Text(
                nearestDotPosition==1?
                nearestDotPosition.toString():
                (nearestDotPosition-1).toString(),
                style: AppTextStyle(
                    fontSize: positionTextSize(size),
                    fontWeight: weightBold,
                    color: color??iconEnab_(context)
                ),
                textAlign: TextAlign.start
            ),

            SizedBox(
              width: size,
              height: strings*heightFactor*sizePart,
              child: Stack(
                children: [

                  _Grid(
                      size: size,
                      color: color??iconEnab_(context),
                      frets: frets,
                      strings: strings
                  ),

                  if(_chord.bar != 0)
                    Positioned(
                      top: 0,
                      left: (1-heightFactor)*sizePart + (nearestDotPosition == 1?0:sizePart),
                      child: Container(
                        width: barFactor*sizePart,
                        height: strings*heightFactor*sizePart,
                        child: Material(
                          borderRadius: BorderRadius.all(Radius.circular(100)),
                          elevation: elevation,
                          color: color??iconEnab_(context),
                        ),
                      ),
                    ),

                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: dotsOnString
                  )

                ],
              ),
            ),

            Text(
                chord.name,
                style: AppTextStyle(
                    fontSize: chordNameSize(size),
                    fontWeight: weightHalfBold,
                    color: color??iconEnab_(context)
                )

            )
          ],
        ),
    );
  }


}
