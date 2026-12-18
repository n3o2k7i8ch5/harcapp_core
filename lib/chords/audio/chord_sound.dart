import 'dart:async';

import 'package:harcapp_core/audio/playback.dart';
import 'package:harcapp_core/audio/sample_player.dart';

import '../model/chord_voicing.dart';
import '../model/strum_plan.dart';
import 'chord_score.dart';

/// Gra akordy i pojedyncze struny instrumentu z progami. Ponowne szarpnięcie
/// struny tłumi nutę, która jeszcze brzmiała, jak na prawdziwym; nowe uderzenie lub
/// progresja ucina wszystko. Każde uderzenie struny jest ogłaszane w [hits], żeby
/// widget pokazujący akord mógł ją podświetlić.
class ChordSound {
  ChordSound([SamplePlayer? player]) : player = player ?? SamplePlayer.instance;

  static final ChordSound instance = ChordSound();

  final SamplePlayer player;

  final StreamController<StringHit> _hits = StreamController.broadcast();

  /// Struny szarpane pojedynczo i wciąż brzmiące, wg struny.
  final Map<int, Playback> _strings = {};

  /// Brzmiące uderzenie lub progresja.
  Playback? _nowPlaying;

  /// Każda struna w chwili uderzenia, niezależnie od tego, co ją gra.
  Stream<StringHit> get hits => _hits.stream;

  /// Trzyma nagrania [v] załadowane, żeby dotyk grał od razu.
  SampleLease hold(ChordVoicing v) => player.hold(recordingsOf(v));

  /// Jedna struna, [velocity] 0..1; wytłumiona struna milczy.
  Playback playString(ChordVoicing v, int string, {double velocity = 0.8}) {
    if (v.isMuted(string)) return _play(const ChordScore([], hits: []));
    _strings.remove(string)?.cutOff();
    final playback = _strings[string] = _play(stringScore(v, string, velocity));
    playback.done.then((_) {
      if (identical(_strings[string], playback)) _strings.remove(string);
    });
    return playback;
  }

  /// Cały akord, uderzony lub grany struna po strunie.
  Playback strum(ChordVoicing v, StrumStyle style) {
    _cutOffAll();
    return _nowPlaying = _play(strumScore(v, style));
  }

  /// Gra [chords] jeden po drugim, co [step], każdy jednym uderzeniem w dół,
  /// każda struna według zegara silnika; akord brzmi do uderzenia następnego.
  /// [onChord] dostaje indeks akordu, gdy zaczyna brzmieć.
  /// [failureMessage] mówi użytkownikowi, że nie da się zagrać, zob. [Playback].
  Playback playProgression(
    List<ChordVoicing> chords, {
    required Duration step,
    void Function(int index)? onChord,
    String? failureMessage,
  }) {
    _cutOffAll();
    return _nowPlaying = _play(
      progressionScore(chords, step),
      onChord: onChord,
      failureMessage: failureMessage,
    );
  }

  /// Tłumi każdą wciąż brzmiącą strunę i zatrzymuje uderzenie lub progresję.
  void stop() {
    _nowPlaying?.stop();
    _nowPlaying = null;
    for (final string in [..._strings.values]) string.stop();
  }

  void _cutOffAll() {
    _nowPlaying?.cutOff();
    _nowPlaying = null;
    for (final string in [..._strings.values]) string.cutOff();
  }

  Playback _play(
    ChordScore score, {
    void Function(int index)? onChord,
    String? failureMessage,
  }) => Playback(
    Score(
      score.notes,
      cues: [
        // Akord zaczyna się, zanim jego struny się podświetlą.
        if (onChord != null)
          for (int i = 0; i < score.chordStarts.length; i++)
            (score.chordStarts[i], () => onChord(i)),
        for (final (at, hit) in score.hits) (at, () => _hits.add(hit)),
      ],
      end: score.end,
    ),
    player: player,
    failureMessage: failureMessage,
  );
}
