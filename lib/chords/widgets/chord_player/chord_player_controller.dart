import 'package:flutter/foundation.dart';
import 'package:harcapp_core/audio/playback.dart';

import '../../audio/chord_sound.dart';
import '../../model/chord.dart';
import '../../model/chord_lookup.dart';
import '../../model/chord_voicing.dart';
import '../../model/instrument.dart';
import '../../model/strum_plan.dart';

/// What a chord player shows and plays.
///
/// It plays a progression: the chords of [names] the instrument has diagrams
/// for (the [playlist]). It shows one chord on the fretboard: one of the
/// progression ([index], see [showAt]), or any other chord ([otherChord], see
/// [showOther]) — then no chord of the progression is marked. It keeps the
/// fingering chosen for each chord, and plays the progression at the tempo
/// set.
class ChordPlayerController extends ChangeNotifier {
  static const double minBpm = 40, maxBpm = 160;

  /// [selected] is the chord of the progression shown first, the first one
  /// of that name; by default the first chord.
  ChordPlayerController(
    List<String> names, {
    required InstrumentType instrument,
    String? selected,
    ChordSound? sound,
  }) : sound = sound ?? ChordSound.instance,
       _names = names,
       _instrument = instrument {
    _playlist = _playlistFor(names, instrument);
    _index = _playlistIndexNear(selected);
  }

  final ChordSound sound;

  List<String> _names;
  InstrumentType _instrument;
  late List<String> _playlist;

  // The chord shown: one of the progression, or another one — never both;
  // neither only when there is nothing to show.
  int? _index;
  String? _otherChord;

  /// The fingering chosen for each chord, on each instrument.
  final Map<(InstrumentType, String), int> _chosenVariant = {};

  /// The progression playing, null when it is not.
  Playback? _playback;

  double _bpm = 75;
  Duration _runStep = Duration.zero;
  int _chordsStarted = 0;
  bool _disposed = false;

  // ---------------------------------------------------------------------
  // The progression

  /// The chord names of the progression, in order, as written.
  List<String> get names => _names;

  /// New chords of the progression (e.g. edited): it stops, and stays on
  /// the chord shown if it is still there — another chord always is.
  set names(List<String> value) {
    if (listEquals(value, _names)) return;
    final shown = index == null ? null : name;
    _stopPlayback();
    _names = value;
    _playlist = _playlistFor(value, _instrument);
    if (_otherChord == null) _index = _playlistIndexNear(shown);
    notifyListeners();
  }

  InstrumentType get instrument => _instrument;

  /// Another instrument keeps the chord shown, if it has a diagram of it;
  /// otherwise it shows the first chord of the progression.
  set instrument(InstrumentType value) {
    if (value == _instrument) return;
    final shown = name;
    _instrument = value;
    _playlist = _playlistFor(_names, value);
    if (_otherChord != null && chordVariants(_otherChord!, value).isEmpty)
      _otherChord = null;
    if (_otherChord == null) _index = _playlistIndexNear(shown);
    if (playing)
      play();
    else
      notifyListeners();
  }

  /// The chords to play: those the instrument has a diagram for.
  List<String> get playlist => _playlist;

  /// The chord [i] of the playlist, in the fingering chosen for it.
  Chord chordAt(int i) => _chosen(_playlist[i])!;

  // ---------------------------------------------------------------------
  // The chord shown

  /// The chord of the progression shown, and the one that sounds while
  /// playing; null when another chord is shown, or none.
  int? get index => _index;

  /// The chord shown that is not of the progression, if any.
  String? get otherChord => _otherChord;

  /// The name of the chord shown; null when there is none.
  String? get name =>
      _otherChord ?? (_index == null ? null : _playlist[_index!]);

  /// The fingerings of the chord shown.
  List<Chord> get variants =>
      name == null ? const [] : chordVariants(name!, _instrument);

  /// The fingering of the chord shown.
  int get variant {
    final name = this.name;
    if (name == null) return 0;
    return _variantOf(name).clamp(0, variants.length - 1);
  }

  set variant(int value) {
    final name = this.name;
    if (name == null) return;
    _chosenVariant[(_instrument, name)] = value;
    // The progression goes on with the new fingering.
    if (playing)
      play();
    else
      notifyListeners();
  }

