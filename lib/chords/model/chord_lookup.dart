import 'chord.dart';
import 'instrument.dart';

/// Końcówki, dla których instrument nie ma diagramów, jako wzorce.
final Map<InstrumentType, RegExp> _missing = {
  for (final i in InstrumentType.values)
    if (i.missingExtensions case final pattern?) i: RegExp(pattern),
};

/// Nazwa, pod którą [instrument] ma diagram akordu [name]: ukulele i
/// mandolina nie mają niektórych rozszerzeń, więc są one odrzucane (`C7` to
/// `C` na ukulele).
String chordNameOn(String name, InstrumentType instrument) =>
    switch (_missing[instrument]) {
      null => name,
      final missing => name.replaceAll(missing, ''),
    };

/// Diagramy (palcowania) akordu o nazwie [name] na [instrument], zwykły
/// pierwszy; pusta lista, gdy brak.
List<Chord> chordVariants(String name, InstrumentType instrument) =>
    instrument.diagramsOf(chordNameOn(name, instrument));

/// Nazwy akordów zapisane w [chords] (rozdzielone spacjami i liniami), po kolei.
List<String> splitChordNames(String chords) => [
  for (final name in chords.split(RegExp(r'\s+')))
    if (name.isNotEmpty) name,
];

/// Diagramy akordów zapisanych w [chords], po kolei, dla [instrument];
/// nazwa bez diagramu jest pomijana.
List<Chord> chordDiagramsFor(String chords, InstrumentType instrument) => [
  for (final name in splitChordNames(chords))
    ...chordVariants(name, instrument).take(1),
];
