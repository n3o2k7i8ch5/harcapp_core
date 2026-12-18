import 'package:flutter/widgets.dart';

import '../inline_chords.dart';
import '../song_content.dart';
import 'inline_song_layout.dart';

/// Tekst piosenki w formacie `inline`: mniejsze chwyty tuż nad sylabami, na
/// których wchodzą, przedłużenie głoski jako `_`, pauza jako nutka
/// ([InlineSongLayout.pauseIcon]) z chwytem nad nią. Tekst, nutki i chwyty
/// na zmianę w kolorze tekstu i [lighterColor] —
/// zmiana odcienia pokazuje, gdzie wchodzi następny chwyt. Linia bez
/// chwytów — sam tekst. Numer linii po prawej, jak
/// w formacie `column`. Dotknięcie chwytów — [onChordsTap] (transpozycja),
/// jak kolumna chwytów w formacie `column`.
class InlineSongText extends StatelessWidget{

  /// Odstęp nad linią z chwytami (w ułamku rozmiaru czcionki) — chwyty
  /// bliżej swojej linii niż poprzedniej.
  static const double chordRowGap = 0.25;

  final SongContent content;
  /// Transpozycja w półtonach (`SongUserState.chordShift`).
  final int chordShift;
  final TextStyle textStyle;
  final TextStyle numStyle;
  /// Kolor co drugiego chwytu i jego tekstu.
  final Color lighterColor;
  final void Function()? onChordsTap;
  final void Function()? onChordsLongPress;

  const InlineSongText(this.content, this.chordShift, {
    required this.textStyle,
    required this.numStyle,
    required this.lighterColor,
    this.onChordsTap,
    this.onChordsLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context){
    final InlineSongLayout layout = InlineSongLayout.of(content, chordShift, textStyle, MediaQuery.textScalerOf(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for(final (i, row) in layout.rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: row.hasChords && i > 0? chordRowGap*layout.em: 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: Align(
                  alignment: Alignment.centerLeft,
                  // Gdy linia nie mieści się nawet w najmniejszej czcionce —
                  // zmniejszona, a nie ucięta.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: row.indent),
                      child: _line(row, layout),
                    ),
                  ),
                )),
                Text(row.lineNum, textAlign: TextAlign.end, style: numStyle),
              ],
            ),
          ),
      ],
    );
  }

  Widget _line(InlineRow row, InlineSongLayout layout){
    if(row.cells.isEmpty) return Text('', style: layout.textStyle);
    final double em = layout.em;
    TextStyle shade(TextStyle style, bool lighter) => lighter? style.copyWith(color: lighterColor): style;

    if(!row.hasChords)
      return Text(row.cells.map((c) => c.cell.text).join(), style: shade(layout.textStyle, row.cells.first.lighter), softWrap: false);

    // Bez interlinii nad tekstem — chwyt tuż nad sylabą.
    const TextHeightBehavior tight = TextHeightBehavior(applyHeightToFirstAscent: false);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for(final InlineCellLayout placed in row.cells)
          Builder(builder: (context){
            final InlineCell cell = placed.cell;
            final TextStyle textStyle = shade(layout.textStyle, placed.lighter);
            final double pauseWidth = placed.pauseWidth;
            final bool pause = cell.pause;
            return SizedBox(
              width: placed.width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Na miejscu nad małymi literami, które zostawia wysokość czcionki.
                  Transform.translate(
                    offset: Offset(0, InlineSongLayout.chordDrop*em),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onChordsTap,
                      onLongPress: onChordsLongPress,
                      child: SizedBox(
                        width: pause? pauseWidth: placed.width,
                        child: Padding(
                          padding: EdgeInsets.only(left: pause? 0: InlineSongLayout.chordNudge*em),
                          child: Text(
                            cell.chord ?? '',
                            style: shade(layout.chordStyle, placed.lighter),
                            textAlign: pause? TextAlign.center: TextAlign.start,
                            softWrap: false,
                            overflow: TextOverflow.visible,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if(pause)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Wysokość linii z pustego tekstu, nutka na środku.
                        SizedBox(
                          width: pauseWidth,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(' ', style: textStyle, textHeightBehavior: tight),
                              Transform.translate(
                                offset: Offset(0, InlineSongLayout.pauseDrop*em),
                                child: Icon(InlineSongLayout.pauseIcon, size: InlineSongLayout.pauseIconScale*em, color: textStyle.color),
                              ),
                            ],
                          ),
                        ),
                        Text(cell.text, style: textStyle, softWrap: false, overflow: TextOverflow.visible, textHeightBehavior: tight),
                      ],
                    )
                  else
                    Text(cell.text, style: textStyle, softWrap: false, overflow: TextOverflow.visible, textHeightBehavior: tight),
                ],
              ),
            );
          }),
      ],
    );
  }

}
