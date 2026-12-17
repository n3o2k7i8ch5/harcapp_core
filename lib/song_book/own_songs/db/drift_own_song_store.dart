import 'dart:async';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../../song.dart';
import '../../song_search_fields.dart';
import '../../songs_db/read_songs.dart';
import '../../songs_db/song_search_index.dart';
import '../own_song_code.dart';
import '../own_song_store.dart';
import 'own_songs_db.dart';

typedef _Index = ({List<SongHeader> headers, Map<String, SongHeader> byId, List<String> errors});

/// [OwnSongStore] z bazy [OwnSongsDb]. W pamięci tylko nagłówki,
/// alfabetycznie po tytule. Piosenki czytane z kodów, szukanie — w indeksie
/// bazy, tym samym kodem, co w śpiewniku ([searchSongs]).
class DriftOwnSongStore implements OwnSongStore{

  final Future<OwnSongsDb> Function() _openDb;
  OwnSongsDb? _db;
  bool _closed = false;

  /// Spis po ostatniej operacji; `null` przed pierwszym [load] i po [close].
  _Index? _index;

  /// [openDb] otwiera bazę przy pierwszym [load] (w apce `openOwnSongsDb`).
  DriftOwnSongStore(this._openDb);

  // Synchronicznie: słuchacze (`SongBook` zapomina zmienione otwarte
  // piosenki) dostają zmianę, zanim zapis się skończy.
  final StreamController<Set<String>> _changes = StreamController.broadcast(sync: true);

  _Index get _loaded => _index ?? (throw StateError('Piosenki własne niewczytane albo zamknięte.'));

  OwnSongsDb get _loadedDb{
    _loaded;
    return _db!;
  }

  /// Nagłówki alfabetycznie po tytule, listy niezmienne — [headers] i
  /// [errors] oddają je bez kopiowania.
  static _Index _indexOf(Iterable<SongHeader> headers, Iterable<String> errors){
    final List<SongHeader> sorted = headers.toList()..sort((a, b) => compareText(a.title, b.title));
    return (
      headers: List.unmodifiable(sorted),
      byId: {for(final header in sorted) header.id: header},
      errors: List.unmodifiable(errors),
    );
  }

  @override
  Set<SongPool> get pools => const {SongPool.own};

  @override
  Stream<Set<String>> get changes => _changes.stream;

  /// Piosenki, których kodu nie da się odczytać, i te, których nagłówka
  /// nie da się odczytać z indeksu. Kody tych pierwszych zostają w bazie.
  @override
  List<String> get errors => _loaded.errors;

  /// Koniec ostatniej operacji. [load], [saveAll], [delete] i [close] idą
  /// po kolei: transakcje bazy porządkują zapisy w bazie, ale nie stan
  /// w pamięci między kolejnymi `await`. Błąd jednej operacji nie blokuje
  /// następnych.
  Future<void> _queue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action){
    final Future<T> next = _queue.then((_) => action());
    _queue = next.then((_){}, onError: (_, _){});
    return next;
  }

  @override
  Future<void> load() => _serialized(() async {
    if(_closed) throw StateError('Piosenki własne zamknięte.');
    final OwnSongsDb db = _db ??= await _openDb();
    final (:headers, :errors) = await readSongHeaders(db.songTables);
    final List<String> broken = await db.brokenIds();
    // Podmiana na końcu — przy odświeżaniu nikt nie zobaczy pustego spisu.
    _index = _indexOf(headers, [...broken, ...errors]);
  });

  @override
  Future<void> close() => _serialized(() async {
    if(_closed) return;
    _closed = true;
    _index = null;
    final OwnSongsDb? db = _db;
    _db = null;
    try {
      await db?.close();
    } finally {
      await _changes.close();
    }
  });

  @override
  List<SongHeader> headers(SongPool pool){
    assert(pool.isOwn, 'Pula spoza piosenek własnych: $pool');
    return _loaded.headers;
  }

  @override
  SongHeader? header(String id) => _loaded.byId[id];

  @override
  Future<Song?> song(String id) async => switch(await code(id)){
    final code? => ownSongFromCode(id, code),
    null => null,
  };

  @override
  Future<String?> code(String id) async => _loadedDb.code(id);

  @override
  Future<List<Song>> songs(SongPool pool) async {
    assert(pool.isOwn, 'Pula spoza piosenek własnych: $pool');
    final Map<String, String> codes = await _loadedDb.codes();
    return [
      for(final header in _loaded.headers)
        if(codes[header.id] case final code?) ownSongFromCode(header.id, code),
    ];
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) async {
    assert(pools.every((pool) => pool.isOwn), 'Pule spoza piosenek własnych: $pools');
    return searchSongs(_loadedDb.songTables, phrase, pools: pools);
  }

  @override
  Future<void> save(Song song) => saveAll([song]);

  @override
  Future<void> saveAll(Iterable<Song> songs) async {
    final Map<String, Song> saved = {for(final song in songs) song.id: song};
    // Złe id przerywa, zanim cokolwiek się zmieni.
    saved.keys.forEach(checkOwnSongId);
    return _serialized(() async {
      final _Index index = _loaded;
      if(saved.isEmpty) return;
      await _loadedDb.writeCodes({
        for(final song in saved.values) song.id: ownSongCode(song),
      });
      _index = _indexOf([
        for(final header in index.headers) if(!saved.containsKey(header.id)) header,
        for(final song in saved.values) song.header,
      ], [
        for(final id in index.errors) if(!saved.containsKey(id)) id,
      ]);
      _changes.add(saved.keys.toSet());
    });
  }

  @override
  Future<bool> delete(String id) => _serialized(() async {
    final _Index index = _loaded;
    if(!await _loadedDb.deleteCode(id)) return false;
    _index = _indexOf(
      [for(final header in index.headers) if(header.id != id) header],
      [for(final error in index.errors) if(error != id) error],
    );
    _changes.add({id});
    return true;
  });

}
