import 'dart:convert';

import 'package:drift/drift.dart';

import '../source/published_songs_asset.dart';
import 'published_songs_db_native.dart' if (dart.library.js_interop) 'published_songs_db_web.dart';
import 'published_song_row.dart';
import 'published_songs_db.dart';
import 'song_repository.dart';
import 'tmp_own_songs.dart';

export '../source/published_songs_asset.dart';
export 'published_songs_db.dart' show PublishedSongsDb;
export 'song_repository.dart';
export 'tmp_own_songs.dart' show TmpOwnSongStore, TmpNoOwnSongStore;

/// [SongRepository] na bazie drift (SQLite; na webie SQLite w WebAssembly).
/// Śpiewnik to gotowy plik bazy z assetów, budowany z YAML-i — repozytorium
/// tylko z niego czyta. W pamięci zostają tylko nagłówki.
///
/// Własne piosenki na razie w [TmpOwnSongs] (plik, w pamięci) — do osobnej
/// bazy przejdą w MR3.
class DriftSongRepository implements SongRepository{

  final Future<PublishedSongsDb> Function()? _openPublishedSongsDb;
  final TmpOwnSongs _own;
  PublishedSongsDb? _db;

  /// [openPublishedSongsDb] otwiera bazę opublikowanych piosenek (zwykle
  /// [openBundledPublishedSongsDb]); bez niego same własne piosenki (wątek
  /// synchronizacji).
  DriftSongRepository({
    Future<PublishedSongsDb> Function()? openPublishedSongsDb,
    TmpOwnSongStore ownStore = const TmpNoOwnSongStore(),
  }): _openPublishedSongsDb = openPublishedSongsDb, _own = TmpOwnSongs(ownStore);

  /// Baza śpiewnika z assetów `harcapp_core`. W apce kopia w pliku [path],
  /// podmieniana, gdy w assetach jest nowsza wersja; na stronie w pamięci
  /// ([path] niepotrzebne; potrzebny `sqlite3.wasm` w katalogu `web/`).
  static Future<PublishedSongsDb> openBundledPublishedSongsDb({String? path}) =>
      openPublishedSongsDb(PublishedSongsAsset.bundled(), path: path);

  List<SongHeader> _official = const [];
  List<SongHeader> _hidden = const [];
  Map<String, SongHeader> _publishedById = const {};
  List<String> _publishedErrors = const [];

  @override
  List<String> get errors => List.unmodifiable([..._publishedErrors, ..._own.errors]);

  /// Śpiewnik otwiera się raz (zmienia się tylko z aktualizacją apki);
  /// kolejne wywołania odświeżają spis i własne piosenki.
  @override
  Future<void> open() async {
    final Future<PublishedSongsDb> Function()? openPublishedSongsDb = _openPublishedSongsDb;
    if(openPublishedSongsDb != null){
      final PublishedSongsDb db = _db ??= await openPublishedSongsDb();
      await _loadHeaders(db);
    }
    await _own.load();
  }

  Future<void> _loadHeaders(PublishedSongsDb db) async {
    final t = db.songs;
    final query = db.selectOnly(t)
      ..addColumns([t.id, t.pool, t.headerMap, t.hasChords])
      ..orderBy([OrderingTerm.asc(t.position)]);
    final List<SongHeader> official = [], hidden = [];
    final Map<String, SongHeader> byId = {};
    final List<String> errors = [];
    for(final row in await query.get()){
      final String id = row.read(t.id)!;
      try {
        final SongPool pool = t.pool.converter.fromSql(row.read(t.pool)!);
        final SongHeader header = SongHeader.fromSongMap(id, pool, jsonDecode(row.read(t.headerMap)!), hasChords: row.read(t.hasChords));
        (pool == SongPool.hidden? hidden: official).add(header);
        byId[id] = header;
      } on Object {
        errors.add(id);
      }
    }
    // Podmiana na końcu, bez `await` po drodze — przy odświeżaniu nikt nie
    // zobaczy pustego spisu.
    _official = official;
    _hidden = hidden;
    _publishedById = byId;
    _publishedErrors = errors;
  }

  @override
  Future<void> close() async {
    final PublishedSongsDb? db = _db;
    _db = null;
    await db?.close();
  }

  @override
  List<SongHeader> headers(SongPool pool) => switch(pool){
    SongPool.official => List.unmodifiable(_official),
    SongPool.hidden => List.unmodifiable(_hidden),
    SongPool.own => _own.headers,
  };

  @override
  SongHeader? header(String id) => _own.header(id) ?? _publishedById[id];

  @override
  Future<String?> code(String id) async {
    final String? own = _own.code(id);
    if(own != null) return own;
    final PublishedSongsDb? db = _db;
    if(db == null) return null;
    final t = db.songs;
    final query = db.selectOnly(t)..addColumns([t.headerMap, t.body])..where(t.id.equals(id));
    final row = await query.getSingleOrNull();
    if(row == null) return null;
    return songCodeOf(row.read(t.headerMap)!, row.read(t.body)!);
  }

  /// Do treści wystarczą części — nagłówka nie trzeba czytać.
  @override
  Future<SongContent?> content(String id) async {
    final String? own = _own.code(id);
    if(own != null) return SongContent.fromSongMap(jsonDecode(own));
    final PublishedSongsDb? db = _db;
    if(db == null) return null;
    final t = db.songs;
    final query = db.selectOnly(t)..addColumns([t.body])..where(t.id.equals(id));
    final row = await query.getSingleOrNull();
    if(row == null) return null;
    return SongContent.fromSongMap(decodeSongBody(row.read(t.body)!));
  }

  @override
  Future<Map<String, String>> allCodes(SongPool pool) async {
    if(pool == SongPool.own) return _own.codes;
    final PublishedSongsDb? db = _db;
    if(db == null) return {};
    final t = db.songs;
    final query = db.selectOnly(t)
      ..addColumns([t.id, t.headerMap, t.body])
      ..where(t.pool.equalsValue(pool))
      ..orderBy([OrderingTerm.asc(t.position)]);
    return {
      for(final row in await query.get())
        row.read(t.id)!: songCodeOf(row.read(t.headerMap)!, row.read(t.body)!),
    };
  }

  @override
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools}) async {
    final Set<SongPool> searched = pools??SongPool.values.toSet();
    final Set<String> result = {};

    final PublishedSongsDb? db = _db;
    final List<SongPool> bookPools = searched.where((p) => p != SongPool.own).toList();
    if(db != null && bookPools.isNotEmpty){
      final t = db.songs;
      // `instr`, nie LIKE: `%` i `_` we frazie to zwykłe znaki.
      final Expression<int> found = FunctionCallExpression<int>('instr', [t.searchText, Variable.withString(searchablePhrase)]);
      final query = db.selectOnly(t)
        ..addColumns([t.id])
        ..where(t.pool.isIn([for(final p in bookPools) p.name]) & found.isBiggerThanValue(0));
      result.addAll([for(final row in await query.get()) row.read(t.id)!]);
    }

    if(searched.contains(SongPool.own))
      for(final header in _own.headers)
        if(_own.textContains(header.id, searchablePhrase)) result.add(header.id);

    return result;
  }

  @override
  Future<SongHeader> saveOwn(String id, String code) async =>
      (await saveOwnAll({id: code})).single;

  @override
  Future<List<SongHeader>> saveOwnAll(Map<String, String> codes) => _own.saveAll(codes);

  @override
  Future<bool> deleteOwn(String id) => _own.delete(id);

}
