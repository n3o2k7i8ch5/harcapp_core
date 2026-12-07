/// A recording an [AudioEngine] has decoded, ready to play.
abstract interface class Sample {}

/// One sound an [AudioEngine] plays.
abstract interface class Voice {}

/// What makes the sound: [SoLoudEngine] in the app, a fake in tests. Every
/// time is on the engine's own clock, see [now].
abstract interface class AudioEngine {
  /// Starts the engine; throws if there is no audio. Called before the first
  /// load, again after a failure.
  Future<void> init();

  /// Decodes [asset], named as the root bundle names it; throws if it cannot.
  Future<Sample> load(String asset);

  /// Whether the output device keeps running while nothing sounds. Starting
  /// it takes long enough to be heard (on Android especially), so while a
  /// sound may be played soon it is kept [running]: the sound starts at
  /// once. Otherwise it stops shortly after the last sound.
  void keepRunning(bool running);

  /// Frees [sample].
  Future<void> free(Sample sample);

  /// How long [sample] sounds at normal speed.
  Duration lengthOf(Sample sample);

  /// Whether a voice of [sample] is playing or waits to.
  bool isSounding(Sample sample);

  /// The engine's clock.
  Duration get now;

  /// How far ahead of [now] a sound must be started to start on time: the
  /// first sound of a piece is started this late, and the rest keep their
  /// times after it.
  Duration get scheduleLead;

  /// Starts [sample] at engine time [at]; a time already past starts it at
  /// once. [speed] retunes it (2 = an octave up). With [length] it fades out
  /// after that long, over [fade], and stops, else it plays to its end.
  /// Throws if it cannot play.
  Voice start(
    Sample sample,
    Duration at, {
    required double volume,
    required double speed,
    required Duration? length,
    required Duration fade,
  });

  /// Fades [voice] out over [fade] and stops it; nothing if it has ended.
  void damp(Voice voice, Duration fade);
}
