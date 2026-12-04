import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'audio_engine.dart';

/// The [AudioEngine] of the app: flutter_soloud, which plays on the audio
/// thread's own clock, so a melody or a strum keeps its timing whatever the UI
/// thread is doing.
class SoLoudEngine implements AudioEngine {
  /// Sounds that may be scheduled or playing at once: a whole melody is
  /// scheduled in one go, so this is generous.
  static const int _maxVoices = 256;

  SoLoud get _soLoud => SoLoud.instance;

  @override
  Future<void> init() async {
    if (!_soLoud.isInitialized) {
      try {
        await _soLoud.init(bufferSize: 512);
      } catch (e) {
        // Some phones (seen on a Samsung) take the low-latency stream back as
        // it starts ("stream was probably stolen"): use a normal one.
        debugPrint('SoLoudEngine: low-latency audio failed, falling back: $e');
        await _soLoud.init(bufferSize: 1024, lowLatency: false);
      }
    }
    _soLoud.setMaxActiveVoiceCount(_maxVoices);
  }

  @override
  Future<Sample> load(String asset) async =>
      _SoLoudSample(await _soLoud.loadAsset(asset));

  @override
  Future<void> free(Sample sample) =>
      _soLoud.disposeSource(_source(sample));

  @override
  Duration lengthOf(Sample sample) => _soLoud.getLength(_source(sample));

  @override
  bool isSounding(Sample sample) =>
      _soLoud.countAudioSource(_source(sample)) > 0;

  @override
  Duration get now => _soLoud.getEngineTime();

  @override
  Voice start(
    Sample sample,
    Duration at, {
    required double volume,
    required double speed,
    required Duration? length,
    required Duration fade,
  }) {
    final handle = _soLoud.playScheduled(
      _source(sample),
      at,
      volume: volume,
      scale: speed,
    );
    // The engine hands out an empty handle when it has no free voice.
    if (handle.id <= 0) throw StateError('no free voice');
    if (length != null)
      _soLoud.fadeScheduled(handle, at + length, 0, fade, thenStop: true);
    return _SoLoudVoice(handle);
  }

  @override
  void damp(Voice voice, Duration fade) {
    final handle = (voice as _SoLoudVoice).handle;
    if (!_soLoud.isInitialized || !_soLoud.getIsValidVoiceHandle(handle))
      return;
    _soLoud.fadeVolume(handle, 0, fade);
    _soLoud.scheduleStop(handle, fade);
  }

  static AudioSource _source(Sample sample) =>
      (sample as _SoLoudSample).source;
}

class _SoLoudSample implements Sample {
  final AudioSource source;
  _SoLoudSample(this.source);
}

class _SoLoudVoice implements Voice {
  final SoundHandle handle;
  _SoLoudVoice(this.handle);
}
