// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import '../chords/model/chords_text.dart';

/// Gdzie wchodzą chwyty jednego nawiasu w zapisie `inline`.
enum InlineChordPlace{
  /// Za nawiasem litera: chwyt wchodzi razem z tą głoską (`o[B]statni`).
  onChar,
  /// Za nawiasem `_`: chwyt wchodzi w środku przeciąganej głoski sprzed
  /// nawiasu (`re[F]_js`, `źle[a]_`).
  prolonged,
  /// Nawias ze spacją (albo początkiem, końcem linii) przed i po: pauza,
  /// kiedy nikt nie śpiewa (`rejs [a d]`).
  pause,
}

/// Znacznik chwytów: jeden nawias zapisu `inline` — chwyty [names]
/// w kolejności grania, w miejscu [offset] tekstu linii ([InlineLine.text]):
/// - [InlineChordPlace.onChar] — znak, z którym wchodzą;
/// - [InlineChordPlace.prolonged] — zaraz za przeciąganą głoską;
/// - [InlineChordPlace.pause] — miejsce pauzy: przed tekstem, który po niej idzie
///   (na końcu linii — długość tekstu).
final class InlineChordMark{

  final List<String> names;
  final InlineChordPlace place;
  final int offset;

  const InlineChordMark(this.names, this.place, this.offset);

  @override
  bool operator ==(Object other) =>
      other is InlineChordMark && other.place == place && other.offset == offset && _listEquals(other.names, names);

  @override
  int get hashCode => Object.hash(place, offset, Object.hashAll(names));

  @override
  String toString() => 'InlineChordMark($names, ${place.name}, $offset)';

}

/// Linia zapisu `inline`: tekst bez znaczników ([text]) i znaczniki chwytów
/// w nim ([chordMarks], w kolejności linii). Zasady zapisu: `songs/FORMATS.md`,
/// w skrócie — chwyt wchodzi na znaku zaraz za nawiasem; `_` za nawiasem
/// to przedłużenie głoski sprzed nawiasu; nawias otoczony spacjami to pauza;
/// chwyty z jednego miejsca w jednym nawiasie (`[F C]`).
final class InlineLine{

  /// Tekst do śpiewania: bez nawiasów i `_`; pauza zabiera jedną spację
  /// obok siebie, więc nie zostają podwójne.
  final String text;
  final List<InlineChordMark> chordMarks;

  const InlineLine(this.text, [this.chordMarks = const []]);

  /// Chwyty linii po kolei, oddzielone spacją — jak w kolumnie chwytów
  /// formatu `column`.
  String get chords => chordMarks.expand((mark) => mark.names).join(' ');

  /// Linia z zapisu `inline`. Zły zapis — [FormatException] z nazwą funkcji
  /// i miejscem w linii.
  factory InlineLine.parse(String line){
    Never fail(int at, String message) =>
        throw FormatException('InlineLine.parse: $message', line, at);

    final StringBuffer text = StringBuffer();
    final List<InlineChordMark> marks = [];
    // Miejsce w [line] spacji zabranej przez ostatnią pauzę — nie ma jej w tekście.
    int takenSpace = -1;
    int i = 0;
    while(i < line.length){
      final String c = line[i];
      if(c == ']') fail(i, '„]” bez „[”');
      if(c == '_') fail(i, '„_” nie zaraz za nawiasem');
      if(c != '['){
        text.write(c);
        i++;
        continue;
      }

      final int close = line.indexOf(']', i);
      if(close < 0) fail(i, 'nawias bez „]”');
      final String inside = line.substring(i + 1, close);
      if(inside.contains('[')) fail(i, 'nawias w nawiasie');
      final List<String> names = inside.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
      if(names.isEmpty) fail(i, 'pusty nawias');

      final String? before = i == 0? null: line[i - 1];
      final String? after = close + 1 < line.length? line[close + 1]: null;
      if(before == ']' || after == '[') fail(i, 'dwa nawiasy obok siebie — chwyty z jednego miejsca w jednym nawiasie, np. [G C2]');

      final InlineChordPlace place;
      if(after == '_'){
        if(before == '_') fail(i, 'dwa nawiasy na jednym przedłużeniu — chwyty w jednym nawiasie, np. [F C]_');
        if(before == null || before == ' ') fail(i, '„_” bez głoski do przedłużenia');
        place = InlineChordPlace.prolonged;
      }else if(before == null || before == ' '){
        place = after == null || after == ' '? InlineChordPlace.pause: InlineChordPlace.onChar;
      }else if(after == null || after == ' '){
        fail(i, 'nawias przyklejony do końca słowa — „[…]_” (zmiana w trakcie głoski) albo „ […]” (po zamilknięciu)');
      }else
        place = InlineChordPlace.onChar;

      int next = close + 1;
      if(place == InlineChordPlace.prolonged) next++;
      else if(place == InlineChordPlace.pause){
        // Pauza zabiera spację za sobą, a na końcu linii (także przed
        // spacją, która go kończy) — przed sobą.
        final bool atLineEnd = after == null || (after == ' ' && next + 1 == line.length);
        if(atLineEnd){
          next = line.length;
          if(before == ' ' && takenSpace != i - 1) _dropLastChar(text);
        }else if(after == ' '){
          takenSpace = next;
          next++;
        }
      }
      marks.add(InlineChordMark(names, place, text.length));
      i = next;
    }

    final InlineLine result = InlineLine(text.toString(), marks);
    for(int k = 1; k < marks.length; k++)
      if(_placeOrder(marks[k - 1]).compareTo(_placeOrder(marks[k])) >= 0)
        fail(0, 'dwa nawiasy w jednym miejscu — chwyty w jednym nawiasie, np. [a d]');
    return result;
  }

