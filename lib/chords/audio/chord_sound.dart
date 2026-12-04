import 'dart:async';

import 'package:harcapp_core/audio/playback.dart';
import 'package:harcapp_core/audio/sample_player.dart';

import '../model/chord_voicing.dart';
import '../model/strum_plan.dart';
import 'chord_score.dart';

/// Plays chords and single strings of a fretted instrument. Re-plucking a
/// string damps the note it was ringing, as on a real one; a new strum or
/// progression cuts off everything. Each string hit is told on [hits], so
/// what shows the chord can light it.
class ChordSound {
  ChordSound([SamplePlayer? player]) : player = player ?? SamplePlayer.instance;

  static final ChordSound instance = ChordSound();

  final SamplePlayer player;

  final StreamController<StringHit> _hits = StreamController.broadcast();

  /// The strings plucked one by one and still ringing, by the string.
  final Map<int, Playback> _strings = {};

  /// The strum or progression sounding.
  Playback? _nowPlaying;

  /// Every string as it is hit, whatever plays it.
  Stream<StringHit> get hits => _hits.stream;

  /// Keeps the recordings of [v] loaded, so a touch plays at once.
  SampleLease hold(ChordVoicing v) => player.hold(recordingsOf(v));

  /// One string, [velocity] 0..1; a muted string stays silent.
  Playback playString(ChordVoicing v, int string, {double velocity = 0.8}) {
    if (v.isMuted(string)) return _play(const ChordScore([], hits: []));
    _strings.remove(string)?.cutOff();
    final playback = _strings[string] = _play(stringScore(v, string, velocity));
    playback.done.then((_) {
      if (identical(_strings[string], playback)) _strings.remove(string);
    });
    return playback;
  }

  /// The whole chord, strummed or picked string by string.
  Playback strum(ChordVoicing v, StrumStyle style) {
    _cutOffAll();
    return _nowPlaying = _play(strumScore(v, style));
  }

  /// Plays [chords] one after another, [step] apart, one down-strum each,
  /// every string on the engine's clock; each chord rings until the next is
  /// strummed. [onChord] gets the index of the chord as it begins to sound.
  /// [failureMessage] tells the user it cannot play, see [Playback].
  Playback playProgression(
    List<ChordVoicing> chords, {
    required Duration step,
    void Function(int index)? onChord,
    String? failureMessage,
  }) {
    _cutOffAll();
    return _nowPlaying = _play(
      progressionScore(chords, step),
      onChord: onChord,
      failureMessage: failureMessage,
    );
  }

  /// Damps every string still ringing and stops a strum or progression.
  void stop() {
    _nowPlaying?.stop();
    _nowPlaying = null;
    for (final string in [..._strings.values]) string.stop();
  }

  void _cutOffAll() {
    _nowPlaying?.cutOff();
    _nowPlaying = null;
    for (final string in [..._strings.values]) string.cutOff();
  }

  Playback _play(
    ChordScore score, {
    void Function(int index)? onChord,
    String? failureMessage,
  }) => Playback(
    Score(
      score.notes,
      cues: [
        // A chord begins before its strings light up.
        if (onChord != null)
          for (int i = 0; i < score.chordStarts.length; i++)
            (score.chordStarts[i], () => onChord(i)),
        for (final (at, hit) in score.hits) (at, () => _hits.add(hit)),
      ],
      end: score.end,
    ),
    player: player,
    failureMessage: failureMessage,
  );
}
