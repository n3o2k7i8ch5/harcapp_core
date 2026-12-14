import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'song_book_asset.dart';
import 'song_book_db.dart';
import 'song_repository.dart';
import 'tmp_own_songs.dart';

export 'song_book_asset.dart';
export 'song_book_db.dart' show SongBookDb;
export 'song_repository.dart';
export 'tmp_own_songs.dart' show TmpOwnSongStore, TmpNoOwnSongStore;

/// [SongRepository] na bazie drift (SQLite; na webie SQLite w WebAssembly).
/// Śpiewnik siedzi w bazie — przy [open] wgrywany z [SongBookAsset], gdy
/// zmieniła się jego wersja. W pamięci zostają tylko nagłówki.
///
/// Własne piosenki na razie w [TmpOwnSongs] (plik, w pamięci) — do bazy
/// przejdą w MR3.
class DriftSongRepository implements SongRepository{

  static const String _infoVersion = 'book_version';
  static const String _infoErrors = 'book_errors';

  final SongBookDb? _db;
  final SongBookAsset? _book;
  final TmpOwnSongs _own;

  /// [db] i [book] razem — śpiewnik; bez nich same własne piosenki (wątek
  /// synchronizacji).
  DriftSongRepository({
    SongBookDb? db,
    SongBookAsset? book,
    TmpOwnSongStore ownStore = const TmpNoOwnSongStore(),
  }): assert((db == null) == (book == null)),
      _db = db, _book = book, _own = TmpOwnSongs(ownStore);

  /// Baza śpiewnika apki i strony. Na webie potrzebuje `sqlite3.wasm`
  /// i `drift_worker.js` w katalogu `web/`.
  static SongBookDb openDb() => SongBookDb(driftDatabase(
    name: 'song_book',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  ));

  List<SongHeader> _official = const [];
  List<SongHeader> _conf = const [];
  Map<String, SongHeader> _bookById = const {};
  List<String> _bookErrors = const [];

  @override
  List<String> get errors => List.unmodifiable([..._bookErrors, ..._own.errors]);

  @override
  Future<void> open() async {
    final SongBookDb? db = _db;
    if(db != null){
      await _importIfChanged(db, _book!);
      await _loadHeaders(db);
    }
    await _own.load();
  }

  Future<void> _importIfChanged(SongBookDb db, SongBookAsset book) async {
    final String? version = await book.version();
    if(version == null || version == await db.info(_infoVersion)) return;
    final import = await book.load();
    await db.transaction(() async {
      await db.delete(db.bookSongs).go();
      await db.batch((b) => b.insertAll(db.bookSongs, import.rows));
      await db.setInfo(_infoErrors, jsonEncode(import.errors));
      await db.setInfo(_infoVersion, version);
    });
  }

  Future<void> _loadHeaders(SongBookDb db) async {
    final t = db.bookSongs;
    final query = db.selectOnly(t)
      ..addColumns([t.id, t.pool, t.meta, t.hasChords])
      ..orderBy([OrderingTerm.asc(t.position)]);
    final List<SongHeader> official = [], conf = [];
    final Map<String, SongHeader> byId = {};
    for(final row in await query.get()){
      final String id = row.read(t.id)!;
      final SongPool pool = t.pool.converter.fromSql(row.read(t.pool)!);
      final SongHeader header = SongHeader.fromSongMap(id, pool, jsonDecode(row.read(t.meta)!), hasChords: row.read(t.hasChords));
      (pool == SongPool.conf? conf: official).add(header);
      byId[id] = header;
    }
    final List<String> errors = List<String>.from(jsonDecode(await db.info(_infoErrors)??'[]'));
    // Podmiana na końcu, bez `await` po drodze — przy odświeżaniu nikt nie
    // zobaczy pustego spisu.
    _official = official;
    _conf = conf;
    _bookById = byId;
    _bookErrors = errors;
  }

  @override
  Future<void> close() async => _db?.close();

  @override
  List<SongHeader> headers(SongPool pool) => switch(pool){
    SongPool.official => List.unmodifiable(_official),
    SongPool.conf => List.unmodifiable(_conf),
    SongPool.own => _own.headers,
  };

  @override
  SongHeader? header(String id) => _own.header(id) ?? _bookById[id];

  @override
  Future<String?> code(String id) async {
    final String? own = _own.code(id);
    if(own != null) return own;
    final SongBookDb? db = _db;
    if(db == null) return null;
    final t = db.bookSongs;
    final query = db.selectOnly(t)..addColumns([t.code])..where(t.id.equals(id));
    return (await query.getSingleOrNull())?.read(t.code);
  }

  @override
  Future<SongContent?> content(String id) async {
    final String? songCode = await code(id);
    if(songCode == null) return null;
    return SongContent.fromSongMap(jsonDecode(songCode));
  }

  @override
  Future<Map<String, String>> codesOf(SongPool pool) async {
    if(pool == SongPool.own) return _own.codes;
    final SongBookDb? db = _db;
    if(db == null) return {};
    final t = db.bookSongs;
    final query = db.selectOnly(t)
      ..addColumns([t.id, t.code])
      ..where(t.pool.equalsValue(pool))
      ..orderBy([OrderingTerm.asc(t.position)]);
    return {for(final row in await query.get()) row.read(t.id)!: row.read(t.code)!};
  }

  @override
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools}) async {
    final Set<SongPool> searched = pools??SongPool.values.toSet();
    final Set<String> result = {};

    final SongBookDb? db = _db;
    final List<SongPool> bookPools = searched.where((p) => p != SongPool.own).toList();
    if(db != null && bookPools.isNotEmpty){
      final t = db.bookSongs;
      // `instr`, nie LIKE: `%` i `_` we frazie to zwykłe znaki.
      final Expression<int> found = FunctionCallExpression<int>('instr', [t.searchText, Variable.withString(searchablePhrase)]);
      final query = db.selectOnly(t)
        ..addColumns([t.id])
        ..where(t.pool.isIn([for(final p in bookPools) p.name]) & found.isBiggerThanValue(0));
      result.addAll([for(final row in await query.get()) row.read(t.id)!]);
    }

    if(searched.contains(SongPool.own))
      for(final header in _own.headers)
        if(_own.hasText(header.id, searchablePhrase)) result.add(header.id);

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