  /// Zapis `inline` linii — odwrotność [InlineLine.parse].
  String encode(){
    final StringBuffer out = StringBuffer();
    int at = 0;
    for(final InlineChordMark c in chordMarks){
      out.write(text.substring(at, c.offset));
      at = c.offset;
      final String bracket = '[${c.names.join(' ')}]';
      switch(c.place){
        case InlineChordPlace.onChar: out.write(bracket);
        case InlineChordPlace.prolonged: out.write('${bracket}_');
        case InlineChordPlace.pause:
          if(text.isEmpty) out.write(bracket);
          else if(c.offset == text.length) out.write(' $bracket');
          else out.write('$bracket ');
      }
    }
    out.write(text.substring(at));
    return out.toString();
  }

  @override
  bool operator ==(Object other) =>
      other is InlineLine && other.text == text && _listEquals(other.chordMarks, chordMarks);

  @override
  int get hashCode => Object.hash(text, Object.hashAll(chordMarks));

  @override
  String toString() => 'InlineLine(${encode()})';

}

/// Kolejność nawiasów w jednym miejscu tekstu: przedłużenie kończy głoskę
/// przed miejscem, pauza idzie po nim, a chwyt na znaku — z następnym znakiem.
(int, int) _placeOrder(InlineChordMark c) => (c.offset, switch(c.place){
  InlineChordPlace.prolonged => 0,
  InlineChordPlace.pause => 1,
  InlineChordPlace.onChar => 2,
});

extension on (int, int){
  int compareTo((int, int) other) =>
      $1 != other.$1? $1.compareTo(other.$1): $2.compareTo(other.$2);
}

void _dropLastChar(StringBuffer buffer){
  final String s = buffer.toString();
  buffer..clear()..write(s.substring(0, s.length - 1));
}

/// Część piosenki w zapisie `inline`: linie z chwytami przy sylabach. Tekst
/// i chwyty formatu `column` ([text], [chords]) wyliczone z linii — nic nie
/// jest zapisane dwa razy.
final class InlineBlock{

  final List<InlineLine> lines;

  const InlineBlock(this.lines);

  /// Część z zapisu `inline` (linie rozdzielone `\n`). Zły zapis —
  /// [FormatException] z numerem linii.
  factory InlineBlock.parse(String encoded){
    final List<InlineLine> lines = [];
    for(final (i, line) in encoded.split('\n').indexed)
      try {
        lines.add(InlineLine.parse(line));
      } on FormatException catch(e){
        throw FormatException('InlineBlock.parse: linia ${i + 1}: ${e.message}', line, e.offset);
      }
    return InlineBlock(lines);
  }

  String encode() => lines.map((line) => line.encode()).join('\n');

  /// Tekst bez znaczników, linia w linię z zapisem.
  String get text => lines.map((line) => line.text).join('\n');

  /// Chwyty formatu `column`: chwyty linii po kolei, oddzielone spacją, linia
  /// w linię z [text] (pauza na końcu linii zostaje w tej linii).
  String get chords => lines.map((line) => line.chords).join('\n');

  @override
  bool operator ==(Object other) => other is InlineBlock && _listEquals(other.lines, lines);

  @override
  int get hashCode => Object.hashAll(lines);

}

/// Fragment linii do pokazania: chwyt (albo nic) nad kawałkiem tekstu.
/// [pause] — chwyt w pauzie: przed tekstem miejsce na znak pauzy.
typedef InlineCell = ({String? chord, String text, bool pause});

/// Znak przedłużenia głoski na ekranie.
const String kInlineProlongMark = '_';

/// Linia [line] do pokazania chwytów nad sylabami: kawałki tekstu, każdy
/// z chwytem, który wchodzi na jego początku (pierwszy kawałek bywa bez).
/// Przedłużenie pokazane jako [kInlineProlongMark] z chwytem nad nim, pauza —
/// osobny kawałek ([InlineCell.pause]) na każdy chwyt; spacja przed pauzą
/// znika, odstęp po obu stronach daje znak pauzy. Chwyty przesunięte
/// o [chordShift] półtonów ([transposeChord]); bez przesunięcia — tak, jak je
/// zapisano.
List<InlineCell> inlineCells(InlineLine line, {int chordShift = 0}){
  String name(String original) => chordShift == 0? original: transposeChord(original, chordShift);

  final String text = line.text;
  final List<InlineCell> cells = [];
  String? chord;
  bool pause = false;
  final StringBuffer piece = StringBuffer();
  void cut(String? nextChord, {bool nextPause = false}){
    if(piece.isNotEmpty || chord != null) cells.add((chord: chord, text: piece.toString(), pause: pause));
    piece.clear();
    chord = nextChord;
    pause = nextPause;
  }

  int at = 0;
  for(final InlineChordMark c in line.chordMarks){
    piece.write(text.substring(at, c.offset));
    at = c.offset;
    final List<String> names = [for(final n in c.names) name(n)];
    switch(c.place){
      case InlineChordPlace.onChar:
        cut(names.join(' '));
      case InlineChordPlace.prolonged:
        cut(names.join(' '));
        piece.write(kInlineProlongMark);
      case InlineChordPlace.pause:
        if(piece.toString().endsWith(' ')) _dropLastChar(piece);
        for(final String n in names) cut(n, nextPause: true);
    }
  }
  piece.write(text.substring(at));
  cut(null);
  return cells;
}

bool _listEquals(List a, List b){
  if(a.length != b.length) return false;
  for(int i=0; i<a.length; i++)
    if(a[i] != b[i]) return false;
  return true;
}
