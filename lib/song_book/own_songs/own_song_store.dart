import 'dart:async';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song.dart';
import '../song_search_fields.dart';
import '../song_store.dart';
import '../songs_db/song_rows.dart';
import '../songs_db/song_search_index.dart';
import 'db/own_songs_db.dart';
import 'own_song_code.dart';

/// Piosenki własne użytkownika: [SongStore] z zapisem, z bazy
/// [OwnSongsDb]. Pula — tylko [SongPool.own]. Zapis idzie wprost tutaj
/// (`SongBook.own`), a nie przez `SongBook`, który tylko czyta.
///
/// W pamięci tylko nagłówki, alfabetycznie po tytule. Piosenki czytane
/// z kodów, szukanie — w indeksie bazy, tym samym kodem, co w śpiewniku
/// ([searchSongs]).
class OwnSongStore implements SongStore{

  final Future<OwnSongsDb> Function() _openDb;
  OwnSongsDb? _db;

  /// [openDb] otwiera bazę przy pierwszym [load] (w apce
  /// `openOwnSongsDb`).
  OwnSongStore(this._openDb);

  /// Nagłówki alfabetycznie po tytule; lista niezmienna, podmieniana przy
  /// każdej zmianie spisu — [headers] oddaje ją bez kopiowania.
  List<SongHeader> _headers = const [];
  Map<String, SongHeader> _byId = const {};
  List<String> _errors = const [];

  // Synchronicznie: słuchacze (`SongBook` zapomina zmienione otwarte
  // piosenki) dostają zmianę, zanim zapis się skończy.
  final StreamController<Set<String>> _changes = StreamController.broadcast(sync: true);

  OwnSongsDb get _openedDb => _db ?? (throw StateError('Piosenki własne jeszcze nie wczytane.'));

  /// Id piosenek zmienionych albo usuniętych przez [save], [saveAll]
  /// i [delete] — po zapisie, ze spisem już aktualnym, jeszcze zanim zapis
  /// się skończy.
  Stream<Set<String>> get changes => _changes.stream;

  /// Piosenki, których kodu nie da się odczytać, i te, których nagłówka
  /// nie da się odczytać z indeksu. Kody tych pierwszych zostają w bazie.
  @override
  List<String> get errors => List.unmodifiable(_errors);

  /// Koniec ostatniej operacji. [load], [saveAll], [delete] i [close] idą
  /// po kolei: transakcje bazy porządkują zapisy w bazie, ale nie stan
  /// w pamięci (spis, błędy, otwarta baza) między kolejnymi `await`. Każda
  /// operacja bierze stan po poprzedniej; błąd jednej nie blokuje następnych.
  Future<void> _queue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action){
    final Future<T> next = _queue.then((_) => action());
    _queue = next.then((_){}, onError: (_, _){});
    return next;
  }

  @override
  Future<void> load() => _serialized(() async {
    final OwnSongsDb db = _db ??= await _openDb();
    final (:headers, :errors) = await readSongHeaders(db.songTables);
    final List<String> broken = await db.brokenIds();
    // Podmiana na końcu, bez `await` po drodze — przy odświeżaniu nikt nie
    // zobaczy pustego spisu.
    _setHeaders(headers);
    _errors = [...broken, ...errors];
  });

  void _setHeaders(Iterable<SongHeader> headers){
    _headers = List.unmodifiable(headers.toList()..sort((a, b) => compareText(a.title, b.title)));
    _byId = {for(final header in _headers) header.id: header};
  }

  @override
  Future<void> close() => _serialized(() async {
    final OwnSongsDb? db = _db;
    _db = null;
    try {
      await db?.close();
    } finally {
      await _changes.close();
    }
  });

  @override
  List<SongHeader> headers(SongPool pool) => pool.isOwn? _headers: const [];

  @override
  SongHeader? header(String id) => _byId[id];

  @override
  Future<Song?> song(String id) async => switch(await code(id)){
    final code? => ownSongFromCode(id, code),
    null => null,
  };

  /// Kod piosenki tak, jak leży w bazie — dokładnie ten zapisany
  /// (synchronizacja wysyła go bez zmian). `null`, gdy piosenki nie ma albo
  /// jej kodu nie da się odczytać.
  Future<String?> code(String id) => _openedDb.code(id);

  @override
  Future<List<Song>> songs(SongPool pool) async {
    if(!pool.isOwn) return const [];
    final Map<String, String> codes = await _openedDb.codes();
    return [
      for(final header in _headers)
        if(codes[header.id] case final code?) ownSongFromCode(header.id, code),
    ];
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String words, {
    required Set<SongPool> pools,
    required Set<String> registeredEmails,
  }) async {
    if(!pools.contains(SongPool.own)) return {};
    return searchSongs(_openedDb.songTables, words, pools: const {SongPool.own}, registeredEmails: registeredEmails);
  }

  /// Zapisuje piosenkę — nową albo zmienioną. Gdy zapis się skończy, spis
  /// jest aktualny; nieudany zapis rzuca i nie zmienia niczego. Rzuca też,
  /// gdy id ma przedrostek śpiewnika ([checkOwnSongId]).
  Future<void> save(Song song) => saveAll([song]);

  /// [save] dla wielu piosenek naraz, jedną transakcją (import). Gdy
  /// któraś ma złe id, nic nie jest zapisane. Pusta lista — nic się nie
  /// dzieje.
  Future<void> saveAll(Iterable<Song> songs) async {
    final Map<String, Song> saved = {for(final song in songs) song.id: song};
    if(saved.isEmpty) return;
    // Złe id przerywa, zanim cokolwiek się zmieni.
    saved.keys.forEach(checkOwnSongId);
    return _serialized(() async {
      await _openedDb.writeCodes({
        for(final song in saved.values) song.id: ownSongCode(song),
      });
      _setHeaders([
        for(final header in _headers) if(!saved.containsKey(header.id)) header,
        for(final song in saved.values) song.header,
      ]);
      _errors = [for(final id in _errors) if(!saved.containsKey(id)) id];
      _changes.add(saved.keys.toSet());
    });
  }

  /// Usuwa piosenkę. `false`, gdy jej nie ma w spisie. Nieudany zapis rzuca
  /// i nie zmienia niczego.
  Future<bool> delete(String id) => _serialized(() async {
    if(!_byId.containsKey(id)) return false;
    final bool deleted = await _openedDb.deleteCode(id);
    _setHeaders([for(final header in _headers) if(header.id != id) header]);
    if(deleted) _changes.add({id});
    return deleted;
  });

}
