// Bez Fluttera: śpiewnik (`SongBook`) czyta też generator i narzędzia.

import 'dart:async';

import 'song.dart';
import 'song_user_state.dart';

/// Piosenka do pokazania: pełna piosenka ([song]) i ustawienia użytkownika
/// ([state]). Stan jest czytany na bieżąco z magazynu, więc zmiana
/// transpozycji widać bez ponownego otwierania. Piosenki śpiewnika daje
/// `SongBook.open`; kto ma piosenkę spoza śpiewnika (edytor, porównanie),
/// tworzy ją sam, zwykle bez magazynu stanu — wtedy bez oceny i transpozycji.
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

  /// Czy jest magazyn, w którym zapisze się transpozycja.
  bool get canTranspose => _userStates != null;

  /// Transpozycja o półton w górę; zwraca nową. Zapis bez czekania: nowa
  /// wartość jest w [state] od razu. Tylko gdy [canTranspose].
  int transposeUp() => _transposeBy(1);

  /// Transpozycja o półton w dół; jak [transposeUp].
  int transposeDown() => _transposeBy(-1);

  int _transposeBy(int semitones){
    final SongUserStateStore? userStates = _userStates;
    if(userStates == null)
      throw StateError('DisplayedSong._transposeBy: song $id has no SongUserStateStore');
    final int chordShift = chordShiftBySemitones(state.chordShift, semitones);
    unawaited(userStates.setChordShift(id, chordShift));
    return chordShift;
  }

}
