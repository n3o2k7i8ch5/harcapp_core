import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../song_content.dart';
import '../song_header.dart';
import '../song_map_keys.dart';
import '../song_pool.dart';
import '../song_search_fields.dart';
import 'db/open_native.dart' if (dart.library.js_interop) 'db/open_web.dart';
import 'db/published_songs_db.dart';
import 'published_songs_asset.dart';
import 'published_songs_codec.dart';

/// Źródło opublikowanych piosenek śpiewnika (oficjalnych i ukrytych, tylko do odczytu).
abstract class PublishedSongsStore{

  Future<void> open();

  Future<void> close();

  /// Id piosenek, których nie dało się odczytać przy [open].
  List<String> get errors;

  /// Nagłówki piosenek z puli ([SongPool.official] albo [SongPool.hidden])
  /// w kolejności śpiewnika.
  List<SongHeader> headers(SongPool pool);

  SongHeader? header(String id);

  Future<String?> code(String id);

  Future<SongContent?> content(String id);

  /// Kody wszystkich piosenek z puli w kolejności [headers]: id → kod.
  Future<Map<String, String>> allCodes(SongPool pool);

  /// Id piosenek z wybranych pul, których słowa zawierają [searchablePhrase].
  Future<Set<String>> idsWithText(String searchablePhrase, {required Set<SongPool> pools});

  /// Piosenki z wybranych pul pasujące do [searchablePhrase] (niepustej, po
  /// `searchableString`): id → jak pasuje — jak [SongSearchFields.match].
  /// [registeredEmails] — adresy osób z rejestru, których imię pasuje do
  /// frazy (`registeredEmailsMatching`).
  Future<Map<String, SongSearchMatch>> search(String searchablePhrase, {required Set<SongPool> pools, required Set<String> registeredEmails});

  /// Osoby dodające piosenki z puli, w kolejności [headers]: id → osoby.
  /// Tylko piosenki, które je mają.
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool);

}

/// [PublishedSongsStore] na bazie SQLite (drift; na webie SQLite w WebAssembly).
/// Plik bazy buduje generator z YAML-i — store tylko z niego czyta, a w pamięci
/// trzyma wyłącznie nagłówki.
class DriftPublishedSongsStore implements PublishedSongsStore{

  final Future<PublishedSongsDb> Function() _openDb;
  PublishedSongsDb? _db;

  DriftPublishedSongsStore(this._openDb);

  /// Śpiewnik z assetów `harcapp_core`. W apce kopia w pliku [path],
  /// podmieniana, gdy w assetach jest nowsza wersja; na stronie w pamięci
  /// ([path] niepotrzebne; potrzebny `sqlite3.wasm` w katalogu `web/`).
  factory DriftPublishedSongsStore.bundled({String? path}) =>
      DriftPublishedSongsStore(() => openPublishedSongsDb(publishedSongsAsset(), path: path));

  /// Śpiewnik z podanego [asset] (np. z bajtów w testach).
  factory DriftPublishedSongsStore.fromAsset(BundledDbAsset asset, {String? path}) =>
      DriftPublishedSongsStore(() => openPublishedSongsDb(asset, path: path));

  List<SongHeader> _official = const [];
  List<SongHeader> _hidden = const [];
  Map<String, SongHeader> _byId = const {};
  List<String> _errors = const [];

  @override
  List<String> get errors => List.unmodifiable(_errors);

  @override
  Future<void> open() async {
    final PublishedSongsDb db = _db ??= await _openDb();
    await _loadHeaders(db);
  }

