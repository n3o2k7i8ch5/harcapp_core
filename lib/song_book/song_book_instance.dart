// Bez Fluttera: jak sam `SongBook`.

import 'song_book.dart';

/// Miejsce na jeden śpiewnik apki albo strony (nikt nie otworzy drugiego
/// połączenia z bazą): otwierany raz ([open]) i zostaje otwarty. Wołający
/// w trakcie otwierania dostają ten sam śpiewnik; nieudane otwarcie zamyka
/// go i da się ponowić.
final class SongBookInstance{

  SongBook? _book;

  /// Trwające otwarcie [_book].
  Future<SongBook>? _opening;

  /// Śpiewnik, jeśli już otwarty; `null` — przed otwarciem.
  SongBook? get bookOrNull => _book;

  /// Otwiera śpiewnik (nowy z [newSongBook], wczytany [SongBook.load]); gdy
  /// już otwarty — zwraca go bez wczytywania.
  Future<SongBook> open(SongBook Function() newSongBook) async {
    final SongBook? existing = _book;
    if(existing != null) return existing;
    final Future<SongBook> opening = _opening ??= _open(newSongBook);
    try {
      return await opening;
    } finally {
      if(identical(_opening, opening)) _opening = null;
    }
  }

  Future<SongBook> _open(SongBook Function() newSongBook) async {
    final SongBook book = newSongBook();
    try {
      await book.load();
    } on Object {
      // Błąd zamykania nie przesłoni błędu wczytania.
      try {
        await book.close();
      } on Object catch(_) {}
      rethrow;
    }
    return _book = book;
  }

  /// Podstawia śpiewnik — tylko dla testów.
  set bookForTest(SongBook? book){
    _book = book;
    _opening = null;
  }

}
