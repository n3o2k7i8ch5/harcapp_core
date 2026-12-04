import 'dart:async';

import 'audio_engine.dart';
import 'sample_player.dart';

/// One sound of a [Score]: [asset] sounding [at] after the start.
class ScoreNote {
  const ScoreNote(
    this.asset,
    this.at, {
    this.volume = 1,
    this.speed = 1,
    this.length,
    this.fade = SamplePlayer.defaultFade,
  });

  final String asset;
  final Duration at;
  final double volume;

  /// Retunes the recording: 2 is an octave up.
  final double speed;

  /// How long it sounds before it fades out over [fade]; to the end of the
  /// recording when null. A long [fade] lets a note ring into the next one.
  final Duration? length;
  final Duration fade;
}

/// A piece to play: its [notes], [cues] called at their times after the
/// start, and its [end], by default when the last note has faded.
class Score {
  final List<ScoreNote> notes;
  final List<(Duration, void Function())> cues;
  final Duration? end;

  const Score(this.notes, {this.cues = const [], this.end});
}

/// How a [Playback] ended.
sealed class PlaybackEnd {
  const PlaybackEnd();
}

/// It played to its end.
final class PlaybackFinished extends PlaybackEnd {
  const PlaybackFinished();
}

/// It was stopped, by whoever started it.
final class PlaybackStopped extends PlaybackEnd {
  const PlaybackStopped();
}

/// Another sound took its place.
final class PlaybackCutOff extends PlaybackEnd {
  const PlaybackCutOff();
}

/// It could not sound, for the [reason] given.
final class PlaybackFailed extends PlaybackEnd {
  final String reason;
  const PlaybackFailed(this.reason);
}

/// A [Score] playing: every sound on the engine's clock, the cues on time.
/// It ends once, in one of the ways of [PlaybackEnd]: ending, it silences what
/// still sounds (also what has not started yet) and calls no more cues.
/// Failing, it is also told on [SamplePlayer.failures], with the
/// [failureMessage] for the user if given.
class Playback {
  Playback(this.score, {SamplePlayer? player, this.failureMessage})
    : _player = player ?? SamplePlayer.instance {
    _lease = _player.hold(score.notes.map((n) => n.asset));
    _start();
  }

  final Score score;

  /// What to tell the user if it cannot play, before the reason; a general
  /// message when null.
  final String? failureMessage;

  final SamplePlayer _player;
  late final SampleLease _lease;
  final Completer<PlaybackEnd> _done = Completer();
  final List<Voice> _voices = [];
  final List<Timer> _timers = [];

  AudioEngine get _engine => _player.engine;

  /// How it ended, once it has.
  Future<PlaybackEnd> get done => _done.future;

  bool get isOver => _done.isCompleted;

  /// Silences it now.
  void stop() => _end(const PlaybackStopped());

  /// Silences it now, as another sound takes its place.
  void cutOff() => _end(const PlaybackCutOff());

  Future<void> _start() async {
    final Map<String, Sample> samples;
    try {
      samples = await _lease.loaded;
    } catch (e) {
      _end(PlaybackFailed('$e'));
      return;
    }
    if (isOver) return;

    final start = _engine.now + SamplePlayer.scheduleLead;
    var last = Duration.zero;
    try {
      for (final n in score.notes) {
        final sample = samples[n.asset]!;
        _voices.add(
          _engine.start(
            sample,
            start + n.at,
            volume: n.volume,
            speed: n.speed,
            length: n.length,
            fade: n.fade,
          ),
        );
        final length = n.length;
        final ends =
            n.at +
            (length == null
                ? _engine.lengthOf(sample) * (1 / n.speed)
                : length + n.fade);
        if (ends > last) last = ends;
      }
    } catch (e) {
      _end(PlaybackFailed('$e'));
      return;
    }

    for (final (at, cue) in score.cues)
      _timers.add(Timer(start + at - _engine.now, cue));
    _timers.add(
      Timer(
        start + (score.end ?? last) - _engine.now,
        () => _end(const PlaybackFinished()),
      ),
    );
  }

  void _end(PlaybackEnd end) {
    if (isOver) return;
    for (final t in _timers) t.cancel();
    // Played out, its sounds have faded by themselves.
    if (end is! PlaybackFinished)
      for (final v in _voices) _engine.damp(v, SamplePlayer.defaultFade);
    _lease.release();
    _done.complete(end);
    if (end case PlaybackFailed(:final reason))
      _player.reportFailure(SoundFailure(reason, message: failureMessage));
  }
}
