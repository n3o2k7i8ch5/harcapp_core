import 'dart:math';

import 'package:harcapp_core/audio/playback.dart';

import '../model/chord_voicing.dart';
import '../model/instrument.dart';
import '../model/strum_plan.dart';

/// Nagrania prawdziwej gitary, po jednym na półton (FluidR3 GM, MIT, zob.
/// assets/sounds/LICENSE.txt), w zasobach tego pakietu: ich nazwy mają jego
/// prefiks.
const String _assets = 'packages/harcapp_core/assets/sounds/';

/// Nagranie [midi] na [instrument] i prędkość odtwarzania, która je stroi
/// (1, chyba że nuta leży poza nagranym zakresem).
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

/// Nagrania, które brzmią na strunach [v].
Iterable<String> recordingsOf(ChordVoicing v) sync* {
  for (int s = 0; s < v.stringCount; s++)
    if (v.midi(s) case final midi?) yield recordingOf(v.instrument, midi).asset;
}

/// Uderzana struna: [string] akordu [voicing].
class StringHit {
  final ChordVoicing voicing;
  final int string;

  const StringHit(this.voicing, this.string);
}

/// Jak brzmi fragment akordów: jego nuty, kiedy uderzana jest każda struna
/// i zaczyna się każdy akord, oraz kiedy się kończy (gdy skończą się jego nuty,
/// jeśli null).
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

/// Głośność struny: miękkie szarpnięcie wciąż brzmi, mocne jest głośniejsze.
const double _minVolume = 0.2;
const double _velocityVolume = 0.4;

/// Jak długo wybrzmiewa ostatni akord progresji.
const Duration _progressionTail = Duration(milliseconds: 2500);

/// Dźwięki jednego uderzenia struny w [at]: jedna nuta, albo dwie przy
/// podwójnej strunie.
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

/// Jedna struna [v], uderzona z [velocity] 0..1; wybrzmiewa.
ChordScore stringScore(ChordVoicing v, int string, double velocity) {
  final hit = StrumNote(string, Duration.zero, velocity.clamp(0.0, 1.0));
  return ChordScore(
    _notes(v, hit, Duration.zero),
    hits: [(Duration.zero, StringHit(v, string))],
  );
}

/// Cały akord [v], uderzony lub grany struna po strunie; wybrzmiewa.
ChordScore strumScore(ChordVoicing v, StrumStyle style) {
  final plan = strumPlan(v, style);
  return ChordScore(
    [for (final hit in plan) ..._notes(v, hit, hit.at)],
    hits: [for (final hit in plan) (hit.at, StringHit(v, hit.string))],
  );
}

/// [chords] jeden po drugim, co [step], każdy jednym uderzeniem w dół: akord
/// brzmi do uderzenia następnego, ostatni nieco dłużej.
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
