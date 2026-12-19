import 'dart:math';

import 'chord_voicing.dart';

enum StrumStyle {
  /// Wszystkie struny jednym pociągnięciem kostki, od basowej.
  down,

  /// Wszystkie struny jednym pociągnięciem kostki z powrotem, od najcieńszej.
  up,

  /// Struna po strunie, od basowej.
  arpeggio,
}

/// Jedna struna uderzenia: kiedy jest uderzona i jak mocno (0..1).
class StrumNote {
  final int string;
  final Duration at;
  final double velocity;
  const StrumNote(this.string, this.at, this.velocity);
}

/// Czas między strunami granymi pojedynczo, w milisekundach; w uderzeniu
/// jest on cechą instrumentu, zob. [InstrumentType.strumSpacingMs].
const double _arpeggioSpacingMs = 230;

/// Jak ręka się waha: głośność i odstęp każdego uderzenia są skalowane o tyle.
const double _velocityJitter = 0.08;
const double _gapJitter = 0.3;

/// O ile cichsza jest każda kolejna struna uderzenia i jak głośno brzmią
/// szarpane struny arpeggia.
const double _strumFirstVelocity = 0.95;
const double _strumVelocityDrop = 0.04;
const double _arpeggioVelocity = 0.85;

/// Kiedy i jak mocno uderzana jest każda brzmiąca struna [v], lekko
/// nieregularnie jak prawdziwa ręka. W uderzeniu kostka wciąż potrzebuje czasu,
/// by przejść przez wytłumioną strunę; granie struna po strunie ją po prostu
/// pomija.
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
        // Kostka trochę zwalnia, przechodząc przez struny.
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
