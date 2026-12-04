import 'chord.dart';
import 'instrument.dart';

/// The endings each instrument has no diagrams for, as patterns.
final Map<InstrumentType, RegExp> _missing = {
  for (final i in InstrumentType.values)
    if (i.missingExtensions case final pattern?) i: RegExp(pattern),
};

/// The name under which [instrument] has a diagram of the chord [name]: the
/// ukulele and mandolin lack some extensions, so those are dropped (`C7` is
/// `C` on a ukulele).
String chordNameOn(String name, InstrumentType instrument) =>
    switch (_missing[instrument]) {
      null => name,
      final missing => name.replaceAll(missing, ''),
    };

/// The diagrams (fingerings) of the chord called [name] on [instrument], the
/// usual one first; empty when there is none.
List<Chord> chordVariants(String name, InstrumentType instrument) =>
    instrument.diagramsOf(chordNameOn(name, instrument));

/// The chord names written in [chords] (separated by spaces and lines), in order.
List<String> splitChordNames(String chords) => [
  for (final name in chords.split(RegExp(r'\s+')))
    if (name.isNotEmpty) name,
];

/// The diagrams of the chords written in [chords], in order, for [instrument];
/// a name with no diagram is skipped.
List<Chord> chordDiagramsFor(String chords, InstrumentType instrument) => [
  for (final name in splitChordNames(chords))
    ...chordVariants(name, instrument).take(1),
];
