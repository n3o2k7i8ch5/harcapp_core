import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../parse_song.dart';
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

  /// Piosenki z wybranych pul pasujące do [searchablePhrase] (niepustej, po
  /// `searchableString`): id → jak pasuje — jak [SongSearchFields.match]
  /// (`publishedSongMatchSql`).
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
    final rows = await db.customSelect(publishedSongHeadersSql, readsFrom: {db.songs, db.songParts}).get();
    final List<SongHeader> official = [], hidden = [];
    final Map<String, SongHeader> byId = {};
    final List<String> errors = [];
    for(final row in rows){
      final String id = row.read<String>('id');
      try {
        final SongHeader header = publishedSongHeaderOf(row.data);
        (header.isHidden? hidden: official).add(header);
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

  /// Całe piosenki spełniające [where] ([publishedSongsSql]) w kolejności
  /// śpiewnika — złożone z kolumn i wierszy części, bez żadnej kopii mapy.
  Future<List<ParsedSong>> _songs(PublishedSongsDb db, String where, [List<Variable> variables = const []]) async {
    final sql = publishedSongsSql(where);
    Future<List<Map<String, Object?>>> rows(String query, Set<ResultSetImplementation> tables) async => [
      for(final row in await db.customSelect(query, variables: variables, readsFrom: tables).get()) row.data,
    ];
    return publishedSongsOf(
      await rows(sql.songs, {db.songs}),
      await rows(sql.parts, {db.songs, db.songParts}),
      await rows(sql.contributors, {db.songs, db.songContributors}),
    );
  }

  Future<ParsedSong?> _song(String id) async {
    final PublishedSongsDb? db = _db;
    if(db == null) return null;
    return (await _songs(db, 'songs.id = ?1', [Variable.withString(id)])).firstOrNull;
  }

  @override
  Future<String?> code(String id) async {
    final ParsedSong? song = await _song(id);
    return song == null? null: jsonEncode(songToMap(song));
  }

  @override
  Future<SongContent?> content(String id) async => (await _song(id))?.content;

  @override
  Future<Map<String, String>> allCodes(SongPool pool) async {
    final PublishedSongsDb? db = _db;
    if(db == null || pool == SongPool.own) return {};
    return {
      for(final song in await _songs(db, publishedSongPoolSql(pool)))
        song.header.id: jsonEncode(songToMap(song)),
    };
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String searchablePhrase, {required Set<SongPool> pools, required Set<String> registeredEmails}) async {
    final PublishedSongsDb? db = _db;
    final List<SongPool> bookPools = pools.where((p) => p != SongPool.own).toList();
    if(db == null || bookPools.isEmpty || searchablePhrase.isEmpty) return {};
    final rows = await db.customSelect(
      'SELECT id, lvl FROM ('
        'SELECT id, $publishedSongMatchSql AS lvl FROM songs'
        ' WHERE ${bookPools.map(publishedSongPoolSql).join(' OR ')}'
      ') WHERE lvl IS NOT NULL',
      variables: [
        Variable.withString(searchablePhrase),
        Variable.withString(jsonEncode(registeredEmails.toList())),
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
    final rows = await db.customSelect(
      'SELECT c.* FROM song_contributors c JOIN songs ON songs.id = c.song_id'
      ' WHERE ${publishedSongPoolSql(pool)} ORDER BY songs.position, c.position',
      readsFrom: {db.songs, db.songContributors},
    ).get();
    final Map<String, List<ContributorRef>> refs = {};
    for(final row in rows)
      (refs[row.read<String>('song_id')] ??= []).add(publishedContributorRefOf(row.data));
    return refs;
  }

}
