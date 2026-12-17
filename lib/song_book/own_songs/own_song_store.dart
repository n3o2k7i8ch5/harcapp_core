import '../song.dart';
import '../song_store.dart';

/// Piosenki własne użytkownika: [SongStore] z zapisem, pula tylko
/// [SongPool.own]. Zapis idzie wprost tutaj (`SongBook.own`), a nie przez
/// `SongBook`, który tylko czyta. Implementacja na bazie SQLite —
/// `DriftOwnSongStore`.
///
/// [changes] działa też przed [load] — `SongBook` słucha go od początku.
abstract interface class OwnSongStore implements SongStore{

  /// Id piosenek zmienionych albo usuniętych przez [save], [saveAll]
  /// i [delete] — po zapisie, ze spisem już aktualnym, jeszcze zanim zapis
  /// się skończy.
  Stream<Set<String>> get changes;

  /// Kod piosenki tak, jak leży w źródle — dokładnie ten zapisany
  /// (synchronizacja wysyła go bez zmian). `null`, gdy piosenki nie ma albo
  /// jej kodu nie da się odczytać.
  Future<String?> code(String id);

  /// Zapisuje piosenkę — nową albo zmienioną. Gdy zapis się skończy, spis
  /// jest aktualny; nieudany zapis rzuca i nie zmienia niczego. Rzuca też,
  /// gdy id ma przedrostek śpiewnika (`checkOwnSongId`).
  Future<void> save(Song song);

  /// [save] dla wielu piosenek naraz, wszystkie albo żadna (import). Gdy
  /// któraś ma złe id, nic nie jest zapisane. Pusta lista — nic się nie
  /// dzieje.
  Future<void> saveAll(Iterable<Song> songs);

  /// Usuwa piosenkę, także taką, której kodu nie da się odczytać (jest
  /// w [errors]). `false`, gdy jej nie ma.
  Future<bool> delete(String id);

}
