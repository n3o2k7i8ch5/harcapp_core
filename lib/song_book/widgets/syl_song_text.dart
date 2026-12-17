import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';

import '../providers.dart';
import '../song_content.dart';
import '../song_map_keys.dart';
import '../song_text.dart';

/// Wiersz tekstu piosenki w formacie `syl` do pokazania: kawałki linii
/// ([SylCell]) z szerokościami, odcieniem (`lighter` — co drugi chwyt
/// jaśniej) i szerokością miejsca na kropkę pauzy (`pauseWidths`, 0 — kawałek
/// bez pauzy) albo pusta linia między częściami.
typedef SylRow = ({List<SylCell> cells, List<double> widths, List<bool> lighter, List<double> pauseWidths, double indent, String lineNum, bool hasChords});

/// Układ piosenki w formacie `syl` z chwytami nad sylabami: dla każdej linii
/// kawałki tekstu, każdy z chwytem, który wchodzi na jego początku, i ich
/// szerokości. Kawałek jest szeroki na tekst albo na chwyt z odstępem, więc
/// chwyty nie nachodzą na siebie, a tekst rozsuwa się tylko tam, gdzie
/// trzeba. Ten sam układ rysuje [SylSongText] i mierzy dopasowanie czcionki
/// do ekranu (`TextSizeProvider`).
class SylSongLayout{

  /// Odstęp za chwytem (w ułamku rozmiaru czcionki).
  static const double chordGap = 0.3;

  /// Rozmiar chwytów (w ułamku rozmiaru czcionki tekstu).
  static const double chordScale = 0.78;

  /// Przesunięcie chwytu w prawo (w ułamku rozmiaru czcionki tekstu):
  /// mniejsza litera chwytu ma mniejszy odstęp od lewej krawędzi niż litera
  /// tekstu, więc bez przesunięcia stoi nieco przed sylabą.
  static const double chordNudge = 0.04;

  /// Obniżenie chwytu (w ułamku rozmiaru czcionki tekstu) — bliżej sylaby,
  /// w miejsce nad małymi literami, które zostawia wysokość czcionki.
  static const double chordDrop = 0.08;

  /// Znak pauzy na ekranie (w zapisie [kSylPauseMark]): mała nutka.
  static const IconData pauseIcon = MdiIcons.musicNoteEighth;

  /// Rozmiar nutki pauzy (w ułamku rozmiaru czcionki).
  static const double pauseIconScale = 0.7;

  /// Odstęp z każdej strony nutki pauzy (w ułamku rozmiaru czcionki).
  static const double pausePad = 0.25;

  /// Obniżenie nutki pauzy (w ułamku rozmiaru czcionki) — na środek
  /// małych liter.
  static const double pauseDrop = 0.05;

  final List<SylRow> rows;
  final TextStyle textStyle;
  final TextStyle chordStyle;

  SylSongLayout._(this.rows, this.textStyle, this.chordStyle);

  /// Styl chwytów nad tekstem: mniejszy, pogrubiony, bez interlinii.
  static TextStyle chordStyleOf(TextStyle textStyle) => textStyle.copyWith(
    fontSize: (textStyle.fontSize ?? TextSizeProvider.defFontSize)*chordScale,
    fontWeight: FontWeight.bold,
    height: 1,
  );


  /// Tekst kawałka [cell] za kropką pauzy (bez spacji — odstęp daje
  /// miejsce na kropkę) albo cały tekst, gdy kawałek nie jest pauzą.
  static String textAfterPause(SylCell cell){
    if(!isPause(cell)) return cell.text;
    final String rest = cell.text.substring(kSylPauseMark.length);
    return rest.startsWith(' ')? rest.substring(1): rest;
  }

  /// Czy kawałek [cell] zaczyna się pauzą (kropka pod chwytem).
  static bool isPause(SylCell cell) => cell.chord != null && cell.text.startsWith(kSylPauseMark);

