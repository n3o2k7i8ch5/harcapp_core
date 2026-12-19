/// Chwyty w postaci, którą da się porównać bez względu na tonację i na
/// kolejność zwrotek: sekwencja akordów, a z niej zbiór par sąsiednich.
///
/// Notacja jak w śpiewniku: wielka litera to dur, mała — moll, `is`
/// podwyższa, `es`/`s` obniża, `B` to B♭, a `H` to B. Zapis angielski
/// (`Am`, `Em7`) też przechodzi. Co nie wygląda na akord („x2”, „|”), znika.
library;

import 'normalize.dart' show isWhitespace;

/// Rodzaje z dopiskiem, które mają stały numer. Reszta idzie przez skrót
/// napisu — liczy się tylko to, żeby ten sam dopisek dawał ten sam numer.
const Map<String, int> _knownSuffixIds = <String, int>{
  '': 0,
  '7': 1,
  '7+': 2,
  '0': 3,
  '2': 4,
  '4': 5,
  '5': 6,
  '6': 7,
  '9': 8,
  '11': 9,
  'sus2': 10,
  'sus4': 11,
  'maj7': 12,
  'dim': 13,
  'aug': 14,
  '+': 15,
};

/// Półton (0..11) dla liter `a`..`h` (`0x61`..`0x68`).
const List<int> _rootPitches = <int>[9, 10, 0, 2, 4, 5, 7, 11];

String _stripBrackets(String token) {
  bool hasBracket = false;
  for (int i = 0; i < token.length; i++) {
    final int c = token.codeUnitAt(i);
    if (c == 0x28 || c == 0x29 || c == 0x5b || c == 0x5d) {
      hasBracket = true;
      break;
    }
  }
  if (!hasBracket) return token;
  final StringBuffer buf = StringBuffer();
  for (int i = 0; i < token.length; i++) {
    final int c = token.codeUnitAt(i);
    if (c != 0x28 && c != 0x29 && c != 0x5b && c != 0x5d) {
      buf.writeCharCode(c);
    }
  }
  return buf.toString();
}

/// Akord jako liczba: `dźwięk * 64 + rodzaj * 2 + moll`. `null`, gdy to nie akord.
int? parseChord(String token) {
  String t = _stripBrackets(token);
  final int slash = t.indexOf('/');
  if (slash > 0) t = t.substring(0, slash); // bas (`D/Fis`) nie zmienia akordu
  final int len = t.length;
  if (len == 0) return null;

  final int c0 = t.codeUnitAt(0);
  bool minor;
  int lower;
  if (c0 >= 0x41 && c0 <= 0x48) {
    minor = false;
    lower = c0 + 32;
  } else if (c0 >= 0x61 && c0 <= 0x68) {
    minor = true;
    lower = c0;
  } else {
    return null;
  }
  int pitch = _rootPitches[lower - 0x61];

  // Sprawdzenie jak w `RegExp`: kropka w `(.*)` nie dopasowuje końca linii.
  for (int i = 1; i < len; i++) {
    final int c = t.codeUnitAt(i);
    if (c == 0x0a || c == 0x0d || c == 0x2028 || c == 0x2029) return null;
  }

  // `es`/`s` przed `us` to nie bemol, tylko `sus` (`Esus4`, `Asus2`).
  int idx = 1;
  if (idx + 1 < len && t.codeUnitAt(idx) == 0x69 && t.codeUnitAt(idx + 1) == 0x73) {
    pitch += 1;
    idx += 2;
  } else if (idx + 1 < len &&
      t.codeUnitAt(idx) == 0x65 &&
      t.codeUnitAt(idx + 1) == 0x73 &&
      !(idx + 3 < len && t.codeUnitAt(idx + 2) == 0x75 && t.codeUnitAt(idx + 3) == 0x73)) {
    pitch -= 1;
    idx += 2;
  } else if (idx < len &&
      t.codeUnitAt(idx) == 0x73 &&
      !(idx + 2 < len && t.codeUnitAt(idx + 1) == 0x75 && t.codeUnitAt(idx + 2) == 0x73)) {
    pitch -= 1;
    idx += 1;
  }

  int quality = 0;
  if (idx < len) {
    if (t.codeUnitAt(idx) == 0x6d &&
        !(idx + 2 < len && t.codeUnitAt(idx + 1) == 0x61 && t.codeUnitAt(idx + 2) == 0x6a)) {
      minor = true;
      idx++;
    }
    if (idx < len) {
      final String suffix = t.substring(idx);
      final int? known = _knownSuffixIds[suffix];
      quality = known ?? (16 + suffix.hashCode % 16);
    }
  }
  return (pitch % 12) * 64 + quality * 2 + (minor ? 1 : 0);
}

