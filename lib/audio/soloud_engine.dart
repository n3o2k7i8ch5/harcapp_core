import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'android_mmap.dart';
import 'audio_engine.dart';

/// The [AudioEngine] of the app: flutter_soloud, which plays on the audio
/// thread's own clock, so a melody or a strum keeps its timing whatever the UI
/// thread is doing.
class SoLoudEngine implements AudioEngine {
  /// Sounds that may be scheduled or playing at once: a whole melody is
  /// scheduled in one go, so this is generous.
  static const int _maxVoices = 256;

  /// The rate phones mix at: a stream at another rate is denied the fast,
  /// low-latency path on Android. The recordings are resampled as they play.
  static const int _sampleRate = 48000;

  /// Frames mixed at a time.
  static const int _lowLatencyBuffer = 512, _safeBuffer = 1024;
  int _buffer = _lowLatencyBuffer;

  /// How long the output device runs on after the last sound when it is not
  /// kept running: the tail of a sound fades out in it.
  static const Duration _idleTimeout = Duration(seconds: 1);

  SoLoud get _soLoud => SoLoud.instance;

  @override
  Future<void> init() async {
    if (!_soLoud.isInitialized) {
      disableAndroidMmap();
      try {
        _buffer = _lowLatencyBuffer;
        await _soLoud.init(sampleRate: _sampleRate, bufferSize: _buffer);
        debugPrint('SoLoudEngine: low-latency audio');
      } catch (e) {
        // No low-latency stream at all: a normal one is late, but sounds.
        debugPrint('SoLoudEngine: low-latency audio failed, falling back: $e');
        _buffer = _safeBuffer;
        await _soLoud.init(
          sampleRate: _sampleRate,
          bufferSize: _buffer,
          lowLatency: false,
        );
      }
    }
    _soLoud.setMaxActiveVoiceCount(_maxVoices);
  }

  @override
  void keepRunning(bool running) {
    // No timeout keeps the device running, and starts it if it has stopped.
    _soLoud.setAudioDeviceIdleTimeout(running ? null : _idleTimeout);
    if (running) _logLatency();
  }

  bool _latencyLogged = false;

  /// Says once how late a sound reaches the ear, as the device runs.
  void _logLatency() {
    if (_latencyLogged) return;
    _latencyLogged = true;
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      try {
        debugPrint(
          'SoLoudEngine: output latency ${_soLoud.getOutputLatency().inMilliseconds} ms, '
          'hardware ${_soLoud.getHardwareOutputLatency().inMilliseconds} ms',
        );
      } catch (e) {
        debugPrint('SoLoudEngine: latency unknown: $e');
      }
    });
  }

  /// One mix buffer and a little: the engine's clock is the start of the
  /// buffer last mixed, so a sound starting sooner would land in the next
  /// buffer, late.
  @override
  Duration get scheduleLead => Duration(
    microseconds: (_buffer * Duration.microsecondsPerSecond) ~/ _sampleRate + 2000,
  );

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
