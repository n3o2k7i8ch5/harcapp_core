import 'dart:async';
import 'dart:collection';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Plays short recorded notes from the assets (instrument samples) with low
/// latency and on the audio engine's own clock, so a melody or a strum keeps
/// its timing whatever the UI thread is doing. Shared by every instrument of
/// the app; each one only decides which notes sound and when. An asset of a
/// package is named as the root bundle names it: `packages/<package>/<path>`.
class SamplePlayer {
  SamplePlayer._();
  static final SamplePlayer instance = SamplePlayer._();

  /// Recordings kept decoded, and sounds that may be scheduled or playing at
  /// once: a whole melody is scheduled in one go, so this is generous.
  static const int _maxLoaded = 48;
  static const int _maxVoices = 256;
  static const Duration _loadTimeout = Duration(seconds: 5);
  static const Duration defaultFade = Duration(milliseconds: 30);

  /// Sounds are scheduled this far ahead, so the first one is not late.
  static const Duration scheduleLead = Duration(milliseconds: 20);

  Future<bool>? _ready;
  final LinkedHashMap<String, Future<AudioSource?>> _loaded = LinkedHashMap();
  Future<void> _loadQueue = Future.value();

  /// Why the last sound could not be loaded or played, null if it could.
  String? lastError;

  SoLoud get _soLoud => SoLoud.instance;

  Future<bool> _init() =>
      _ready ??= () async {
        try {
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            // The engine leaves the iOS audio session to the app. Left alone it is
            // "solo ambient", which the silent switch mutes: an instrument must
            // sound like a music player does.
            final session = await AudioSession.instance;
            await session.configure(const AudioSessionConfiguration.music());
            await session.setActive(true);
          }
          if (!_soLoud.isInitialized) {
            try {
              await _soLoud.init(bufferSize: 512);
            } catch (e) {
              // Some phones (seen on a Samsung) take the low-latency stream back
              // as it starts ("stream was probably stolen"): use a normal one.
              debugPrint(
                'SamplePlayer: low-latency audio failed, falling back: $e',
              );
              await _soLoud.init(bufferSize: 1024, lowLatency: false);
            }
          }
          _soLoud.setMaxActiveVoiceCount(_maxVoices);
          return true;
        } catch (e) {
          _fail('audio unavailable', e);
          _ready = null; // try again next time
          return false;
        }
      }();

  void _fail(String what, Object e) {
    debugPrint('SamplePlayer: $what: $e');
    lastError = '$e';
  }

  /// The decoded [asset], from the cache or loaded now; null if it cannot be.
  /// The most recently used ones are kept.
  Future<AudioSource?> load(String asset) {
    final cached = _loaded.remove(asset);
    if (cached != null) return _loaded[asset] = cached;

    final source = () async {
      if (!await _init()) return _forget(asset);
      // One load at a time: an instrument asks for all its notes at once, and
      // concurrent loads into the engine could leave one never playing.
      final load = _loadQueue.then((_) => _soLoud.loadAsset(asset));
      _loadQueue = load.then((_) {}, onError: (_) {});
      try {
        return await load.timeout(
          _loadTimeout,
          onTimeout: () {
            // The engine goes on loading: free what arrives too late.
            load.then(_soLoud.disposeSource, onError: (_) {});
            throw TimeoutException('loading took too long', _loadTimeout);
          },
        );
      } catch (e) {
        _fail('cannot load $asset', e);
        return _forget(asset);
      }
    }();
    _loaded[asset] = source;

    // The oldest ones go, unless they sound right now.
    for (final old in _loaded.keys.toList()) {
      if (_loaded.length <= _maxLoaded) break;
      if (old == asset) continue;
      final evicted = _loaded[old]!;
      _loaded.remove(old);
      evicted.then((s) {
        if (s == null) return;
        if (_soLoud.countAudioSource(s) > 0)
          _loaded[old] ??= Future.value(s);
        else
          _soLoud.disposeSource(s);
      });
    }
    return source;
  }

  /// Drops [asset] from the cache after a failed load: the next try is a new one.
  AudioSource? _forget(String asset) {
    _loaded.remove(asset);
    return null;
  }

  /// Loads all of [assets]; null if any of them cannot be.
  Future<List<AudioSource>?> loadAll(Iterable<String> assets) async {
    final sources = await Future.wait(assets.map(load));
    return sources.contains(null) ? null : sources.cast<AudioSource>();
  }

  /// The engine's clock, the time base of [start]. Valid once a sound loaded.
  Duration get now => _soLoud.getEngineTime();

  /// Starts [source] at engine time [at] (see [now]); a time already past
  /// starts it at once. [speed] retunes it (2 = an octave up). With [length]
  /// it fades out after that long, over [fade], and stops, else it plays to its
  /// end: a long [fade] lets a note ring into the next one. Null if it cannot
  /// play, see [lastError].
  SoundHandle? start(
    AudioSource source,
    Duration at, {
    double volume = 1,
    double speed = 1,
    Duration? length,
    Duration fade = defaultFade,
  }) {
    try {
      final handle = _soLoud.playScheduled(
        source,
        at,
        volume: volume,
        scale: speed,
      );
      // The engine hands out an empty handle when it has no free voice.
      if (handle.id <= 0) throw StateError('no free voice');
      if (length != null)
        _soLoud.fadeScheduled(handle, at + length, 0, fade, thenStop: true);
      return handle;
    } catch (e) {
      _fail('cannot play', e);
      return null;
    }
  }

  /// Fades [handle] out and stops it; nothing if it has already ended.
  void damp(SoundHandle handle, {Duration fade = defaultFade}) {
    if (!_soLoud.isInitialized || !_soLoud.getIsValidVoiceHandle(handle))
      return;
    _soLoud.fadeVolume(handle, 0, fade);
    _soLoud.scheduleStop(handle, fade);
  }

  /// Frees the loaded assets whose path starts with [prefix]; the audio engine
  /// itself stays up.
  Future<void> release(String prefix) async {
    final assets = _loaded.keys.where((a) => a.startsWith(prefix)).toList();
    final sources = [for (final a in assets) _loaded.remove(a)!];
    for (final s in await Future.wait(sources))
      if (s != null) await _soLoud.disposeSource(s);
  }
}

