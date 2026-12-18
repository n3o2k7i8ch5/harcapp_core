/// Notacja akordów śpiewnika: `C`, `cis`, `Fis7`, `B` (angielskie Bb), `H`
/// (angielskie B), `h9`… Mała litera to moll. Nazwa akordu to tekst
/// (`cis7`), a [ChordSymbol] to jej rozbiór.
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

/// Pryma o wysokości [pitchClass] (modulo 12), małą literą dla [minor].
String chordRootName(int pitchClass, {bool minor = false}) {
  final root = chordRoots[pitchClass % 12];
  return minor ? root.toLowerCase() : root;
}

/// Litera prymy, wielka lub mała (regexp).
const rootLetterPattern = '[A-Ha-h]';

/// Litera prymy, która przyjmuje krzyżyk `is` (regexp; E, A, B, H — nie).
const sharpableRootLetterPattern = '[CDFGcdfg]';

/// Końcówka po prymie (regexp): cyfra (`7`), `+` (zwiększony) albo oba
/// (`7+`). Sam `+` tylko w durze.
const extensionPattern = r'(?:\d\+?|\+)';

const _minorExtensionPattern = r'\d\+?';

/// Wzorzec (bez kotwic) akordu śpiewnika: pryma z [chordRoots], potem
/// opcjonalnie końcówka (`C`, `cis7`, `Fis9+`, `C+`). To forma zapisu: `C8`
/// pasuje, choć [ChordSymbol.pitchClasses] takiej końcówki nie zna.
/// [sharp] to wzorzec krzyżyka zamiast `is`.
String chordSymbolPattern({String sharp = 'is'}) =>
    '(?:(?:[CDFG](?:$sharp)?|[EABH])$extensionPattern?'
    '|(?:[cdfg](?:$sharp)?|[eabh])(?:$_minorExtensionPattern)?)';

final RegExp _songbookChord = RegExp('^${chordSymbolPattern()}\$');

// Litera prymy, znak chromatyczny (`s` nie jako początek `sus`) i reszta.
final RegExp _chordParts = RegExp(r'^([A-Ha-h])(is|es|s(?!us))?(.*)$');

// Moll zapisany literą `m` (`Am`, `Esm7`), ale nie `maj` (`Amaj7`).
final RegExp _mMinor = RegExp(r'^m(?!aj)');

final RegExp _majorExtension = RegExp('^$extensionPattern\$');
final RegExp _minorExtension = RegExp('^$_minorExtensionPattern\$');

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

/// Akord w zapisie śpiewnika: pryma, dur lub moll i końcówka.
class ChordSymbol {
  /// Wysokość prymy (C = 0).
  final int rootPitchClass;

  /// Moll (w zapisie: pryma małą literą).
  final bool minor;

  /// Końcówka po prymie (`7`, `9+`, `+`) albo pusta.
  final String extension;

  const ChordSymbol._(
    this.rootPitchClass, {
    required this.minor,
    this.extension = '',
  });

  /// Akord zapisany według [chordSymbolPattern]; `null` dla innej nazwy.
  static ChordSymbol? tryParse(String name) =>
      _songbookChord.hasMatch(name) ? tryParseSimplified(name) : null;

  /// [name] sprowadzona do zapisu śpiewnika: bemol jako krzyżyk (`Es7` →
  /// `Dis7`), moll z `m` małą literą (`Am7` → `a7`), końcówka spoza
  /// śpiewnika odrzucona (`Dadd11` → `D`). Zapisu `#` i `b` (`F#`, `Eb`) nie
  /// rozumie. `null`, gdy [name] nie zaczyna się od prymy (`x2`, `|`).
  static ChordSymbol? tryParseSimplified(String name) {
    final parts = _chordParts.firstMatch(name);
    if (parts == null) return null;
    final letter = parts.group(1)!;
    var rest = parts.group(3)!;

    var minor = letter == letter.toLowerCase();
    if (_mMinor.hasMatch(rest)) {
      minor = true;
      rest = rest.substring(1);
    }

    final accidental = switch (parts.group(2)) {
      'is' => 1,
      'es' || 's' => -1,
      _ => 0,
    };
    final extension = minor ? _minorExtension : _majorExtension;
    return ChordSymbol._(
      (_naturals[letter.toLowerCase()]! + accidental) % 12,
      minor: minor,
      extension: extension.hasMatch(rest) ? rest : '',
    );
  }

  /// Ten akord przesunięty o [semitones] półtonów.
  ChordSymbol transposed(int semitones) => ChordSymbol._(
    (rootPitchClass + semitones) % 12,
    minor: minor,
    extension: extension,
  );

  /// Wysokości dźwięków akordu (C = 0): `6` dodaje sekstę, `7` septymę małą,
  /// `9` septymę i nonę, `0` i `7+` septymę wielką (dwa zapisy w śpiewniku);
  /// `4` i `2` zastępują tercję kwartą lub sekundą, `5` zostawia prymę
  /// i kwintę, `+` podwyższa kwintę. `null` dla innej końcówki (`C8`) i dla
  /// molowego z `+`.
  Set<int>? get pitchClasses {
    final third = minor ? 3 : 4;
    final Set<int>? intervals = switch (extension) {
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
    return {for (final i in intervals) (rootPitchClass + i) % 12};
  }

  /// Nazwa w zapisie śpiewnika (`cis7`).
  @override
  String toString() => chordRootName(rootPitchClass, minor: minor) + extension;
}
