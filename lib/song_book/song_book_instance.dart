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
    // `opening` przypisane, zanim `_open` dojdzie do sprawdzenia.
    late final Future<SongBook> opening;
    opening = _opening ??= _open(newSongBook, isCurrent: () => identical(_opening, opening));
    try {
      return await opening;
    } finally {
      if(identical(_opening, opening)) _opening = null;
    }
  }

  /// [isCurrent] — czy to otwarcie nadal jest [_opening]; porzucone (przez
  /// [bookForTest]) zamyka swój śpiewnik zamiast go zapisać.
  Future<SongBook> _open(SongBook Function() newSongBook, {required bool Function() isCurrent}) async {
    final SongBook book = newSongBook();
    try {
      await book.load();
    } on Object {
      await _closeQuietly(book);
      rethrow;
    }
    if(!isCurrent()){
      await _closeQuietly(book);
      throw StateError('SongBookInstance._open: otwarcie przerwane przez bookForTest');
    }
    return _book = book;
  }

  /// Zamyka [book]; błąd zamykania nie przesłoni właściwego błędu.
  static Future<void> _closeQuietly(SongBook book) async {
    try {
      await book.close();
    } on Object catch(_) {}
  }

  /// Podstawia śpiewnik — tylko dla testów.
  set bookForTest(SongBook? book){
    _book = book;
    _opening = null;
  }

}
