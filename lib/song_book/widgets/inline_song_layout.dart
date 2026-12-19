import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';

import '../inline_chords.dart';
import '../song_content.dart';
import '../song_map_keys.dart';
import '../song_text.dart';

/// Kawałek linii ([InlineCell]) ułożony do pokazania: szerokość, odcień
/// (`lighter` — co drugi chwyt jaśniej) i szerokość miejsca na znak pauzy
/// przed tekstem (`pauseWidth`, 0 — kawałek bez pauzy).
typedef InlineCellLayout = ({InlineCell cell, double width, bool lighter, double pauseWidth});

/// Wiersz tekstu piosenki w formacie `inline` do pokazania (bez kawałków —
/// pusta linia między częściami).
typedef InlineRow = ({List<InlineCellLayout> cells, double indent, String lineNum, bool hasChords});

/// Układ piosenki w formacie `inline` z chwytami nad sylabami: dla każdej linii
/// kawałki tekstu, każdy z chwytem, który wchodzi na jego początku, i ich
/// szerokości. Kawałek jest szeroki na tekst albo na chwyt z odstępem, więc
/// chwyty nie nachodzą na siebie, a tekst rozsuwa się tylko tam, gdzie
/// trzeba. Ten sam układ rysuje `InlineSongText` i mierzy dopasowanie czcionki
/// do ekranu (`TextSizeProvider`).
class InlineSongLayout{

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

  /// Znak pauzy na ekranie: mała nutka.
  static const IconData pauseIcon = MdiIcons.musicNoteEighth;

  /// Rozmiar nutki pauzy (w ułamku rozmiaru czcionki).
  static const double pauseIconScale = 0.7;

  /// Odstęp z każdej strony nutki pauzy (w ułamku rozmiaru czcionki).
  static const double pausePad = 0.25;

  /// Obniżenie nutki pauzy (w ułamku rozmiaru czcionki) — na środek
  /// małych liter.
  static const double pauseDrop = 0.05;

  final List<InlineRow> rows;
  final TextStyle textStyle;
  final TextStyle chordStyle;
  /// Rozmiar czcionki tekstu na ekranie (ze skalą tekstu systemu) — od niego
  /// odstępy i nutka pauzy, żeby rosły razem z tekstem.
  final double em;

  InlineSongLayout._(this.rows, this.textStyle, this.chordStyle, this.em);

  /// Styl chwytów nad tekstem [textStyle] (z rozmiarem czcionki): mniejszy,
  /// pogrubiony, bez interlinii.
  static TextStyle chordStyleOf(TextStyle textStyle) => textStyle.copyWith(
    fontSize: _fontSizeOf(textStyle)*chordScale,
    fontWeight: FontWeight.bold,
    height: 1,
  );

  static double _fontSizeOf(TextStyle textStyle) =>
      textStyle.fontSize ?? (throw ArgumentError('InlineSongLayout: styl tekstu bez rozmiaru czcionki'));

  /// Układ treści [content] (w formacie `inline`, inaczej — [StateError])
  /// z chwytami przesuniętymi o [chordShift] półtonów (transpozycja,
  /// `SongUserState.chordShift`).
  factory InlineSongLayout.of(SongContent content, int chordShift, TextStyle textStyle, TextScaler textScaler){
    final List<InlineSongPart> parts = content.inlineParts ??
        (throw StateError('InlineSongLayout.of: piosenka nie jest w formacie inline'));
    final TextStyle chordStyle = chordStyleOf(textStyle);
    final double em = textScaler.scale(_fontSizeOf(textStyle));
    final double gap = chordGap*em;
    final double nudge = chordNudge*em;
    final double noteWidth = (pauseIconScale + 2*pausePad)*em;
    final double tabWidth = _width(TextSpan(text: kSongTabChar, style: textStyle), textScaler);

    final List<String> lineNums = content.lineNumStr.split('\n');
    int lineIdx = 0;
    // Odcień zmienia się z każdym chwytem, także między liniami: tekst przed
    // pierwszym chwytem linii ma odcień ostatniego chwytu linii wcześniej.
    bool lighter = true;
    final List<InlineRow> rows = [];
    for(final (partIdx, part) in parts.indexed){
      if(partIdx > 0){
        rows.add((cells: const [], indent: 0, lineNum: '', hasChords: false));
        lineIdx++;
      }
      for(final InlineLine line in part.block.lines){
        final List<InlineCell> cells = inlineCells(line, chordShift: chordShift);
        rows.add((
          cells: [
            for(final (i, cell) in cells.indexed)
              _cellLayout(cell,
                isLast: i == cells.length - 1,
                lighter: cell.chord == null? lighter: (lighter = !lighter),
                chordWidth: cell.chord == null? 0: _width(TextSpan(text: cell.chord, style: chordStyle), textScaler),
                textWidth: _width(TextSpan(text: cell.text, style: textStyle), textScaler),
                gap: gap, nudge: nudge, noteWidth: noteWidth,
              ),
          ],
          indent: part.shifted? tabWidth: 0,
          lineNum: lineIdx < lineNums.length? lineNums[lineIdx]: '',
          hasChords: line.chordMarks.isNotEmpty,
        ));
        lineIdx++;
      }
    }
    return InlineSongLayout._(rows, textStyle, chordStyle, em);
  }

  /// Kawałek [cell]: chwyt nad sylabą (przesunięty o [nudge], z odstępem [gap]
  /// przed następnym chwytem) albo nad nutką pauzy, na jej środku (miejsce na
  /// nutkę nie węższe niż chwyt z odstępem).
  static InlineCellLayout _cellLayout(InlineCell cell, {
    required bool isLast,
    required bool lighter,
    required double chordWidth,
    required double textWidth,
    required double gap,
    required double nudge,
    required double noteWidth,
  }){
    final double pauseWidth = cell.pause? max(noteWidth, chordWidth + gap): 0;
    final double chordRoom = cell.chord == null || cell.pause? 0: chordWidth + nudge + (isLast? 0: gap);
    return (cell: cell, width: max(pauseWidth + textWidth, chordRoom), lighter: lighter, pauseWidth: pauseWidth);
  }

  /// Szerokość najszerszej linii (z wcięciem).
  double get width => rows.fold(0.0, (w, row) => max(w, row.indent + row.cells.fold(0.0, (a, c) => a + c.width)));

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
