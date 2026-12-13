/// Gdzie leżą własne piosenki użytkownika. Dostarcza je apka — rdzeń nie
/// wie, czy to plik, czy coś innego.
abstract class OwnSongStore{
  /// Kody własnych piosenek: id → kod (jak `SongRepository.code`). Także
  /// tych, których nie da się odczytać — repozytorium odkłada je na bok.
  Future<Map<String, String>> readAll();
  /// Zapisuje wszystkie kody naraz.
  Future<void> writeAll(Map<String, String> codes);
}

/// Brak własnych piosenek (np. strona WWW).
class NoOwnSongStore implements OwnSongStore{
  const NoOwnSongStore();
  @override
  Future<Map<String, String>> readAll() async => {};
  @override
  Future<void> writeAll(Map<String, String> codes) async {}
}
