import 'chord.dart';

/// The recordings an instrument plays from: the folder, and the MIDI range it
/// has one recording per semitone for.
typedef Recordings = ({String folder, int lowest, int highest});

/// How the two strings of a course sound against each other: a hair apart in
/// pitch ([detune]) and time ([delay]), each [volume] times a single string.
typedef DoubleStrings = ({double detune, Duration delay, double volume});

/// The fretted instruments the chord diagrams are drawn and played for, with
/// all that differs between them.
enum InstrumentType {
  GUITAR(
    openStringsMidi: [40, 45, 50, 55, 59, 64], // E2 A2 D3 G3 H3 E4
    displayName: 'Gitara',
    displayNameGenitive: 'Gitary',
    shortLabel: 'GITARA',
    recordings: (folder: 'guitar_steel', lowest: 40, highest: 88),
    doubleStrings: null,
    strumSpacingMs: 15,
    mutesForeignStrings: true,
    woundStrings: 3,
    // The plain chord, the added notes (the major seventh in both of the song
    // book's spellings), the suspended, the bare fifth, the augmented.
    chordExtensions: ['', '6', '7', '0', '7+', '9', '2', '4', '5', '+', '9+'],
    missingExtensions: null,
    diagrams: _guitarDiagrams,
  ),
  UKULELE(
    openStringsMidi: [67, 60, 64, 69], // G4 C4 E4 A4: re-entrant, high G
    displayName: 'Ukulele',
    displayNameGenitive: 'Ukulele',
    shortLabel: 'UKULELE',
    // The nylon guitar: the ukulele has its strings.
    recordings: (folder: 'guitar_nylon', lowest: 59, highest: 86),
    doubleStrings: null,
    strumSpacingMs: 18,
    mutesForeignStrings: false,
    woundStrings: 0,
    chordExtensions: [''],
    missingExtensions: r'[0-9+]',
    diagrams: _ukuleleDiagrams,
  ),
  MANDOLIN(
    openStringsMidi: [55, 62, 69, 76], // G3 D4 A4 E5
    displayName: 'Mandolina',
    displayNameGenitive: 'Mandoliny',
    shortLabel: 'MANDO',
    // The steel guitar: the mandolin has metal strings too.
    recordings: (folder: 'guitar_steel', lowest: 40, highest: 88),
    doubleStrings: (
      detune: 0.0009,
      delay: Duration(milliseconds: 3),
      volume: 0.6,
    ),
    strumSpacingMs: 18,
    mutesForeignStrings: false,
    woundStrings: 0,
    chordExtensions: ['', '6', '7'],
    missingExtensions: r'[1234589+]',
    diagrams: _mandolinDiagrams,
  );

  const InstrumentType({
    required this.openStringsMidi,
    required this.displayName,
    required this.displayNameGenitive,
    required this.shortLabel,
    required this.recordings,
    required this.doubleStrings,
    required this.strumSpacingMs,
    required this.mutesForeignStrings,
    required this.woundStrings,
    required this.chordExtensions,
    required this.missingExtensions,
    required List<Chord> Function(String name) diagrams,
  }) : _diagrams = diagrams;

  /// The pitch (MIDI) of each open string, in the order of `Chord.strings`:
  /// the string a down-strum hits first comes first.
  final List<int> openStringsMidi;

  /// The name shown to the user, and its genitive ("chwyty do gitary").
  final String displayName;
  final String displayNameGenitive;

  /// A short, upper-case label.
  final String shortLabel;

  /// The recordings its strings play.
  final Recordings recordings;

  /// Null when each string is single; else how the two of a course differ.
  final DoubleStrings? doubleStrings;

  /// Time between the strings of a down-strum, in milliseconds: the pick
  /// takes longer to cross the thinner strings of a small instrument.
  final double strumSpacingMs;

  /// Whether a chord mutes the open strings foreign to it and the bass
  /// strings below its root, as guitar players do (x32010 for C).
  final bool mutesForeignStrings;

  /// How many of the bass strings are wound.
  final int woundStrings;

  /// The endings of the chord names it has diagrams for, in the order they
  /// are listed: the plain chord first, then its extensions, kin by kin.
  final List<String> chordExtensions;

  /// A pattern of the endings it has no diagrams for, dropped from a chord's
  /// name (a ukulele plays `C` for `C7`); null when it has them all.
  final String? missingExtensions;

  final List<Chord> Function(String name) _diagrams;

  int get stringCount => openStringsMidi.length;

  /// The diagrams of the chord called exactly [name], the usual one first.
  List<Chord> diagramsOf(String name) => _diagrams(name);

  /// The next one, round to the first after the last.
  InstrumentType get next => values[(index + 1) % values.length];
}

List<Chord> _guitarDiagrams(String name) =>
    GChord.chordDrawableMap[name] ?? const [];

List<Chord> _ukuleleDiagrams(String name) => [
  if (UChord.chordDrawableMap[name] case final chord?) chord,
];

List<Chord> _mandolinDiagrams(String name) => [
  if (MChord.chordDrawableMap[name] case final chord?) chord,
];

int instrumentTypeToInt(InstrumentType type) => type.index;

/// The instrument stored as [value] (see [instrumentTypeToInt]); the guitar for
/// a value that is none.
InstrumentType intToTstrumentType(int value) =>
    value >= 0 && value < InstrumentType.values.length
        ? InstrumentType.values[value]
        : InstrumentType.GUITAR;
