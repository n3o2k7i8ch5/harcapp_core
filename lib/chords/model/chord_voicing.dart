import 'package:flutter/foundation.dart';

import 'chord.dart';
import 'chord_name.dart';
import 'instrument.dart';

/// Co faktycznie brzmi na każdej strunie, gdy gra się diagram akordu.
class ChordVoicing {
  final InstrumentType instrument;

  /// Bezwzględny próg na strunę (0 = pusta), `null` = wytłumiona.
  final List<int?> frets;

  const ChordVoicing(this.instrument, this.frets);

  /// Diagramy przechowują na strunę wciśnięty próg (0 = nic niewciśnięte)
  /// i próg barré. Nie mówią, które struny są wytłumione, więc tam, gdzie
  /// [InstrumentType.mutesForeignStrings], wytłumiane są puste struny obce
  /// akordowi i struny basowe poniżej jego prymy (x32010 dla C,
  /// xx0232 dla D).
  factory ChordVoicing.fromChord(Chord chord, InstrumentType instrument) {
    final open = instrument.openStringsMidi;
    final frets = <int?>[
      for (int i = 0; i < open.length; i++)
        chord.strings[i] != 0 ? chord.strings[i] : chord.bar,
    ];

    if (instrument.mutesForeignStrings) {
      final tones = chordPitchClasses(chord.name);
      if (tones != null)
        for (int i = 0; i < frets.length; i++)
          if (frets[i] == 0 && !tones.contains(open[i] % 12)) frets[i] = null;

      final root = rootPitchClass(chord.name);
      if (root != null) {
        final firstRoot = Iterable<int>.generate(frets.length).firstWhere(
          (i) => frets[i] != null && (open[i] + frets[i]!) % 12 == root,
          orElse: () => -1,
        );
        // Nigdy nie zostawiaj mniej niż trzech brzmiących strun.
        if (firstRoot > 0 && firstRoot <= frets.length - 3)
          for (int i = 0; i < firstRoot; i++) frets[i] = null;
      }
    }

    return ChordVoicing(instrument, List.unmodifiable(frets));
  }

  int get stringCount => frets.length;

  bool isMuted(int string) => frets[string] == null;

  /// Nuta MIDI [string], `null` jeśli jest wytłumiona.
  int? midi(int string) => switch (frets[string]) {
    null => null,
    final fret => instrument.openStringsMidi[string] + fret,
  };

  @override
  bool operator ==(Object other) =>
      other is ChordVoicing &&
      other.instrument == instrument &&
      listEquals(other.frets, frets);

  @override
  int get hashCode => Object.hash(instrument, Object.hashAll(frets));
}
