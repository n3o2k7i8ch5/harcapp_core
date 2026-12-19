import '../song.dart';
import '../song_store.dart';

/// Piosenki własne: [SongStore] z zapisem, pula tylko [SongPool.own]. Zapis
/// idzie tu (`SongBook.own`), nie przez `SongBook`. Implementacja:
/// `DriftOwnSongStore`. [changes] działa też przed [load].
abstract interface class OwnSongStore implements SongStore{

  /// Id piosenek zmienionych albo usuniętych przez [save], [saveAll]
  /// i [delete] — po zapisie, ze spisem już aktualnym, jeszcze zanim zapis
  /// się skończy.
  Stream<Set<String>> get changes;

  /// JSON piosenki tak, jak leży w źródle — dokładnie ten zapisany
  /// (synchronizacja wysyła go bez zmian). `null`, gdy piosenki nie ma albo
  /// jej JSON-a nie da się odczytać.
  Future<String?> songJson(String id);

  /// Zapisuje piosenkę (nową lub zmienioną); po zapisie spis jest aktualny.
  /// Nieudany zapis rzuca i nic nie zmienia; rzuca też przy id z przedrostkiem
  /// śpiewnika (`checkOwnSongId`).
  Future<void> save(Song song);

  /// [save] dla wielu piosenek, wszystkie albo żadna (import); przy złym id
  /// żadna nie jest zapisana.
  Future<void> saveAll(Iterable<Song> songs);

  /// Usuwa piosenkę, także taką, której JSON-a nie da się odczytać (jest
  /// w [errors]). `false`, gdy jej nie ma.
  Future<bool> delete(String id);

}
