// Bez Fluttera: jak sam `SongBook`.

import 'package:meta/meta.dart';

import '../logger.dart';
import 'song_book.dart';

/// Trzyma śpiewnik apki albo strony — jeden, bo nikt nie otworzy drugiego
/// połączenia z bazą. Śpiewnik składa [_newSongBook]; [open] wczytuje go
/// raz i potem zwraca ten sam. Wołający w trakcie otwierania dostają ten
/// sam śpiewnik; nieudane otwarcie zamyka go i da się ponowić.
final class SongBookHolder{

  final SongBook Function() _newSongBook;

  SongBookHolder(this._newSongBook);

  SongBook? _book;

  /// Trwające otwarcie [_book].
  Future<SongBook>? _opening;

  /// Śpiewnik, jeśli już otwarty; `null` — przed otwarciem.
  SongBook? get bookOrNull => _book;

  /// Otwiera śpiewnik (nowy, wczytany [SongBook.load]); gdy już otwarty —
  /// zwraca go bez wczytywania.
  Future<SongBook> open() async {
    final SongBook? existing = _book;
    if(existing != null) return existing;
    final Future<SongBook> opening = _opening ??= _open();
    try {
      return await opening;
    } finally {
      if(identical(_opening, opening)) _opening = null;
    }
  }

  Future<SongBook> _open() async {
    final SongBook book = _newSongBook();
    try {
      await book.load();
    } on Object {
      // Błąd zamykania nie przesłoni błędu wczytania.
      try {
        await book.close();
      } on Object catch(e) {
        logger.w('SongBookHolder._open: close after failed load failed.\n$e');
      }
      rethrow;
    }
    return _book = book;
  }

  /// Podstawia śpiewnik (`null` — jak przed otwarciem); trwające otwarcie
  /// przestaje się liczyć.
  @visibleForTesting
  void replaceBookForTest(SongBook? book){
    _book = book;
    _opening = null;
  }

}