  Future<void> _loadHeaders(PublishedSongsDb db) async {
    final t = db.songs;
    final query = db.selectOnly(t)
      ..addColumns([t.id, t.pool, t.title, t.performers, t.tags, t.ytVideoId, t.hasChords])
      ..orderBy([OrderingTerm.asc(t.position)]);
    final List<SongHeader> official = [], hidden = [];
    final Map<String, SongHeader> byId = {};
    final List<String> errors = [];
    for(final row in await query.get()){
      final String id = row.read(t.id)!;
      try {
        final SongPool pool = t.pool.converter.fromSql(row.read(t.pool)!);
        // Tylko pola nagłówka — metadane treści daje [content].
        final SongHeader header = SongHeader(
          id: id,
          pool: pool,
          title: row.read(t.title)!,
          performers: _strings(row.read(t.performers)!),
          tags: _strings(row.read(t.tags)!),
          youtubeVideoId: row.read(t.ytVideoId),
          hasChords: row.read(t.hasChords)!,
        );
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
    _byId = byId;
    _errors = errors;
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
    SongPool.own => const [],
  };

  @override
  SongHeader? header(String id) => _byId[id];

  @override
  Future<String?> code(String id) async {
    final PublishedSongsDb? db = _db;
    if(db == null) return null;
    final t = db.songs;
    final query = db.selectOnly(t)..addColumns([t.metaMap, t.body])..where(t.id.equals(id));
    final row = await query.getSingleOrNull();
    if(row == null) return null;
    return songCodeOf(row.read(t.metaMap)!, row.read(t.body)!);
  }

  @override
  Future<SongContent?> content(String id) async {
    final PublishedSongsDb? db = _db;
    if(db == null) return null;
    final t = db.songs;
    final query = db.selectOnly(t)..addColumns([t.metaMap, t.body])..where(t.id.equals(id));
    final row = await query.getSingleOrNull();
    if(row == null) return null;
    return SongContent.fromSongMap(songMapOf(row.read(t.metaMap)!, row.read(t.body)!));
  }

  @override
  Future<Map<String, String>> allCodes(SongPool pool) async {
    final PublishedSongsDb? db = _db;
    if(db == null || pool == SongPool.own) return {};
    final t = db.songs;
    final query = db.selectOnly(t)
      ..addColumns([t.id, t.metaMap, t.body])
      ..where(t.pool.equalsValue(pool))
      ..orderBy([OrderingTerm.asc(t.position)]);
    return {
      for(final row in await query.get())
        row.read(t.id)!: songCodeOf(row.read(t.metaMap)!, row.read(t.body)!),
    };
  }

  @override
  Future<Set<String>> idsWithText(String searchablePhrase, {required Set<SongPool> pools}) async {
    final PublishedSongsDb? db = _db;
    final List<SongPool> bookPools = pools.where((p) => p != SongPool.own).toList();
    if(db == null || bookPools.isEmpty) return {};
    final t = db.songs;
    // `instr`, nie LIKE: `%` i `_` we frazie to zwykłe znaki.
    final Expression<int> found = FunctionCallExpression<int>('instr', [t.searchText, Variable.withString(searchablePhrase)]);
    final query = db.selectOnly(t)
      ..addColumns([t.id])
      ..where(t.pool.isIn([for(final p in bookPools) p.name]) & found.isBiggerThanValue(0));
    return {for(final row in await query.get()) row.read(t.id)!};
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String searchablePhrase, {required Set<SongPool> pools, required Set<String> registeredEmails}) async {
    final PublishedSongsDb? db = _db;
    final List<SongPool> bookPools = pools.where((p) => p != SongPool.own).toList();
    if(db == null || bookPools.isEmpty || searchablePhrase.isEmpty) return {};
    // Te same progi co [SongSearchFields.match]. `instr`, nie LIKE: `%` i `_`
    // we frazie to zwykłe znaki. Adresy z rejestru jako lista JSON.
    final rows = await db.customSelect(
      'SELECT id, lvl FROM ('
        'SELECT id, pool, CASE'
        ' WHEN instr(search_titles, char(10) || ?1) > 0 THEN 0'
        ' WHEN instr(search_titles, ?1) > 0 THEN 1'
        ' WHEN instr(search_meta, ?1) > 0 THEN 2'
        ' WHEN instr(search_text, ?1) > 0 THEN 3'
        ' WHEN instr(search_contributors, ?1) > 0'
        '  OR EXISTS (SELECT 1 FROM json_each(?2) e WHERE instr(songs.contrib_emails, char(10) || e.value || char(10)) > 0) THEN 4'
        ' END AS lvl FROM songs'
      ') WHERE lvl IS NOT NULL AND pool IN (${[for(int i=0; i<bookPools.length; i++) '?${i + 3}'].join(', ')})',
      variables: [
        Variable.withString(searchablePhrase),
        Variable.withString(jsonEncode(registeredEmails.toList())),
        for(final p in bookPools) Variable.withString(p.name),
      ],
      readsFrom: {db.songs},
    ).get();
    return {
      for(final row in rows)
        row.read<String>('id'): SongSearchMatch.values[row.read<int>('lvl')],
    };
  }

  @override
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async {
    final PublishedSongsDb? db = _db;
    if(db == null || pool == SongPool.own) return {};
    // Z bazy tylko sama lista — bez parsowania całej reszty mapy.
    final rows = await db.customSelect(
      "SELECT id, json_extract(meta_map, '\$.${SongKeys.PARAM_CONTRIB_REFS}') AS refs FROM songs"
      " WHERE pool = ?1 AND json_array_length(meta_map, '\$.${SongKeys.PARAM_CONTRIB_REFS}') > 0"
      ' ORDER BY position',
      variables: [Variable.withString(pool.name)],
      readsFrom: {db.songs},
    ).get();
    return {
      for(final row in rows)
        row.read<String>('id'): [
          for(final ref in jsonDecode(row.read<String>('refs')) as List)
            ContributorRef.fromApiRespMap(ref),
        ],
    };
  }

  static List<String> _strings(String json) => (jsonDecode(json) as List).cast<String>();

}
