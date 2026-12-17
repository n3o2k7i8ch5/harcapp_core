import 'dart:math';

import 'package:flutter/widgets.dart';

import '../providers.dart';
import '../song_content.dart';
import '../song_map_keys.dart';
import '../song_text.dart';

/// Wiersz tekstu piosenki w formacie `syl` do pokazania: kawałki linii
/// ([SylCell]) z szerokościami albo pusta linia między częściami.
typedef SylRow = ({List<SylCell> cells, List<double> widths, double indent, String lineNum, bool hasChords});

/// Układ piosenki w formacie `syl` z chwytami nad sylabami: dla każdej linii
/// kawałki tekstu, każdy z chwytem, który wchodzi na jego początku, i ich
/// szerokości. Kawałek jest szeroki na tekst albo na chwyt z odstępem, więc
/// chwyty nie nachodzą na siebie, a tekst rozsuwa się tylko tam, gdzie
/// trzeba. Ten sam układ rysuje [SylSongText] i mierzy dopasowanie czcionki
/// do ekranu (`TextSizeProvider`).
class SylSongLayout{

  /// Odstęp za chwytem (w ułamku rozmiaru czcionki).
  static const double chordGap = 0.3;

  final List<SylRow> rows;
  final TextStyle textStyle;
  final TextStyle chordStyle;

  SylSongLayout._(this.rows, this.textStyle, this.chordStyle);

  /// Styl chwytów nad tekstem: jak tekst, pogrubiony.
  static TextStyle chordStyleOf(TextStyle textStyle) => textStyle.copyWith(fontWeight: FontWeight.bold);

  /// Układ treści [content] (w formacie `syl`, inaczej — [StateError])
  /// z chwytami [chords] (po transpozycji, jak `DisplayedSong.chords`;
  /// chwyty po kolei te same, co w [SongText.chords]).
  factory SylSongLayout.of(SongContent content, String chords, TextStyle textStyle, TextScaler textScaler){
    final List<SylSongPart> parts = content.sylParts ??
        (throw StateError('SylSongLayout.of: piosenka nie jest w formacie syl'));
    final TextStyle chordStyle = chordStyleOf(textStyle);
    final double gap = chordGap*(textStyle.fontSize ?? TextSizeProvider.defFontSize);
    final double tabWidth = _width(kSongTabChar, textStyle, textScaler);

    // Transpozycja zmienia nazwy chwytów, nie ich liczbę ani kolejność. Gdy
    // liczba się nie zgadza — chwyty z zapisu.
    final List<String> names = chords.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final int count = parts.fold(0, (sum, part) => sum + part.syl.lines.fold(0, (s, line) => s + line.chordNames.length));
    final bool shifted = names.length == count;

    final List<String> lineNums = content.lineNumStr.split('\n');
    int lineIdx = 0;
    int nameIdx = 0;
    final List<SylRow> rows = [];
    for(final (partIdx, part) in parts.indexed){
      if(partIdx > 0){
        rows.add((cells: const [], widths: const [], indent: 0, lineNum: '', hasChords: false));
        lineIdx++;
      }
      for(final SylLine line in part.syl.lines){
        final int n = line.chordNames.length;
        final List<SylCell> cells = sylCells(line, shifted? names.sublist(nameIdx, nameIdx + n): null);
        nameIdx += n;
        rows.add((
          cells: cells,
          widths: [
            for(final (i, cell) in cells.indexed)
              max(
                _width(cell.text, textStyle, textScaler),
                cell.chord == null? 0: _width(cell.chord!, chordStyle, textScaler) + (i < cells.length - 1? gap: 0),
              ),
          ],
          indent: part.shifted? tabWidth: 0,
          lineNum: lineIdx < lineNums.length? lineNums[lineIdx]: '',
          hasChords: n > 0,
        ));
        lineIdx++;
      }
    }
    return SylSongLayout._(rows, textStyle, chordStyle);
  }

  /// Szerokość najszerszej linii (z wcięciem).
  double get width => rows.fold(0.0, (w, row) => max(w, row.indent + row.widths.fold(0.0, (a, b) => a + b)));

  /// Szerokość napisu z odstępami na końcu (`TextPainter.width` ich nie liczy).
  static double _width(String text, TextStyle style, TextScaler textScaler){
    if(text.isEmpty) return 0;
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final double width = painter.maxIntrinsicWidth;
    painter.dispose();
    return width;
  }

}

/// Tekst piosenki w formacie `syl`: chwyty nad sylabami, na których
/// wchodzą, przedłużenie głoski jako `_`, pauza jako `·` z chwytem nad nią.
/// Linia bez chwytów — sam tekst. Numer linii po prawej, jak w starym
/// formacie. Dotknięcie chwytów — [onChordsTap] (transpozycja), jak kolumna
/// chwytów w starym formacie.
class SylSongText extends StatelessWidget{

  final SongContent content;
  /// Chwyty po transpozycji (`DisplayedSong.chords`).
  final String chords;
  final TextStyle textStyle;
  final TextStyle numStyle;
  final void Function()? onChordsTap;
  final void Function()? onChordsLongPress;

  const SylSongText(this.content, this.chords, {
    required this.textStyle,
    required this.numStyle,
    this.onChordsTap,
    this.onChordsLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context){
    final SylSongLayout layout = SylSongLayout.of(content, chords, textStyle, MediaQuery.textScalerOf(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for(final SylRow row in layout.rows)
          Row(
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
      ],
    );
  }

  Widget _line(SylRow row, SylSongLayout layout){
    if(row.cells.isEmpty) return Text('', style: layout.textStyle);
    if(!row.hasChords)
      return Text(row.cells.map((c) => c.text).join(), style: layout.textStyle, softWrap: false);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for(final (i, cell) in row.cells.indexed)
          SizedBox(
            width: row.widths[i],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChordsTap,
                  onLongPress: onChordsLongPress,
                  child: SizedBox(
                    width: row.widths[i],
                    child: Text(cell.chord ?? '', style: layout.chordStyle, softWrap: false, overflow: TextOverflow.visible),
                  ),
                ),
                Text(cell.text, style: layout.textStyle, softWrap: false, overflow: TextOverflow.visible),
              ],
            ),
          ),
      ],
    );
  }

}
