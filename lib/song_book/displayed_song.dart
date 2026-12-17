// Bez Fluttera: śpiewnik (`SongBook`) czyta też generator i narzędzia.

import 'song.dart';
import 'song_user_state.dart';

/// Piosenka do pokazania: pełna piosenka ([song]) i to, co użytkownik przy
/// niej ustawił ([state]). Stan czytany na bieżąco z magazynu — zmiana
/// transpozycji widać od razu, bez ponownego otwierania piosenki.
///
/// Zawsze z pełnej piosenki — nie da się pokazać niewczytanej. Piosenki
/// śpiewnika daje `SongBook.open` (ze stanem użytkownika i pamięcią
/// otwartych); kto ma piosenkę spoza śpiewnika (edytor, porównanie), tworzy
/// ją sam, zwykle bez magazynu stanu — wtedy bez oceny i transpozycji.
final class DisplayedSong{

  final Song song;
  final SongUserStateReader? _userStates;

  DisplayedSong(this.song, [this._userStates]);

  String get id => song.id;
  SongHeader get header => song.header;
  SongContent get content => song.content;

  /// Ocena i transpozycja — stan z chwili odczytu, nie zapamiętany.
  SongUserState get state => _userStates?.of(id) ?? SongUserState.none;

  /// Chwyty po transpozycji użytkownika ([SongContent.chordsShiftedBy]).
  String get chords => content.chordsShiftedBy(state.chordShift);

}
