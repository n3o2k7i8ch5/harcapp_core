import 'chord.dart';
import 'chords_text.dart';
import 'instrument.dart';

final Map<InstrumentType, RegExp> _missing = {
  for (final i in InstrumentType.values)
    if (i.missingExtensions case final pattern?) i: RegExp(pattern),
};

/// Nazwa diagramu akordu [name] na [instrument], bez końcówek, których
/// instrument nie ma (`C7` to `C` na ukulele).
String chordNameOn(String name, InstrumentType instrument) =>
    switch (_missing[instrument]) {
      null => name,
      final missing => name.replaceAll(missing, ''),
    };

/// Diagramy (palcowania) akordu o nazwie [name] na [instrument], zwykły
/// pierwszy; pusta lista, gdy brak.
List<Chord> chordVariants(String name, InstrumentType instrument) =>
    instrument.diagramsOf(chordNameOn(name, instrument));

/// Diagramy akordów zapisanych w [chords], po kolei, dla [instrument];
/// nazwa bez diagramu jest pomijana.
List<Chord> chordDiagramsFor(String chords, InstrumentType instrument) => [
  for (final name in splitChordNames(chords))
    ...chordVariants(name, instrument).take(1),
];
