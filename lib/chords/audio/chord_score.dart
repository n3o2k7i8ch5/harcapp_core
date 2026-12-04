import 'dart:math';

import 'package:harcapp_core/audio/playback.dart';

import '../model/chord_voicing.dart';
import '../model/instrument.dart';
import '../model/strum_plan.dart';

/// The recordings of a real guitar, one per semitone (FluidR3 GM, MIT, see
/// assets/sounds/LICENSE.txt), in this package's assets: their names carry
/// its prefix.
const String _assets = 'packages/harcapp_core/assets/sounds/';

/// The recording of [midi] on [instrument] and the playback speed that tunes
/// it (1 unless the note lies outside the recorded range).
({String asset, double speed}) recordingOf(
  InstrumentType instrument,
  int midi,
) {
  final range = instrument.recordings;
  final recorded = midi.clamp(range.lowest, range.highest);
  return (
    asset: '$_assets${range.folder}/$recorded.mp3',
    speed: pow(2, (midi - recorded) / 12).toDouble(),
  );
}

/// The recordings the strings of [v] sound.
Iterable<String> recordingsOf(ChordVoicing v) sync* {
  for (int s = 0; s < v.stringCount; s++)
    if (v.midi(s) case final midi?) yield recordingOf(v.instrument, midi).asset;
}

/// A string being hit: [string] of the chord [voicing].
class StringHit {
  final ChordVoicing voicing;
  final int string;

  const StringHit(this.voicing, this.string);
}

/// What a piece of chords sounds: its notes, when each string is hit and
/// each chord begins, and when it ends (when its notes have, if null).
class ChordScore {
  final List<ScoreNote> notes;
  final List<(Duration, StringHit)> hits;
  final List<Duration> chordStarts;
  final Duration? end;

  const ChordScore(
    this.notes, {
    required this.hits,
    this.chordStarts = const [Duration.zero],
    this.end,
  });
}

/// Loudness of a string: a soft pick still sounds, a hard one is louder.
const double _minVolume = 0.2;
const double _velocityVolume = 0.4;

/// How long the last chord of a progression rings.
const Duration _progressionTail = Duration(milliseconds: 2500);

/// The sounds of one hit of a string at [at]: one note, or two for a double
/// string.
List<ScoreNote> _notes(
  ChordVoicing v,
  StrumNote hit,
  Duration at, {
  Duration? length,
}) {
  final (:asset, :speed) = recordingOf(v.instrument, v.midi(hit.string)!);
  final volume = _minVolume + _velocityVolume * hit.velocity;
  final course = v.instrument.doubleStrings;
  if (course == null)
    return [ScoreNote(asset, at, volume: volume, speed: speed, length: length)];
  return [
    for (final (delay, detune) in [
      (Duration.zero, 1 + course.detune),
      (course.delay, 1 - course.detune),
    ])
      ScoreNote(
        asset,
        at + delay,
        volume: volume * course.volume,
        speed: speed * detune,
        length: length,
      ),
  ];
}

/// One string of [v], hit with [velocity] 0..1; it rings out.
ChordScore stringScore(ChordVoicing v, int string, double velocity) {
  final hit = StrumNote(string, Duration.zero, velocity.clamp(0.0, 1.0));
  return ChordScore(
    _notes(v, hit, Duration.zero),
    hits: [(Duration.zero, StringHit(v, string))],
  );
}

/// The whole chord [v], strummed or picked string by string; it rings out.
ChordScore strumScore(ChordVoicing v, StrumStyle style) {
  final plan = strumPlan(v, style);
  return ChordScore(
    [for (final hit in plan) ..._notes(v, hit, hit.at)],
    hits: [for (final hit in plan) (hit.at, StringHit(v, hit.string))],
  );
}

/// [chords] one after another, [step] apart, one down-strum each: a chord
/// rings until the next is strummed, the last one a while longer.
ChordScore progressionScore(List<ChordVoicing> chords, Duration step) {
  final notes = <ScoreNote>[];
  final hits = <(Duration, StringHit)>[];
  for (int i = 0; i < chords.length; i++) {
    final plan = strumPlan(chords[i], StrumStyle.down, seed: i);
    final at = step * i;
    final last = i == chords.length - 1;
    for (final hit in plan) {
      notes.addAll(
        _notes(
          chords[i],
          hit,
          at + hit.at,
          length: (last ? _progressionTail : step) - hit.at,
        ),
      );
      hits.add((at + hit.at, StringHit(chords[i], hit.string)));
    }
  }
  return ChordScore(
    notes,
    hits: hits,
    chordStarts: [for (int i = 0; i < chords.length; i++) step * i],
    end: step * (chords.length - 1) + _progressionTail,
  );
}
