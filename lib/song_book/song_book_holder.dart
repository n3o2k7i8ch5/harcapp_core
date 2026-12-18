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
    // `opening` przypisane, zanim `_open` dojdzie do sprawdzenia.
    late final Future<SongBook> opening;
    opening = _opening ??= _open(isCurrent: () => identical(_opening, opening));
    try {
      return await opening;
    } finally {
      if(identical(_opening, opening)) _opening = null;
    }
  }

  /// [isCurrent] — czy to otwarcie nadal jest [_opening]; porzucone (przez
  /// [replaceBookForTest]) zamyka swój śpiewnik zamiast go zapisać.
  Future<SongBook> _open({required bool Function() isCurrent}) async {
    final SongBook book = _newSongBook();
    try {
      await book.load();
    } on Object {
      await _closeQuietly(book);
      rethrow;
    }
    if(!isCurrent()){
      await _closeQuietly(book);
      throw StateError('SongBookHolder._open: opening abandoned by replaceBookForTest');
    }
    return _book = book;
  }

  /// Zamyka [book]; błąd zamykania trafia do logu i nie przesłoni
  /// właściwego błędu.
  static Future<void> _closeQuietly(SongBook book) async {
    try {
      await book.close();
    } on Object catch(e) {
      logger.w('SongBookHolder._closeQuietly: cannot close SongBook.\n$e');
    }
  }

  /// Podstawia śpiewnik (`null` — jak przed otwarciem); trwające otwarcie
  /// przestaje się liczyć.
  @visibleForTesting
  void replaceBookForTest(SongBook? book){
    _book = book;
    _opening = null;
  }

}
