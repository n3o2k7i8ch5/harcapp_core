/// Gdzie leżą własne piosenki użytkownika. Dostarcza je apka — rdzeń nie
/// wie, czy to plik, czy coś innego.
///
/// Tymczasowe — zniknie po przejściu śpiewnika na bazę.
abstract class TmpOwnSongStore{
  /// Kody własnych piosenek: id → kod (jak `SongRepository.code`). Także
  /// tych, których nie da się odczytać — repozytorium odkłada je na bok.
  Future<Map<String, String>> readAll();
  /// Zapisuje wszystkie kody naraz.
  Future<void> writeAll(Map<String, String> codes);
}

/// Brak własnych piosenek (np. strona WWW).
class TmpNoOwnSongStore implements TmpOwnSongStore{
  const TmpNoOwnSongStore();
  @override
  Future<Map<String, String>> readAll() async => {};
  @override
  Future<void> writeAll(Map<String, String> codes) async {}
}
