// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

/// Gdzie wchodzą chwyty jednego nawiasu w zapisie `syl`.
enum SylPlace{
  /// Za nawiasem litera: chwyt wchodzi razem z tą głoską (`o[B]statni`).
  onChar,
  /// Za nawiasem `_`: chwyt wchodzi w środku przeciąganej głoski sprzed
  /// nawiasu (`re[F]_js`, `źle[a]_`).
  prolonged,
  /// Nawias ze spacją (albo początkiem, końcem linii) przed i po: pauza,
  /// kiedy nikt nie śpiewa (`rejs [a d]`).
  pause,
}

/// Chwyty jednego nawiasu: w kolejności grania, w miejscu [offset] tekstu
/// linii ([SylLine.text]):
/// - [SylPlace.onChar] — znak, z którym wchodzą;
/// - [SylPlace.prolonged] — zaraz za przeciąganą głoską;
/// - [SylPlace.pause] — miejsce pauzy: przed tekstem, który po niej idzie
///   (na końcu linii — długość tekstu).
final class SylChords{

  final List<String> chords;
  final SylPlace place;
  final int offset;

  const SylChords(this.chords, this.place, this.offset);

  @override
  bool operator ==(Object other) =>
      other is SylChords && other.place == place && other.offset == offset && _listEquals(other.chords, chords);

  @override
  int get hashCode => Object.hash(place, offset, Object.hashAll(chords));

  @override
  String toString() => 'SylChords($chords, ${place.name}, $offset)';

}

/// Linia zapisu `syl`: tekst bez znaczników ([text]) i chwyty w nim
/// ([chords], w kolejności linii). Zasady zapisu: `FORMAT.md` akordomatu,
/// w skrócie — chwyt wchodzi na znaku zaraz za nawiasem; `_` za nawiasem
/// to przedłużenie głoski sprzed nawiasu; nawias otoczony spacjami to pauza;
/// chwyty z jednego miejsca w jednym nawiasie (`[F C]`).
final class SylLine{

  /// Tekst do śpiewania: bez nawiasów i `_`; pauza zabiera jedną spację
  /// obok siebie, więc nie zostają podwójne.
  final String text;
  final List<SylChords> chords;

  const SylLine(this.text, [this.chords = const []]);

  /// Chwyty linii po kolei — jak w kolumnie chwytów starego formatu.
  Iterable<String> get chordNames => chords.expand((c) => c.chords);

  /// Linia z zapisu `syl`. Zły zapis — [FormatException] z nazwą funkcji
  /// i miejscem w linii.
  factory SylLine.parse(String line){
    Never fail(int at, String message) =>
        throw FormatException('SylLine.parse: $message', line, at);

    final StringBuffer text = StringBuffer();
    final List<SylChords> chords = [];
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
      final List<String> names = inside.split(' ').where((s) => s.isNotEmpty).toList();
      if(names.isEmpty) fail(i, 'pusty nawias');

      final String? before = i == 0? null: line[i - 1];
      final String? after = close + 1 < line.length? line[close + 1]: null;
      if(before == ']' || after == '[') fail(i, 'dwa nawiasy obok siebie — chwyty z jednego miejsca w jednym nawiasie, np. [G C2]');

      final SylPlace place;
      if(after == '_'){
        if(before == '_') fail(i, 'dwa nawiasy na jednym przedłużeniu — chwyty w jednym nawiasie, np. [F C]_');
        if(before == null || before == ' ') fail(i, '„_” bez głoski do przedłużenia');
        place = SylPlace.prolonged;
      }else if(before == null || before == ' '){
        place = after == null || after == ' '? SylPlace.pause: SylPlace.onChar;
      }else if(after == null || after == ' '){
        fail(i, 'nawias przyklejony do końca słowa — „[…]_” (zmiana w trakcie głoski) albo „ […]” (po zamilknięciu)');
      }else
        place = SylPlace.onChar;

      int next = close + 1;
      if(place == SylPlace.prolonged) next++;
      else if(place == SylPlace.pause){
        // Pauza zabiera spację za sobą, a na końcu linii — przed sobą.
        if(after == ' ') next++;
        else if(before == ' ') _dropLastChar(text);
      }
      chords.add(SylChords(names, place, text.length));
      i = next;
    }

