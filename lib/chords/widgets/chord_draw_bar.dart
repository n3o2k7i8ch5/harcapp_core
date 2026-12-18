import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/scroll_edge_fade.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../model/chord.dart';
import '../model/chord_lookup.dart';
import '../model/chords_text.dart';
import '../model/instrument.dart';
import 'chord_diagram.dart';

class ChordDrawBar extends StatelessWidget{

  /// Wysokość paska przyklejonego nad tekstem piosenki dla danego instrumentu
  /// — tyle, ile potrzebują jego obrazki chwytów (gitara: 6 strun, ukulele
  /// i mandolina: 4). Wszystko, co liczy, ile pasek zasłania, ma brać tę
  /// liczbę stąd, żeby sliver i statystyki przewijania widziały to samo.
  static double barHeight(InstrumentType instrumentType) =>
      ChordDiagram.height(instrumentType) + 2.0;

  final String chords;
  final Color background;

  /// Kolor, w który akordy blakną na brzegach, gdzie pasek się przewija: ten,
  /// na którym leży. Domyślnie [background], albo tło strony, jeśli jest
  /// przezroczyste.
  final Color? fadeColor;
  final Color? chordColor;
  final double elevation;
  final InstrumentType instrumentType;
  final bool showLabel;
  final EdgeInsets padding;

  final void Function(Chord)? onTap;
  final void Function(Chord)? onLongPress;


  const ChordDrawBar(
      this.chords, {
        this.background=Colors.transparent,
        this.fadeColor,
        this.chordColor,
        this.elevation=0,
        this.instrumentType = InstrumentType.GUITAR,
        this.showLabel=true,
        this.padding=EdgeInsets.zero,

        this.onTap,
        this.onLongPress,

        Key? key
      }):super(key: key);

  @override
  Widget build(BuildContext context) {

    // Każdy akord raz, tak jak ma go instrument (ukulele nie ma `C7`, więc
    // `C` i `C7` to na nim jeden diagram).
    final seen = <String>{};
    final diagrams = [
      for (final name in splitChordNames(chords))
        if (seen.add(chordNameOn(name, instrumentType)))
          ...chordVariants(name, instrumentType).take(1),
    ];

    return Material(
      color: background,
      elevation: elevation,
      child: Row(
        children: [
          Expanded(
            child: ScrollEdgeFade(
              color: fadeColor ?? (background.a >= 1 ? background : background_(context)),
              child: SingleChildScrollView(
                physics: BouncingScrollPhysics(),
                padding: padding,
                scrollDirection: Axis.horizontal,
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (final chord in diagrams)
                        ChordDiagram(
                          chord: chord,
                          instrument: instrumentType,
                          color: chordColor,
                          onTap: () => onTap?.call(chord),
                          onLongPress: () => onLongPress?.call(chord),
                        ),
                    ],
                ),
              ),
            ),
          ),

          if(showLabel)
            Padding(
              padding: EdgeInsets.all(Dimen.defMarg),
              child: RotatedBox(
                child: Text(instrumentType.displayName, style: AppTextStyle(fontSize: Dimen.textSizeTiny, color: hintEnab_(context))),
                quarterTurns: 3,
              ),
            )
        ],
      ),
    );
  }
  
}
