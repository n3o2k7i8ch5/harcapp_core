import 'dart:async';

import 'package:flutter/foundation.dart';

import 'audio_engine.dart';
import 'soloud_engine.dart';

/// Plays short recorded notes from the assets (instrument samples) with low
/// latency, on the [engine]'s clock. Shared by every instrument of the app;
/// each one only decides which notes sound and when. An asset of a package is
/// named as the root bundle names it: `packages/<package>/<path>`.
///
/// A recording stays loaded while someone holds it (see [hold]): a widget
/// that may play it, a piece that is playing. Once nobody does, it is freed.
///
/// A sound that cannot play is told on [failures]: the app shows it in one
/// place (see `SoundFailureToasts`), so whatever plays need not.
class SamplePlayer {
  SamplePlayer([AudioEngine? engine]) : engine = engine ?? SoLoudEngine();

  static final SamplePlayer instance = SamplePlayer();

  /// Called once before the engine first starts, to set up the platform's
  /// audio: on iOS the app decides how its sound mixes with other apps'.
  static Future<void> Function()? prepareAudio;

  static const Duration _loadTimeout = Duration(seconds: 5);
  static const Duration defaultFade = Duration(milliseconds: 30);

  /// Sounds are scheduled this far ahead, so the first one is not late.
  static const Duration scheduleLead = Duration(milliseconds: 20);

  /// How often a recording let go of is checked for whether it still sounds.
  static const Duration _freeCheck = Duration(milliseconds: 250);

  final AudioEngine engine;

  Future<void>? _ready;
  bool _audioPrepared = false;
  /// The end of the last load asked for, null before the first.
  Future<void>? _loadQueue;
  final Map<String, _Held> _held = {};
  final StreamController<SoundFailure> _failures =
      StreamController.broadcast();

  /// Every sound that could not play, as it fails.
  Stream<SoundFailure> get failures => _failures.stream;

  /// Tells [failures] that a sound could not play; for what plays on it.
  void reportFailure(SoundFailure failure) {
    debugPrint('SamplePlayer: cannot play: ${failure.reason}');
    _failures.add(failure);
  }

  /// Starts the engine once; throws if there is no audio.
  Future<void> _init() =>
      _ready ??= () async {
        try {
          if (!_audioPrepared) {
            await prepareAudio?.call();
            _audioPrepared = true;
          }
          await engine.init();
        } catch (e) {
          debugPrint('SamplePlayer: audio unavailable: $e');
          _ready = null; // try again next time
          rethrow;
        }
      }();

  /// Starts the engine now, if it is not up yet. Called on a touch: a browser
  /// lets a page sound only after the user has touched it.
  void warmUp() => _init().ignore();

  /// Loads [assets] and keeps them loaded until the lease is released.
  SampleLease hold(Iterable<String> assets) {
    final held = <String, _Held>{};
    for (final asset in assets)
      if (!held.containsKey(asset)) held[asset] = _entry(asset)..holders += 1;
    return SampleLease._(this, held);
  }

  /// The recording of [asset], loaded or loading; a new load when it is not.
  _Held _entry(String asset) {
    final loaded = _held[asset];
    if (loaded != null) return loaded;
    final held = _held[asset] = _Held(_load(asset));
    // A failed load is forgotten: the next one to ask tries again.
    held.sample.then(
      (_) {},
      onError: (_) {
        if (identical(_held[asset], held)) _held.remove(asset);
      },
    );
    return held;
  }

  Future<Sample> _load(String asset) {
    final sample = () async {
      try {
        await _init();
        // One load at a time: an instrument asks for all its notes at once,
        // and concurrent loads into the engine could leave one never playing.
        final turn = _loadQueue;
        final loaded = Completer<void>();
        _loadQueue = loaded.future;
        if (turn != null) await turn;
        // The time counts from when the load begins, not while it waits.
        final load = engine.load(asset);
        load.then((_) => loaded.complete(), onError: (_) => loaded.complete());
        return await load.timeout(
          _loadTimeout,
          onTimeout: () {
            // The engine goes on loading: free what arrives too late.
            load.then(engine.free, onError: (_) {});
            throw TimeoutException('loading took too long', _loadTimeout);
          },
        );
      } catch (e) {
        debugPrint('SamplePlayer: cannot load $asset: $e');
        rethrow;
      }
    }();
    // A recording loaded ahead may never be played: its failure is no error.
    sample.ignore();
    return sample;
  }

  /// One holder fewer of [asset]; with none left it is freed, once it has
  /// stopped sounding.
  Future<void> _letGo(String asset, _Held held) async {
    if (--held.holders > 0) return;
    final Sample sample;
    try {
      sample = await held.sample;
    } catch (_) {
      return; // never loaded, and already forgotten
    }
    // A voice still fading out keeps it a little longer.
    while (held.holders == 0 && engine.isSounding(sample))
      await Future<void>.delayed(_freeCheck);
    // Taken again in the meantime.
    if (held.holders > 0 || !identical(_held[asset], held)) return;
    _held.remove(asset);
    await engine.free(sample);
  }
}

/// A sound that could not play: [reason] says why, [message] how to tell the
/// user, when whoever played it chose its own words.
class SoundFailure {
  final String reason;
  final String? message;

  const SoundFailure(this.reason, {this.message});
}

/// A recording and how many hold it.
class _Held {
  final Future<Sample> sample;
  int holders = 0;
  _Held(this.sample);
}

/// Keeps recordings loaded for whoever holds it, until [release]d.
class SampleLease {
  final SamplePlayer _player;
  final Map<String, _Held> _held;
  bool _released = false;

  SampleLease._(this._player, this._held);

  /// The recordings by asset, once they are loaded; throws if one cannot be.
  Future<Map<String, Sample>> get loaded async => {
    for (final MapEntry(key: asset, value: held) in _held.entries)
      asset: await held.sample,
  };

  /// Lets the recordings go: each is freed once nobody holds it.
  void release() {
    if (_released) return;
    _released = true;
    for (final MapEntry(key: asset, value: held) in _held.entries)
      _player._letGo(asset, held);
  }
}
