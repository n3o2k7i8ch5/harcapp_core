import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:harcapp_core/audio/playback.dart';

import '../../audio/chord_sound.dart';
import '../../model/chord.dart';
import '../../model/chord_lookup.dart';
import '../../model/chord_voicing.dart';
import '../../model/instrument.dart';

/// What a chord player shows and plays: the chords the instrument has
/// diagrams for, the one shown, the fingering chosen for each, and the
/// progression playing through them at the tempo set.
class ChordPlayerController extends ChangeNotifier {
  static const double minBpm = 40, maxBpm = 160;

  /// [selected] is the chord shown first, the first one of that name; by
  /// default the first chord.
  ChordPlayerController(
    this.names, {
    required InstrumentType instrument,
    String? selected,
    ChordSound? sound,
    this.onError,
  }) : sound = sound ?? ChordSound.instance,
       _instrument = instrument {
    _playlist = _playlistFor(instrument);
    if (selected != null) _index = max(0, _indexOfChord(selected));
  }

  /// The chord names, in order, as written.
  final List<String> names;

  final ChordSound sound;

  /// Told why the progression could not sound.
  void Function(String reason)? onError;

  InstrumentType _instrument;
  late List<String> _playlist;
  int _index = 0;
  final Map<String, int> _chosenVariant = {};

  /// The progression playing, null when it is not.
  Playback? _playback;

  double _bpm = 75;
  Duration _runStep = Duration.zero;
  int? _progressIndex;
  int? _previousProgressIndex;
  int _run = 0;
  bool _disposed = false;

  InstrumentType get instrument => _instrument;

  /// Another instrument keeps the chord shown, if it has a diagram of it.
  set instrument(InstrumentType value) {
    if (value == _instrument) return;
    final shown = name;
    _instrument = value;
    _playlist = _playlistFor(value);
    _index = shown == null ? 0 : max(0, _playlist.indexOf(shown));
    if (playing)
      play();
    else
      notifyListeners();
  }

  /// The chords to play: those the instrument has a diagram for.
  List<String> get playlist => _playlist;

  /// The chord shown, and the one that sounds while playing.
  int get index => _index;

  /// The name of the chord shown, null when there is no chord to show.
  String? get name => _playlist.isEmpty ? null : _playlist[_index];

  /// The fingerings of the chord shown.
  List<Chord> get variants =>
      name == null ? const [] : chordVariants(name!, _instrument);

  /// The fingering of the chord shown.
  int get variant => _chosenVariant[name] ?? 0;

  set variant(int value) {
    final name = this.name;
    if (name == null) return;
    _chosenVariant[name] = value;
    // The progression goes on with the new fingering.
    if (playing)
      play();
    else
      notifyListeners();
  }

  /// The chord [i] of the playlist, in the fingering chosen for it.
  Chord chordAt(int i) {
    final list = chordVariants(_playlist[i], _instrument);
    return list[(_chosenVariant[_playlist[i]] ?? 0).clamp(0, list.length - 1)];
  }

  bool get playing => _playback != null;

  /// Beats per minute; a chord lasts two beats. A new tempo applies from the
  /// next [applyTempo].
  double get bpm => _bpm;

  set bpm(double value) {
    _bpm = value;
    notifyListeners();
  }

  /// The time per chord at the [bpm].
  Duration get step => Duration(milliseconds: (120000 / _bpm).round());

  /// The time per chord of the progression playing: its progress bars keep
  /// to it, as the sound does, while a new tempo is being chosen.
  Duration get runStep => _runStep;

  /// The chord whose time is running and the one before it, and a counter
  /// that restarts its progress bar; null before the first chord sounds.
  int? get progressIndex => _progressIndex;
  int? get previousProgressIndex => _previousProgressIndex;
  int get run => _run;

  List<String> _playlistFor(InstrumentType instrument) => [
    for (final n in names)
      if (chordVariants(n, instrument).isNotEmpty) n,
  ];

  /// The first chord of the playlist called [chordName], -1 if none; the
  /// diagram's own name counts too, as other instruments drop extensions.
  int _indexOfChord(String chordName) {
    final exact = _playlist.indexOf(chordName);
    if (exact >= 0) return exact;
    return _playlist.indexWhere(
      (n) => chordVariants(n, _instrument).any((c) => c.name == chordName),
    );
  }

  /// Shows the chord [i], stopping the progression.
  void select(int i) {
    _stopPlayback();
    _index = i;
    notifyListeners();
  }

  /// Plays the progression from the chord [from], by default the one shown.
  void play([int? from]) {
    from ??= _index;
    _stopPlayback();
    if (_playlist.isEmpty) {
      // Nothing to play on this instrument.
      notifyListeners();
      return;
    }
    _runStep = step;
    _index = from;
    final start = from;
    final playback = _playback = sound.playProgression(
      [
        for (int i = start; i < _playlist.length; i++)
          ChordVoicing.fromChord(chordAt(i), _instrument),
      ],
      step: _runStep,
      onChord: (i) {
        _previousProgressIndex = _progressIndex;
        _progressIndex = _index = start + i;
        _run++;
        notifyListeners();
      },
    );
    notifyListeners();

    playback.done.then((end) {
      // Stopped here, or replaced by a new run: nothing more to do.
      if (!identical(_playback, playback)) return;
      _playback = null;
      _progressIndex = null;
      switch (end) {
        case PlaybackFinished():
          _index = 0; // back to the start
        case PlaybackFailed(:final reason):
          onError?.call(reason);
        case PlaybackStopped() || PlaybackCutOff():
          // Another sound took its place, as a chord tapped on the board:
          // it stays on the chord it was at.
          break;
      }
      if (!_disposed) notifyListeners();
    });
  }

  /// Stops the progression; it stays on the chord it was at.
  void pause() {
    if (!playing) return;
    _stopPlayback();
    notifyListeners();
  }

  void togglePlaying() {
    if (playing)
      pause();
    else
      play();
  }

  /// Plays on at the [bpm] set, from the chord sounding.
  void applyTempo() {
    if (playing) play();
  }

  void _stopPlayback() {
    final playback = _playback;
    _playback = null;
    _progressIndex = null;
    playback?.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopPlayback();
    super.dispose();
  }
}
