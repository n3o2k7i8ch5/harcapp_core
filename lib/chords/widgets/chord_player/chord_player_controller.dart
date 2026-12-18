import 'package:flutter/foundation.dart';
import 'package:harcapp_core/audio/playback.dart';

import '../../audio/chord_sound.dart';
import '../../model/chord.dart';
import '../../model/chord_lookup.dart';
import '../../model/chord_voicing.dart';
import '../../model/instrument.dart';
import '../../model/strum_plan.dart';

/// Co pokazuje i gra odtwarzacz akordów.
///
/// Gra progresję: akordy z [names], dla których instrument ma diagramy
/// (to [playlist]). Pokazuje jeden akord na gryfie: jeden z
/// progresji ([index], zob. [showAt]) albo dowolny inny ([otherChord], zob.
/// [showOther]) — wtedy żaden akord progresji nie jest zaznaczony. Pamięta
/// palcowanie wybrane dla każdego akordu i gra progresję w ustawionym
/// tempie.
class ChordPlayerController extends ChangeNotifier {
  static const double minBpm = 40, maxBpm = 160;

  /// [selected] to akord progresji pokazany jako pierwszy, pierwszy
  /// o tej nazwie; domyślnie pierwszy akord.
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

  // Pokazany akord: jeden z progresji albo inny — nigdy oba;
  // żaden tylko wtedy, gdy nie ma co pokazać.
  int? _index;
  String? _otherChord;

  /// Palcowanie wybrane dla każdego akordu, na każdym instrumencie.
  final Map<(InstrumentType, String), int> _chosenVariant = {};

  /// Grająca progresja, null, gdy nie gra.
  Playback? _playback;

  double _bpm = 75;
  Duration _runStep = Duration.zero;
  int _chordsStarted = 0;
  bool _disposed = false;

  // ---------------------------------------------------------------------
  // Progresja

  /// Nazwy akordów progresji, po kolei, jak zapisane.
  List<String> get names => _names;

  /// Nowe akordy progresji (np. po edycji): zatrzymuje się i zostaje na
  /// pokazanym akordzie, jeśli wciąż jest — inny zawsze jest.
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

  /// Inny instrument zachowuje pokazany akord, jeśli ma jego diagram;
  /// w przeciwnym razie pokazuje pierwszy akord progresji.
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

  /// Akordy do zagrania: te, dla których instrument ma diagram.
  List<String> get playlist => _playlist;

  /// Akord [i] playlisty, w palcowaniu wybranym dla niego.
  Chord chordAt(int i) => _chosen(_playlist[i])!;

  // ---------------------------------------------------------------------
  // Pokazany akord

  /// Pokazany akord progresji i ten, który brzmi podczas
  /// grania; null, gdy pokazany jest inny akord albo żaden.
  int? get index => _index;

  /// Pokazany akord, który nie należy do progresji, jeśli taki jest.
  String? get otherChord => _otherChord;

  /// Nazwa pokazanego akordu; null, gdy nie ma żadnego.
  String? get name =>
      _otherChord ?? (_index == null ? null : _playlist[_index!]);

  /// Palcowania pokazanego akordu.
  List<Chord> get variants =>
      name == null ? const [] : chordVariants(name!, _instrument);

  /// Palcowanie pokazanego akordu.
  int get variant {
    final name = this.name;
    if (name == null) return 0;
    return _variantOf(name).clamp(0, variants.length - 1);
  }

  set variant(int value) {
    final name = this.name;
    if (name == null) return;
    _chosenVariant[(_instrument, name)] = value;
    // Progresja idzie dalej z nowym palcowaniem.
    if (playing)
      play();
    else
      notifyListeners();
  }

  /// Pokazuje akord [i] progresji, zatrzymując ją.
  void showAt(int i) {
    _stopPlayback();
    _otherChord = null;
    _index = i;
    notifyListeners();
  }

  /// Pokazuje [chordName], dowolny akord, który instrument ma w diagramie, jako
  /// niebędący akordem progresji (nawet jeśli progresja też go ma), zatrzymując
  /// progresję.
  void showOther(String chordName) {
    if (chordVariants(chordName, _instrument).isEmpty) return;
    _stopPlayback();
    _otherChord = chordName;
    _index = null;
    notifyListeners();
  }

  /// Pokazuje akord progresji obok pokazanego, o [by] akordów
  /// dalej (wstecz, gdy ujemne), gdy taki jest. Od innego akordu przechodzi
  /// do pierwszego akordu (naprzód) lub ostatniego (wstecz).
  void move(int by) {
    if (_playlist.isEmpty) return;
    final i = switch (_index) {
      null => by > 0 ? 0 : _playlist.length - 1,
      final index => index + by,
    };
    if (i < 0 || i >= _playlist.length) return;
    showAt(i);
  }

  /// Uderza pokazany akord, zatrzymując progresję.
  void strum(StrumStyle style) {
    final chord = name == null ? null : _chosen(name!);
    if (chord == null) return;
    pause();
    sound.strum(ChordVoicing.fromChord(chord, _instrument), style);
  }

  // ---------------------------------------------------------------------
  // Odtwarzanie

  bool get playing => _playback != null;

  /// Uderzeń na minutę; akord trwa dwa uderzenia. Nowe tempo obowiązuje od
  /// następnego [applyTempo].
  double get bpm => _bpm;

  set bpm(double value) {
    _bpm = value;
    notifyListeners();
  }

  /// Czas na akord przy [bpm].
  Duration get step => Duration(milliseconds: (120000 / _bpm).round());

  /// Czas na akord grającej progresji (jej [step], gdy
  /// się zaczęła), którego dźwięk się trzyma, gdy wybierane jest nowe tempo.
  Duration get runStep => _runStep;

  /// Ile akordów zaczęło brzmieć: rośnie, gdy zaczyna się każdy akord
  /// progresji, więc to, co pokazuje jego czas, może zacząć od nowa.
  int get chordsStarted => _chordsStarted;

  /// Gra progresję od akordu [from], domyślnie pokazanego
  /// (pierwszego, gdy pokazany jest inny akord).
  void play([int? from]) {
    from ??= _index ?? 0;
    _stopPlayback();
    if (_playlist.isEmpty) {
      // Nie ma nic do zagrania na tym instrumencie.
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
      // Zatrzymana tu albo zastąpiona nowym przebiegiem: nic więcej do roboty.
      if (!identical(_playback, playback)) return;
      _playback = null;
      // Odegrana do końca, wraca na początek. Ucięta innym dźwiękiem (
      // akord stuknięty na gryfie) albo zakończona błędem, zostaje na akordzie, na którym
      // była; błąd pokazuje aplikacja, zob. SamplePlayer.failures.
      if (end is PlaybackFinished) _index = 0;
      if (!_disposed) notifyListeners();
    });
  }

  /// Zatrzymuje progresję; zostaje na akordzie, na którym była.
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

  /// Gra dalej w ustawionym [bpm], od brzmiącego akordu.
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

  /// [chordName] w palcowaniu wybranym dla niego; null, gdy instrument
  /// nie ma jego diagramu.
  Chord? _chosen(String chordName) {
    final list = chordVariants(chordName, _instrument);
    if (list.isEmpty) return null;
    return list[_variantOf(chordName).clamp(0, list.length - 1)];
  }

  /// Akord playlisty do pokazania dla [chordName]: pierwszy
  /// o tej nazwie — liczy się też własna nazwa diagramu, bo inne instrumenty
  /// odrzucają rozszerzenia — albo pierwszy akord; null, gdy playlista
  /// jest pusta.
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
