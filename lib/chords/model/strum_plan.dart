import 'dart:math';

import 'chord_voicing.dart';

enum StrumStyle {
  /// All strings in one stroke of the pick, bass first.
  down,

  /// All strings in one stroke of the pick back, treble first.
  up,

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

/// Time between the strings picked one by one, in milliseconds; a strum's
/// is the instrument's, see [InstrumentType.strumSpacingMs].
const double _arpeggioSpacingMs = 230;

/// How the hand varies: each hit's loudness and gap are scaled by up to this.
const double _velocityJitter = 0.08;
const double _gapJitter = 0.3;

/// How much quieter each next string of a strum is hit, and how loud the
/// plucked strings of an arpeggio are.
const double _strumFirstVelocity = 0.95;
const double _strumVelocityDrop = 0.04;
const double _arpeggioVelocity = 0.85;

/// When and how hard each sounding string of [v] is hit, slightly irregular
/// like a real hand. In a strum the pick still takes time to cross a
/// muted string; picking string by string just skips it.
List<StrumNote> strumPlan(ChordVoicing v, StrumStyle style, {int seed = 0}) {
  final rnd = Random(seed);
  final double spacingMs = switch (style) {
    StrumStyle.arpeggio => _arpeggioSpacingMs,
    StrumStyle.down || StrumStyle.up => v.instrument.strumSpacingMs,
  };
  final bool stroke = style != StrumStyle.arpeggio;

  final plan = <StrumNote>[];
  double ms = 0;
  for (int i = 0; i < v.stringCount; i++) {
    final s = style == StrumStyle.up ? v.stringCount - 1 - i : i;
    if (v.isMuted(s)) {
      if (stroke) ms += spacingMs;
      continue;
    }
    final velocity = stroke
        // The pick slows down a little as it goes across.
        ? _strumFirstVelocity - _strumVelocityDrop * i
        : _arpeggioVelocity;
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
