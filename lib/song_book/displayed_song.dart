// Bez Fluttera: śpiewnik (`SongBook`) czyta też generator i narzędzia.

import 'song.dart';
import 'song_user_state.dart';

/// Piosenka do pokazania: pełna piosenka ([song]) i to, co użytkownik przy
/// niej ustawił ([state]). Stan czytany na bieżąco z magazynu — zmiana
/// transpozycji widać od razu, bez ponownego otwierania piosenki.
///
/// Apka i strona dostają ją z `SongBook.open`, zawsze z pełnej piosenki —
/// nie da się pokazać niewczytanej. Bez magazynu stanu — podgląd bez oceny
/// i transpozycji (edytor, porównanie).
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

}
