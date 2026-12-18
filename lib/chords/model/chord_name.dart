/// Nazwy akordów w polskiej notacji: `C`, `cis`, `Fis7`, `B` (Bb po
/// angielsku), `H` (B po angielsku), `h9`… Mała litera to moll.
library;

/// Dwanaście prym w zapisie śpiewnika, każda pod swoją wysokością (C = 0).
const List<String> chordRoots = [
  'C',
  'Cis',
  'D',
  'Dis',
  'E',
  'F',
  'Fis',
  'G',
  'Gis',
  'A',
  'B',
  'H',
];

/// Pryma o wysokości [pitchClass] (dowolna liczba całkowita, brana modulo
/// 12), małą literą dla akordu [minor].
String chordRootName(int pitchClass, {bool minor = false}) {
  final root = chordRoots[pitchClass % 12];
  return minor ? root.toLowerCase() : root;
}

// Litera prymy, znak chromatyczny (`s` nie jako początek `sus`) i reszta.
final RegExp _chordName = RegExp(r'^([A-Ha-h])(is|es|s(?!us))?(.*)$');

const Map<String, int> _naturals = {
  'c': 0,
  'd': 2,
  'e': 4,
  'f': 5,
  'g': 7,
  'a': 9,
  'b': 10,
  'h': 11,
};

/// Wysokość prymy akordu (C = 0); `null`, gdy [name] nie jest akordem.
/// Rozumie też bemole (`Es`, `as`).
int? rootPitchClass(String name) {
  final m = _chordName.firstMatch(name);
  if (m == null) return null;
  final accidental = switch (m.group(2)) {
    'is' => 1,
    'es' || 's' => -1,
    _ => 0,
  };
  return (_naturals[m.group(1)!.toLowerCase()]! + accidental) % 12;
}

/// Wysokości dźwięków akordu (C = 0): `6` dodaje sekstę, `7` septymę małą,
/// `9` septymę i nonę, `0` i `7+` septymę wielką (dwa zapisy tego samego
/// akordu w śpiewniku); `4` i `2` zastępują tercję kwartą lub sekundą
/// (zawieszony), `5` zostawia tylko prymę i kwintę, `+` podwyższa kwintę
/// (zwiększony), a `9+` to akord nonowy z podwyższoną kwintą. `null` dla
/// nieznanej nazwy i dla akordu molowego z `+`.
Set<int>? chordPitchClasses(String name) {
  final m = _chordName.firstMatch(name);
  final root = rootPitchClass(name);
  if (m == null || root == null) return null;
  final minor = m.group(1)! == m.group(1)!.toLowerCase();
  final third = minor ? 3 : 4;
  final Set<int>? intervals = switch (m.group(3)!) {
    '' => {0, third, 7},
    '6' => {0, third, 7, 9},
    '7' => {0, third, 7, 10},
    '9' => {0, third, 7, 10, 2},
    '0' || '7+' => {0, third, 7, 11},
    '4' => {0, 5, 7},
    '2' => {0, 2, 7},
    '5' => {0, 7},
    '+' when !minor => {0, 4, 8},
    '9+' when !minor => {0, 4, 8, 10, 2},
    _ => null,
  };
  if (intervals == null) return null;
  return {for (final i in intervals) (root + i) % 12};
}