int _shift(int chord, int by) => ((chord ~/ 64 + by) % 12) * 64 + chord % 64;

const int _pairBase = 12 * 64;

/// Pary sąsiednich akordów **w obrębie części** (części rozdziela pusta
/// linia). Przesunięty refren czy inna kolejność zwrotek ich nie zmieniają —
/// para na styku dwóch części zależałaby właśnie od kolejności — inna
/// harmonia tak. Pojedynczy akord to „para” sam ze sobą, żeby część na
/// jednym chwycie też miała z czym się porównać.
Set<int> chordPairs(String chords) {
  final Set<int> out = <int>{};
  final int len = chords.length;
  int partCount = 0;
  int prev = -1;
  int lineStart = 0;
  bool afterNewline = false;

  void finishPart() {
    if (partCount == 1) out.add(prev * _pairBase + prev);
    partCount = 0;
    prev = -1;
  }

  while (lineStart <= len) {
    int lineEnd = chords.indexOf('\n', lineStart);
    final bool hasNewline = lineEnd >= 0;
    if (!hasNewline) lineEnd = len;

    // Pusta linia (`\n[ \t]*\n`) rozdziela części piosenki.
    bool isPartBreak = afterNewline && hasNewline;
    if (isPartBreak) {
      for (int i = lineStart; i < lineEnd; i++) {
        final int c = chords.codeUnitAt(i);
        if (c != 0x20 && c != 0x09) {
          isPartBreak = false;
          break;
        }
      }
    }

    if (isPartBreak) {
      finishPart();
    } else {
      int i = lineStart;
      while (i < lineEnd) {
        while (i < lineEnd && isWhitespace(chords.codeUnitAt(i))) {
          i++;
        }
        if (i >= lineEnd) break;
        final int start = i;
        while (i < lineEnd && !isWhitespace(chords.codeUnitAt(i))) {
          i++;
        }
        final int? c = parseChord(chords.substring(start, i));
        if (c != null) {
          if (partCount > 0) out.add(prev * _pairBase + c);
          prev = c;
          partCount++;
        }
      }
    }

    if (!hasNewline) break;
    afterNewline = true;
    lineStart = lineEnd + 1;
  }

  finishPart();
  return out;
}

/// Najlepsze dopasowanie par [a] do par [b] w 12 transpozycjach: Jaccard
/// i o ile półtonów trzeba przesunąć [a], żeby wyszło [b].
({double similarity, int shift}) matchChordPairs(Set<int> a, Set<int> b) {
  if (a.isEmpty || b.isEmpty) return (similarity: 0, shift: 0);
  var best = -1.0, bestShift = 0;
  for (var k = 0; k < 12; k++) {
    var shared = 0;
    for (final p in a) {
      final shifted = _shift(p ~/ _pairBase, k) * _pairBase + _shift(p % _pairBase, k);
      if (b.contains(shifted)) shared++;
    }
    final j = shared / (a.length + b.length - shared);
    if (j > best + 1e-9) {
      best = j;
      bestShift = k;
    }
  }
  return (similarity: best, shift: bestShift);
}
