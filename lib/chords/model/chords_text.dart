/// Chwyty piosenki: nazwy akordów rozdzielone odstępami, w liniach.
library;

import 'chord_notation.dart';

// Spacje i tabulatory (w całym tekście także nowe linie).
final RegExp _gap = RegExp(r'\s+');

Iterable<String> _names(String text) =>
    text.split(_gap).where((name) => name.isNotEmpty);

/// Nazwy akordów w [chords], po kolei.
List<String> splitChordNames(String chords) => _names(chords).toList();

/// [chords] przesunięte o [semitones] półtonów. Akord spoza zapisu śpiewnika
/// sprowadza do niego ([ChordSymbol.tryParseSimplified]), nie-akord (`x2`,
/// `|`) zostawia; odstępy w linii zwija do jednej spacji.
String transposeChords(String chords, int semitones) => chords
    .split('\n')
    .map(
      (line) =>
          _names(line).map((name) => transposeChord(name, semitones)).join(' '),
    )
    .join('\n');

/// Jeden akord [name] przesunięty o [semitones] półtonów — jak w
/// [transposeChords].
String transposeChord(String name, int semitones) =>
    ChordSymbol.tryParseSimplified(name)?.transposed(semitones).toString() ??
    name;