  /// Shows the chord [i] of the progression, stopping it.
  void showAt(int i) {
    _stopPlayback();
    _otherChord = null;
    _index = i;
    notifyListeners();
  }

  /// Shows [chordName], any chord the instrument has a diagram of, as one
  /// not of the progression (even if the progression has it too), stopping
  /// the progression.
  void showOther(String chordName) {
    if (chordVariants(chordName, _instrument).isEmpty) return;
    _stopPlayback();
    _otherChord = chordName;
    _index = null;
    notifyListeners();
  }

  /// Shows the chord of the progression next to the one shown, [by] chords
  /// on (back when negative), when there is one. From another chord it goes
  /// to the first chord (forwards) or the last one (backwards).
  void move(int by) {
    if (_playlist.isEmpty) return;
    final i = switch (_index) {
      null => by > 0 ? 0 : _playlist.length - 1,
      final index => index + by,
    };
    if (i < 0 || i >= _playlist.length) return;
    showAt(i);
  }

  /// Strums the chord shown, stopping the progression.
  void strum(StrumStyle style) {
    final chord = name == null ? null : _chosen(name!);
    if (chord == null) return;
    pause();
    sound.strum(ChordVoicing.fromChord(chord, _instrument), style);
  }

  // ---------------------------------------------------------------------
  // Playing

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

  /// The time per chord of the progression playing (its [step] when it
  /// started), which the sound keeps to while a new tempo is being chosen.
  Duration get runStep => _runStep;

  /// How many chords have started to sound: it goes up as each chord of the
  /// progression begins, so what shows its time can start over.
  int get chordsStarted => _chordsStarted;

  /// Plays the progression from the chord [from], by default the one shown
  /// (the first one, when another chord is shown).
  void play([int? from]) {
    from ??= _index ?? 0;
    _stopPlayback();
    if (_playlist.isEmpty) {
      // Nothing to play on this instrument.
      notifyListeners();
      return;
    }
    _otherChord = null;
    _index = from;
    _runStep = step;
    final start = from;
    final playback = _playback = sound.playProgression(
      [
        for (int i = start; i < _playlist.length; i++)
          ChordVoicing.fromChord(chordAt(i), _instrument),
      ],
      step: _runStep,
      failureMessage: 'Nie udało się zagrać akordów',
      onChord: (i) {
        _index = start + i;
        _chordsStarted++;
        notifyListeners();
      },
    );
    notifyListeners();

    playback.done.then((end) {
      // Stopped here, or replaced by a new run: nothing more to do.
      if (!identical(_playback, playback)) return;
      _playback = null;
      // Played out, it goes back to the start. Cut off by another sound (a
      // chord tapped on the board), or failing, it stays on the chord it was
      // at; a failure is shown by the app, see SamplePlayer.failures.
      if (end is PlaybackFinished) _index = 0;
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

  // ---------------------------------------------------------------------

  static List<String> _playlistFor(
    List<String> names,
    InstrumentType instrument,
  ) => [
    for (final n in names)
      if (chordVariants(n, instrument).isNotEmpty) n,
  ];

  int _variantOf(String chordName) =>
      _chosenVariant[(_instrument, chordName)] ?? 0;

  /// [chordName] in the fingering chosen for it; null when the instrument
  /// has no diagram of it.
  Chord? _chosen(String chordName) {
    final list = chordVariants(chordName, _instrument);
    if (list.isEmpty) return null;
    return list[_variantOf(chordName).clamp(0, list.length - 1)];
  }

  /// The chord of the playlist to show for [chordName]: the first one of
  /// that name — the diagram's own name counts too, as other instruments
  /// drop extensions — or else the first chord; null when the playlist is
  /// empty.
  int? _playlistIndexNear(String? chordName) {
    if (_playlist.isEmpty) return null;
    if (chordName == null) return 0;
    final exact = _playlist.indexOf(chordName);
    if (exact >= 0) return exact;
    final drawn = _playlist.indexWhere(
      (n) => chordVariants(n, _instrument).any((c) => c.name == chordName),
    );
    return drawn >= 0 ? drawn : 0;
  }

  void _stopPlayback() {
    final playback = _playback;
    _playback = null;
    playback?.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopPlayback();
    super.dispose();
  }
}