    final SylLine result = SylLine(text.toString(), chords);
    for(int k = 1; k < chords.length; k++)
      if(_placeOrder(chords[k - 1]).compareTo(_placeOrder(chords[k])) >= 0)
        fail(0, 'dwa nawiasy w jednym miejscu — chwyty w jednym nawiasie, np. [a d]');
    return result;
  }

  /// Zapis `syl` linii — odwrotność [SylLine.parse].
  String toSyl(){
    final StringBuffer out = StringBuffer();
    int at = 0;
    for(final SylChords c in chords){
      out.write(text.substring(at, c.offset));
      at = c.offset;
      final String bracket = '[${c.chords.join(' ')}]';
      switch(c.place){
        case SylPlace.onChar: out.write(bracket);
        case SylPlace.prolonged: out.write('${bracket}_');
        case SylPlace.pause:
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
      other is SylLine && other.text == text && _listEquals(other.chords, chords);

  @override
  int get hashCode => Object.hash(text, Object.hashAll(chords));

  @override
  String toString() => 'SylLine(${toSyl()})';

}

/// Kolejność nawiasów w jednym miejscu tekstu: przedłużenie kończy głoskę
/// przed miejscem, pauza idzie po nim, a chwyt na znaku — z następnym znakiem.
(int, int) _placeOrder(SylChords c) => (c.offset, switch(c.place){
  SylPlace.prolonged => 0,
  SylPlace.pause => 1,
  SylPlace.onChar => 2,
});

extension on (int, int){
  int compareTo((int, int) other) =>
      $1 != other.$1? $1.compareTo(other.$1): $2.compareTo(other.$2);
}

void _dropLastChar(StringBuffer buffer){
  final String s = buffer.toString();
  buffer..clear()..write(s.substring(0, s.length - 1));
}

/// Część piosenki w zapisie `syl`: linie z chwytami przy sylabach. Tekst
/// i chwyty starego formatu ([text], [chords]) wyliczone z linii — nic nie
/// jest zapisane dwa razy.
final class SylText{

  final List<SylLine> lines;

  const SylText(this.lines);

  /// Część z zapisu `syl` (linie rozdzielone `\n`). Zły zapis —
  /// [FormatException] z numerem linii.
  factory SylText.parse(String syl){
    final List<SylLine> lines = [];
    for(final (i, line) in syl.split('\n').indexed)
      try {
        lines.add(SylLine.parse(line));
      } on FormatException catch(e){
        throw FormatException('SylText.parse: linia ${i + 1}: ${e.message}', line, e.offset);
      }
    return SylText(lines);
  }

  String toSyl() => lines.map((line) => line.toSyl()).join('\n');

  /// Tekst bez znaczników, linia w linię z zapisem.
  String get text => lines.map((line) => line.text).join('\n');

  /// Chwyty starego formatu: chwyty linii po kolei, oddzielone spacją, linia
  /// w linię z [text] (pauza na końcu linii zostaje w tej linii).
  String get chords => lines.map((line) => line.chordNames.join(' ')).join('\n');

  @override
  bool operator ==(Object other) => other is SylText && _listEquals(other.lines, lines);

  @override
  int get hashCode => Object.hashAll(lines);

}

/// Fragment linii do pokazania: chwyt (albo nic) nad kawałkiem tekstu.
typedef SylCell = ({String? chord, String text});

/// Znak pauzy na ekranie — jeden na chwyt w pauzie.
const String kSylPauseMark = '·';
/// Znak przedłużenia głoski na ekranie.
const String kSylProlongMark = '_';

/// Linia [line] do pokazania chwytów nad sylabami: kawałki tekstu, każdy
/// z chwytem, który wchodzi na jego początku (pierwszy kawałek bywa bez).
/// Przedłużenie pokazane jako [kSylProlongMark] z chwytem nad nim, pauza —
/// [kSylPauseMark] na każdy chwyt. Nazwy chwytów z [names] (np. po
/// transpozycji), po kolei, gdy podane; inaczej z linii.
List<SylCell> sylCells(SylLine line, [List<String>? names]){
  final Iterator<String>? shifted = names?.iterator;
  String name(String original) => shifted != null && shifted.moveNext()? shifted.current: original;

  final String text = line.text;
  final List<SylCell> cells = [];
  String? chord;
  final StringBuffer piece = StringBuffer();
  void cut(String? nextChord){
    if(piece.isNotEmpty || chord != null) cells.add((chord: chord, text: piece.toString()));
    piece.clear();
    chord = nextChord;
  }

  int at = 0;
  for(final SylChords c in line.chords){
    piece.write(text.substring(at, c.offset));
    at = c.offset;
    final List<String> group = [for(final n in c.chords) name(n)];
    switch(c.place){
      case SylPlace.onChar:
        cut(group.join(' '));
      case SylPlace.prolonged:
        cut(group.join(' '));
        piece.write(kSylProlongMark);
      case SylPlace.pause:
        for(final String n in group){
          if(piece.isNotEmpty && !piece.toString().endsWith(' ')) piece.write(' ');
          else if(piece.isEmpty && cells.isNotEmpty && !cells.last.text.endsWith(' ')) piece.write(' ');
          cut(n);
          piece.write(kSylPauseMark);
        }
        if(at < text.length && text[at] != ' ') piece.write(' ');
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
