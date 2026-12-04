import 'package:flutter/foundation.dart';

import 'chord.dart';
import 'chord_name.dart';
import 'instrument.dart';

/// What each string actually sounds when a chord diagram is played.
class ChordVoicing {
  final InstrumentType instrument;

  /// Absolute fret per string (0 = open), `null` = muted.
  final List<int?> frets;

  const ChordVoicing(this.instrument, this.frets);

  /// The diagrams store, per string, the fret pressed (0 = nothing pressed)
  /// and the barré fret. They do not say which strings are muted, so where
  /// the [InstrumentType.mutesForeignStrings] open strings foreign to the
  /// chord and the bass strings below its root are muted (x32010 for C,
  /// xx0232 for D).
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
        // Never leave fewer than three strings sounding.
        if (firstRoot > 0 && firstRoot <= frets.length - 3)
          for (int i = 0; i < firstRoot; i++) frets[i] = null;
      }
    }

    return ChordVoicing(instrument, List.unmodifiable(frets));
  }

  int get stringCount => frets.length;

  bool isMuted(int string) => frets[string] == null;

  /// MIDI note of [string], `null` if it is muted.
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