/// One sound of a piece: [asset] sounding [at] after the piece starts.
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
  final double speed;
  final Duration? length;
  final Duration fade;
}

/// Sounds played together as one piece (a melody, a chord progression), with
/// callbacks along the way. Stopping it silences every sound, also those not
/// started yet, cancels the callbacks and calls [onStopped], once.
class SoundRun {
  SoundRun({this.onStopped});

  final void Function()? onStopped;
  final List<SoundHandle> _voices = [];
  final List<Timer> _timers = [];
  bool _stopped = false;

  bool get isStopped => _stopped;

  /// Loads and schedules [notes] on the engine's clock; [cues] are called
  /// at their time after the start. With [end] the run finishes by itself
  /// then (the notes should have faded by that time). False when a sound
  /// cannot play, see [SamplePlayer.lastError]; the rest still sounds.
  Future<bool> play(
    List<ScoreNote> notes, {
    List<(Duration, void Function())> cues = const [],
    Duration? end,
  }) async {
    final player = SamplePlayer.instance;
    final sources = await player.loadAll(notes.map((n) => n.asset));
    if (_stopped) return true;
    if (sources == null) {
      stop();
      return false;
    }

    final start = player.now + SamplePlayer.scheduleLead;
    bool ok = true;
    for (int i = 0; i < notes.length; i++) {
      final n = notes[i];
      final voice = player.start(
        sources[i],
        start + n.at,
        volume: n.volume,
        speed: n.speed,
        length: n.length,
        fade: n.fade,
      );
      if (voice == null)
        ok = false;
      else
        _voices.add(voice);
    }
    for (final (at, callback) in cues)
      _timers.add(Timer(start + at - player.now, callback));
    if (end != null) _timers.add(Timer(start + end - player.now, _finish));
    return ok;
  }

  /// The piece has played out: its sounds have faded by themselves.
  void _finish() => _end(damp: false);

  /// Silences the piece now.
  void stop() => _end(damp: true);

  void _end({required bool damp}) {
    if (_stopped) return;
    _stopped = true;
    for (final t in _timers) t.cancel();
    if (damp) _voices.forEach(SamplePlayer.instance.damp);
    onStopped?.call();
  }
}
