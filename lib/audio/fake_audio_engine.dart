import 'package:flutter/foundation.dart';

import 'audio_engine.dart';

/// An [AudioEngine] for tests: it sounds nothing, remembers what it was asked
/// to play, and fails when told to. Its clock stands still, so every time is
/// counted from when a sound is scheduled, on the test's own timers.
@visibleForTesting
class FakeAudioEngine implements AudioEngine {
  FakeAudioEngine({this.sampleLength = const Duration(seconds: 2)});

  /// How long every recording sounds.
  final Duration sampleLength;

  /// Why a load fails; null when loads succeed.
  String? loadError;

  /// The recordings loaded and not freed.
  final Set<String> loaded = {};

  /// The recordings started, in order.
  final List<String> started = [];

  /// How many voices were damped.
  int damped = 0;

  /// Whether the output device is kept running, see [keepRunning].
  bool running = false;

  @override
  Future<void> init() async {}

  @override
  Future<Sample> load(String asset) async {
    if (loadError case final error?) throw StateError(error);
    loaded.add(asset);
    return _FakeSample(asset);
  }

  @override
  void keepRunning(bool running) => this.running = running;

  @override
  Future<void> free(Sample sample) async =>
      loaded.remove((sample as _FakeSample).asset);

  @override
  Duration lengthOf(Sample sample) => sampleLength;

  @override
  bool isSounding(Sample sample) => false;

  @override
  Duration get now => Duration.zero;

  @override
  Duration get scheduleLead => const Duration(milliseconds: 20);

  @override
  Voice start(
    Sample sample,
    Duration at, {
    required double volume,
    required double speed,
    required Duration? length,
    required Duration fade,
  }) {
    started.add((sample as _FakeSample).asset);
    return _FakeVoice();
  }

  @override
  void damp(Voice voice, Duration fade) => damped++;
}

class _FakeSample implements Sample {
  final String asset;
  _FakeSample(this.asset);
}

class _FakeVoice implements Voice {}