  /// Układ treści [content] (w formacie `syl`, inaczej — [StateError])
  /// z chwytami [chords] (po transpozycji, jak `DisplayedSong.chords`;
  /// chwyty po kolei te same, co w [SongText.chords]).
  factory SylSongLayout.of(SongContent content, String chords, TextStyle textStyle, TextScaler textScaler){
    final List<SylSongPart> parts = content.sylParts ??
        (throw StateError('SylSongLayout.of: piosenka nie jest w formacie syl'));
    final TextStyle chordStyle = chordStyleOf(textStyle);
    final double fontSize = textStyle.fontSize ?? TextSizeProvider.defFontSize;
    final double gap = chordGap*fontSize;
    final double nudge = chordNudge*fontSize;
    final double dotWidth = (pauseIconScale + 2*pausePad)*fontSize;
    final double tabWidth = _width(TextSpan(text: kSongTabChar, style: textStyle), textScaler);

    // Transpozycja zmienia nazwy chwytów, nie ich liczbę ani kolejność. Gdy
    // liczba się nie zgadza — chwyty z zapisu.
    final List<String> names = chords.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final int count = parts.fold(0, (sum, part) => sum + part.syl.lines.fold(0, (s, line) => s + line.chordNames.length));
    final bool shifted = names.length == count;

    final List<String> lineNums = content.lineNumStr.split('\n');
    int lineIdx = 0;
    int nameIdx = 0;
    // Odcień zmienia się z każdym chwytem, także między liniami: tekst przed
    // pierwszym chwytem linii ma odcień ostatniego chwytu linii wcześniej.
    bool lighter = true;
    final List<SylRow> rows = [];
    for(final (partIdx, part) in parts.indexed){
      if(partIdx > 0){
        rows.add((cells: const [], widths: const [], lighter: const [], pauseWidths: const [], indent: 0, lineNum: '', hasChords: false));
        lineIdx++;
      }
      for(final SylLine line in part.syl.lines){
        final int n = line.chordNames.length;
        final List<SylCell> cells = sylCells(line, shifted? names.sublist(nameIdx, nameIdx + n): null);
        nameIdx += n;
        final List<double> chordWidths = [
          for(final SylCell cell in cells)
            cell.chord == null? 0: _width(TextSpan(text: cell.chord, style: chordStyle), textScaler) + (isPause(cell)? 0: nudge),
        ];
        // Kropka pauzy na środku pod chwytem.
        final List<double> pauseWidths = [
          for(final (i, cell) in cells.indexed)
            isPause(cell)? max(dotWidth, chordWidths[i] + gap): 0,
        ];
        rows.add((
          cells: cells,
          widths: [
            for(final (i, cell) in cells.indexed)
              max(
                pauseWidths[i] + _width(TextSpan(text: textAfterPause(cell), style: textStyle), textScaler),
                cell.chord == null? 0: chordWidths[i] + (i < cells.length - 1 && pauseWidths[i] == 0? gap: 0),
              ),
          ],
          pauseWidths: pauseWidths,
          lighter: [
            for(final SylCell cell in cells)
              cell.chord == null? lighter: (lighter = !lighter),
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
  static double _width(TextSpan span, TextScaler textScaler){
    if(span.toPlainText().isEmpty) return 0;
    final TextPainter painter = TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final double width = painter.maxIntrinsicWidth;
    painter.dispose();
    return width;
  }

}

/// Tekst piosenki w formacie `syl`: mniejsze chwyty tuż nad sylabami, na
/// których wchodzą, przedłużenie głoski jako `_`, pauza jako gruba kropka.
/// Tekst, kropki i chwyty na zmianę w kolorze tekstu i [lighterColor] —
/// zmiana odcienia pokazuje, gdzie wchodzi następny chwyt. Linia bez
/// chwytów — sam tekst. Numer linii po prawej, jak
/// w starym formacie. Dotknięcie chwytów — [onChordsTap] (transpozycja),
/// jak kolumna chwytów w starym formacie.
class SylSongText extends StatelessWidget{

  /// Odstęp nad linią z chwytami (w ułamku rozmiaru czcionki) — chwyty
  /// bliżej swojej linii niż poprzedniej.
  static const double chordRowGap = 0.25;

  final SongContent content;
  /// Chwyty po transpozycji (`DisplayedSong.chords`).
  final String chords;
  final TextStyle textStyle;
  final TextStyle numStyle;
  /// Kolor co drugiego chwytu i jego tekstu.
  final Color lighterColor;
  final void Function()? onChordsTap;
  final void Function()? onChordsLongPress;

  const SylSongText(this.content, this.chords, {
    required this.textStyle,
    required this.numStyle,
    required this.lighterColor,
    this.onChordsTap,
    this.onChordsLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context){
    final SylSongLayout layout = SylSongLayout.of(content, chords, textStyle, MediaQuery.textScalerOf(context));
    final double fontSize = textStyle.fontSize ?? TextSizeProvider.defFontSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for(final (i, row) in layout.rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: row.hasChords && i > 0? chordRowGap*fontSize: 0),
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

  Widget _line(SylRow row, SylSongLayout layout){
    if(row.cells.isEmpty) return Text('', style: layout.textStyle);
    final double fontSize = layout.textStyle.fontSize ?? TextSizeProvider.defFontSize;
    TextStyle shade(TextStyle style, bool lighter) => lighter? style.copyWith(color: lighterColor): style;

    if(!row.hasChords)
      return Text(row.cells.map((c) => c.text).join(), style: shade(layout.textStyle, row.lighter.first), softWrap: false);

    // Bez interlinii nad tekstem — chwyt tuż nad sylabą.
    const TextHeightBehavior tight = TextHeightBehavior(applyHeightToFirstAscent: false);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for(final (i, cell) in row.cells.indexed)
          Builder(builder: (context){
            final TextStyle textStyle = shade(layout.textStyle, row.lighter[i]);
            final double pauseWidth = row.pauseWidths[i];
            final bool pause = pauseWidth > 0;
            return SizedBox(
              width: row.widths[i],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Na miejscu nad małymi literami, które zostawia wysokość czcionki.
                  Transform.translate(
                    offset: Offset(0, SylSongLayout.chordDrop*fontSize),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onChordsTap,
                      onLongPress: onChordsLongPress,
                      child: SizedBox(
                        width: pause? pauseWidth: row.widths[i],
                        child: Padding(
                          padding: EdgeInsets.only(left: pause? 0: SylSongLayout.chordNudge*fontSize),
                          child: Text(
                            cell.chord ?? '',
                            style: shade(layout.chordStyle, row.lighter[i]),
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
                                offset: Offset(0, SylSongLayout.pauseDrop*fontSize),
                                child: Icon(SylSongLayout.pauseIcon, size: SylSongLayout.pauseIconScale*fontSize, color: textStyle.color),
                              ),
                            ],
                          ),
                        ),
                        Text(SylSongLayout.textAfterPause(cell), style: textStyle, softWrap: false, overflow: TextOverflow.visible, textHeightBehavior: tight),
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
