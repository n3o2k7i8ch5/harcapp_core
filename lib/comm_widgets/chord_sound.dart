import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:harcapp_core/comm_classes/sample_player.dart';

import 'chord_voicing.dart';
import 'instrument_type.dart';
import 'strum_plan.dart';

/// Recordings of a real guitar, one per semitone (FluidR3 GM, MIT, see
/// assets/sounds/LICENSE.txt): folder and the MIDI range it covers. The
/// ukulele borrows the nylon guitar, the mandolin the steel one. They are
/// this package's assets, so their names carry its prefix.
const String _assets = 'packages/harcapp_core/assets/sounds/';
const String _guitarAssets = '${_assets}guitar_';

typedef _Range = ({String folder, int lowest, int highest});

const Map<InstrumentType, _Range> _recordings = {
  InstrumentType.GUITAR: (folder: 'guitar_steel', lowest: 40, highest: 88),
  InstrumentType.UKULELE: (folder: 'guitar_nylon', lowest: 59, highest: 86),
  InstrumentType.MANDOLIN: (folder: 'guitar_steel', lowest: 40, highest: 88),
};

/// The recording of [midi] on [instrument] and the playback speed that tunes
/// it (1 unless the note lies outside the recorded range).
@visibleForTesting
({String asset, double speed}) recordingOf(
  InstrumentType instrument,
  int midi,
) {
  final range = _recordings[instrument]!;
  final recorded = midi.clamp(range.lowest, range.highest);
  return (
    asset: '$_assets${range.folder}/$recorded.mp3',
    speed: pow(2, (midi - recorded) / 12).toDouble(),
  );
}

/// Plays chords and single strings of a fretted instrument. Re-plucking a
/// string damps the note it was ringing, as on a real one; a new strum damps
/// everything.
class ChordSound {
  ChordSound._();
  static final ChordSound instance = ChordSound._();

  /// Loudness of a string: a soft pick still sounds, a hard one is louder.
  static const double _minVolume = 0.2;
  static const double _velocityVolume = 0.4;

  /// A mandolin course is two strings, a hair apart in pitch and time, each
  /// quieter than a single string.
  static const double _courseVolume = 0.6;
  static const double _courseDetune = 0.0009;
  static const Duration _courseDelay = Duration(milliseconds: 3);

  /// Time between the chords of a progression.
  static const Duration progressionStep = Duration(milliseconds: 1600);

  /// How long the last chord of a progression rings.
  static const Duration _progressionTail = Duration(milliseconds: 2500);

  /// The strings plucked one by one, by the string.
  final Map<int, SoundRun> _strings = {};

  /// The strum or progression sounding.
  SoundRun? _piece;

  SamplePlayer get _player => SamplePlayer.instance;

  /// Why the last sound could not be played, null if it could.
  String? get lastError => _player.lastError;

  /// Loads the recordings of [v] ahead, so the first touch plays at once.
  void prepare(ChordVoicing v) {
    for (int s = 0; s < v.stringCount; s++)
      if (!v.isMuted(s))
        _player.load(recordingOf(v.instrument, v.midi(s)!).asset);
  }

  /// The sounds of one hit of a string: one note, or two for a mandolin course.
  List<ScoreNote> _notes(
    ChordVoicing v,
    StrumNote hit,
    Duration at, {
    Duration? length,
  }) {
    final (:asset, :speed) = recordingOf(v.instrument, v.midi(hit.string)!);
    final volume = _minVolume + _velocityVolume * hit.velocity;
    if (v.instrument != InstrumentType.MANDOLIN)
      return [
        ScoreNote(asset, at, volume: volume, speed: speed, length: length),
      ];
    return [
      for (final (delay, detune) in [
        (Duration.zero, 1 + _courseDetune),
        (_courseDelay, 1 - _courseDetune),
      ])
        ScoreNote(
          asset,
          at + delay,
          volume: volume * _courseVolume,
          speed: speed * detune,
          length: length,
        ),
    ];
  }

  /// One string, [velocity] 0..1; a muted string stays silent. False when it
  /// cannot sound, see [lastError].
  Future<bool> playString(ChordVoicing v, int string, {double velocity = 0.8}) {
    if (v.isMuted(string)) return Future.value(true);
    _strings.remove(string)?.stop();
    final run = _strings[string] = SoundRun();
    return run.play(
      _notes(
        v,
        StrumNote(string, Duration.zero, velocity.clamp(0.0, 1.0)),
        Duration.zero,
      ),
    );
  }

  /// The whole chord, stopping whatever sounds. [onStart] gets the plan of the
  /// strum when it begins to sound. False when it cannot sound, see
  /// [lastError].
  Future<bool> strum(
    ChordVoicing v,
    StrumStyle style, {
    void Function(List<StrumNote> plan)? onStart,
  }) {
    stop();
    final plan = strumPlan(v, style);
    final run = _piece = SoundRun();
    return run.play(
      [for (final hit in plan) ..._notes(v, hit, hit.at)],
      cues: [if (onStart != null) (Duration.zero, () => onStart(plan))],
    );
  }

  /// Plays [chords] one after another, one down-strum each, every string on
  /// the engine's clock; each chord rings until the next is strummed.
  /// [onChord] gets the index of the chord sounding and its plan; [onStopped]
  /// is called once, when the progression ends or is stopped. [step] is the
  /// time between chords. False when it cannot sound, see [lastError].
  Future<bool> playProgression(
    List<ChordVoicing> chords, {
    Duration step = progressionStep,
    void Function(int index, List<StrumNote> plan)? onChord,
    void Function()? onStopped,
  }) {
    stop();
    final run = _piece = SoundRun(onStopped: onStopped);
    final notes = <ScoreNote>[];
    final cues = <(Duration, void Function())>[];
    for (int i = 0; i < chords.length; i++) {
      final plan = strumPlan(chords[i], StrumStyle.down, seed: i);
      final at = step * i;
      final last = i == chords.length - 1;
      if (onChord != null) cues.add((at, () => onChord(i, plan)));
      for (final hit in plan)
        notes.addAll(
          _notes(
            chords[i],
            hit,
            at + hit.at,
            length: (last ? _progressionTail : step) - hit.at,
          ),
        );
    }
    return run.play(
      notes,
      cues: cues,
      end: step * (chords.length - 1) + _progressionTail,
    );
  }

  /// Damps every string still ringing and stops a progression.
  void stop() {
    _piece?.stop();
    _piece = null;
    for (final run in _strings.values) run.stop();
    _strings.clear();
  }

  /// Frees the loaded recordings.
  Future<void> release() async {
    stop();
    await _player.release(_guitarAssets);
  }
}
