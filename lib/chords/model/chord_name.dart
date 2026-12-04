/// Reading chord names written in Polish notation: `C`, `cis`, `Fis7`,
/// `B` (= B flat), `H` (= B), `h9`... Lower case is minor.
library;

/// The twelve roots, spelled as the song book writes them, each at its pitch
/// class (C = 0).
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

/// The root at [pitchClass] (any whole number, taken round the twelve), in
/// lower case for a [minor] chord.
String chordRootName(int pitchClass, {bool minor = false}) {
  final root = chordRoots[pitchClass % 12];
  return minor ? root.toLowerCase() : root;
}

final RegExp _chordName = RegExp(r'^([A-Ha-h])(is|es|s)?(.*)$');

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

/// Pitch class (C = 0) of the chord's root, `null` if [name] is not a chord.
/// Flats are understood too (`Es`, `as`).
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

/// Pitch classes (C = 0) of the chord: `6` adds the sixth, `7` the minor
/// seventh, `9` the seventh and ninth, `0` and `7+` the major seventh (two
/// spellings of the same chord in the song book); `4` and `2` replace the third
/// with the fourth or the second (suspended), `5` leaves only root and fifth,
/// `+` raises the fifth (augmented) and `9+` is the ninth chord with it.
/// `null` for a name it does not understand, and for a minor chord with `+`.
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
