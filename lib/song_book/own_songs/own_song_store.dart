import '../song.dart';
import '../song_store.dart';

/// Piosenki własne użytkownika: [SongStore] z zapisem. Pula — tylko
/// [SongPool.own]. Zapis idzie wprost tutaj (`SongBook.own`), a nie przez
/// `SongBook`, który tylko czyta.
abstract interface class OwnSongStore implements SongStore{

  /// Zapisuje piosenkę — nową albo zmienioną. Gdy zapis się skończy, spis
  /// jest aktualny; nieudany zapis rzuca i nie zmienia niczego. Rzuca też,
  /// gdy id ma przedrostek śpiewnika ([checkOwnSongId]).
  Future<void> save(Song song);

  /// [save] dla wielu piosenek naraz, jednym zapisem (import, migracja). Gdy
  /// któraś ma złe id, nic nie jest zapisane. Pusta lista — nic się nie
  /// dzieje.
  Future<void> saveAll(Iterable<Song> songs);

  /// Usuwa piosenkę. `false`, gdy jej nie było. Nieudany zapis rzuca i nie
  /// zmienia niczego.
  Future<bool> delete(String id);

  /// Id piosenek zmienionych albo usuniętych przez [save], [saveAll]
  /// i [delete] — po zapisie, ze spisem już aktualnym.
  Stream<Set<String>> get changes;

}

/// Id własnej piosenki nie może mieć przedrostka śpiewnika — inaczej
/// zasłoniłaby piosenkę śpiewnika o tym samym id.
void checkOwnSongId(String id){
  if(SongPool.ofId(id) != SongPool.own)
    throw ArgumentError.value(id, 'id', 'Id własnej piosenki z przedrostkiem śpiewnika');
}
