import 'dart:math';

import 'chord_voicing.dart';
import 'instrument_type.dart';

enum StrumStyle {
  /// All strings in one stroke of the pick, bass first.
  down,

  /// One string after another, bass first.
  arpeggio,
}

/// One string of a strum: when it is hit and how hard (0..1).
class StrumNote {
  final int string;
  final Duration at;
  final double velocity;
  const StrumNote(this.string, this.at, this.velocity);
}

/// Time between the strings of a strum, in milliseconds: the pick takes
/// longer to cross the thinner strings of a ukulele or mandolin.
const double _arpeggioSpacingMs = 230;
const double _guitarSpacingMs = 15;
const double _smallInstrumentSpacingMs = 18;

/// How the hand varies: each hit's loudness and gap are scaled by up to this.
const double _velocityJitter = 0.08;
const double _gapJitter = 0.3;

/// How much quieter each next string of a down-strum is hit, and how loud the
/// plucked strings of an arpeggio are.
const double _strumFirstVelocity = 0.95;
const double _strumVelocityDrop = 0.04;
const double _arpeggioVelocity = 0.85;

/// When and how hard each sounding string of [v] is hit, slightly irregular
/// like a real hand. In a down-strum the pick still takes time to cross a
/// muted string; picking string by string just skips it.
List<StrumNote> strumPlan(ChordVoicing v, StrumStyle style, {int seed = 0}) {
  final rnd = Random(seed);
  final double spacingMs = switch (style) {
    StrumStyle.arpeggio => _arpeggioSpacingMs,
    StrumStyle.down =>
      v.instrument == InstrumentType.GUITAR
          ? _guitarSpacingMs
          : _smallInstrumentSpacingMs,
  };

  final plan = <StrumNote>[];
  double ms = 0;
  for (int s = 0; s < v.stringCount; s++) {
    if (v.isMuted(s)) {
      if (style == StrumStyle.down) ms += spacingMs;
      continue;
    }
    final velocity = switch (style) {
      // The pick slows down a little as it goes across.
      StrumStyle.down => _strumFirstVelocity - _strumVelocityDrop * s,
      StrumStyle.arpeggio => _arpeggioVelocity,
    };
    plan.add(
      StrumNote(
        s,
        Duration(microseconds: (ms * 1000).round()),
        velocity * (1 - _velocityJitter + _velocityJitter * rnd.nextDouble()),
      ),
    );
    ms += spacingMs * (1 - _gapJitter / 2 + _gapJitter * rnd.nextDouble());
  }
  return plan;
}
