import 'chord.dart';

/// Nagrania, z których gra instrument: folder i zakres MIDI, dla którego
/// ma po jednym nagraniu na półton.
typedef Recordings = ({String folder, int lowest, int highest});

/// Jak brzmią względem siebie dwie struny chóru: odrobinę różnią się
/// wysokością ([detune]) i czasem ([delay]), każda [volume] razy głośności pojedynczej struny.
typedef DoubleStrings = ({double detune, Duration delay, double volume});

/// Instrumenty z progami, dla których rysuje się i gra diagramy akordów, ze
/// wszystkim, czym się różnią.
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
    // Zwykły akord, dodane dźwięki (septyma wielka w obu zapisach
    // śpiewnika), zawieszone, goła kwinta, zwiększone.
    chordExtensions: ['', '6', '7', '0', '7+', '9', '2', '4', '5', '+', '9+'],
    missingExtensions: null,
    diagrams: _guitarDiagrams,
  ),
  UKULELE(
    openStringsMidi: [67, 60, 64, 69], // G4 C4 E4 A4: re-entrant, wysokie G
    displayName: 'Ukulele',
    displayNameGenitive: 'Ukulele',
    shortLabel: 'UKULELE',
    // Gitara nylonowa: ukulele ma swoje struny.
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
    // Gitara stalowa: mandolina też ma metalowe struny.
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

  /// Wysokość (MIDI) każdej pustej struny, w kolejności `Chord.strings`:
  /// pierwsza jest struna, którą uderzenie w dół trafia najpierw.
  final List<int> openStringsMidi;

  /// Nazwa pokazywana użytkownikowi i jej dopełniacz ("chwyty do gitary").
  final String displayName;
  final String displayNameGenitive;

  /// Krótka etykieta wielkimi literami.
  final String shortLabel;

  /// Nagrania, które grają jej struny.
  final Recordings recordings;

  /// Null, gdy każda struna jest pojedyncza; inaczej jak różnią się dwie struny chóru.
  final DoubleStrings? doubleStrings;

  /// Czas między strunami uderzenia w dół, w milisekundach: kostka
  /// dłużej przechodzi przez cieńsze struny małego instrumentu.
  final double strumSpacingMs;

  /// Czy akord wytłumia puste struny obce jemu i basowe
  /// struny poniżej jego prymy, jak robią gitarzyści (x32010 dla C).
  final bool mutesForeignStrings;

  /// Ile strun basowych jest owiniętych.
  final int woundStrings;

  /// Końcówki nazw akordów, dla których ma diagramy, w kolejności, w jakiej
  /// są wymienione: najpierw zwykły akord, potem rozszerzenia, rodzina po rodzinie.
  final List<String> chordExtensions;

  /// Wzorzec końcówek, dla których nie ma diagramów, odrzucanych z nazwy akordu
  /// (ukulele gra `C` za `C7`); null, gdy ma je wszystkie.
  final String? missingExtensions;

  final List<Chord> Function(String name) _diagrams;

  int get stringCount => openStringsMidi.length;

  /// Diagramy akordu o dokładnie takiej nazwie [name], zwykły pierwszy.
  List<Chord> diagramsOf(String name) => _diagrams(name);

  /// Następny, w kółko do pierwszego po ostatnim.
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

/// Instrument zapisany jako [value] (zob. [instrumentTypeToInt]); gitara dla
/// wartości, która żadnym nie jest.
InstrumentType intToTstrumentType(int value) =>
    value >= 0 && value < InstrumentType.values.length
        ? InstrumentType.values[value]
        : InstrumentType.GUITAR;
