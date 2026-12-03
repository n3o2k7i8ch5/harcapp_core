/// The fretted instruments the chord diagrams are drawn and played for.
enum InstrumentType {
  GUITAR([40, 45, 50, 55, 59, 64]), // E2 A2 D3 G3 H3 E4
  UKULELE([67, 60, 64, 69]), // G4 C4 E4 A4: re-entrant, the G is high
  MANDOLIN([55, 62, 69, 76]); // G3 D4 A4 E5

  /// The pitch (MIDI) of each open string, in the order of `Chord.strings`:
  /// the string a down-strum hits first comes first.
  final List<int> openStringsMidi;

  const InstrumentType(this.openStringsMidi);

  int get stringCount => openStringsMidi.length;

  String get name => switch (this) {
    InstrumentType.GUITAR => 'Gitara',
    InstrumentType.UKULELE => 'Ukulele',
    InstrumentType.MANDOLIN => 'Mandolina',
  };

  String get nameDopelniacz => switch (this) {
    InstrumentType.GUITAR => 'Gitary',
    InstrumentType.UKULELE => 'Ukulele',
    InstrumentType.MANDOLIN => 'Mandoliny',
  };

  /// The next one, round to the first after the last.
  InstrumentType get next => values[(index + 1) % values.length];
}

int instrumentTypeToInt(InstrumentType type) => type.index;

/// The instrument stored as [value] (see [instrumentTypeToInt]); the guitar for
/// a value that is none.
InstrumentType intToTstrumentType(int value) =>
    value >= 0 && value < InstrumentType.values.length
        ? InstrumentType.values[value]
        : InstrumentType.GUITAR;
