// Bez Fluttera: śpiewnik (`SongBook`) czyta też generator i narzędzia.

import 'dart:async';

import '../logger.dart';
import 'song.dart';
import 'song_user_state.dart';

/// Piosenka do pokazania: pełna piosenka ([song]) i ustawienia użytkownika
/// ([state]). Stan jest czytany na bieżąco z magazynu, więc zmianę
/// transpozycji widać bez ponownego otwarcia; [transposeBy] zapisuje ją
/// w tym magazynie. Piosenki śpiewnika daje `SongBook.open`; kto ma piosenkę
/// spoza śpiewnika (edytor, porównanie), tworzy ją sam, zwykle bez magazynu
/// stanu — wtedy bez oceny i transpozycji.
final class DisplayedSong{

  final Song song;
  final SongUserStateStore? _userStates;

  DisplayedSong(this.song, [this._userStates]);

  String get id => song.id;
  SongHeader get header => song.header;
  SongContent get content => song.content;

  /// Ocena i transpozycja — stan z chwili odczytu, nie zapamiętany.
  SongUserState get state => _userStates?.of(id) ?? SongUserState.none;

  /// Chwyty po transpozycji użytkownika ([SongContent.chordsShiftedBy]).
  String get chords => content.chordsShiftedBy(state.chordShift);

  /// Czy jest magazyn, w którym zapisze się transpozycja ([transposeBy]).
  bool get canTranspose => _userStates != null;

  /// Transponuje o [semitones] półtonów (ujemne — w dół) i zwraca nową
  /// transpozycję. Zapis bez czekania: nowa wartość jest w [state] od razu,
  /// nieudany zapis trafia do logu. Tylko gdy [canTranspose].
  int transposeBy(int semitones){
    final SongUserStateStore? userStates = _userStates;
    if(userStates == null)
      throw StateError('DisplayedSong.transposeBy: song $id has no SongUserStateStore');
    final int chordShift = shiftedChordShift(state.chordShift, semitones);
    unawaited(userStates.setChordShift(id, chordShift).catchError((Object e){
      logger.e('DisplayedSong.transposeBy: cannot save chord shift of "$id".\n$e');
    }));
    return chordShift;
  }

}
