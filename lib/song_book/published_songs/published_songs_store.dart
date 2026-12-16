import 'dart:convert';

import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../parse_song.dart';
import '../song_search_fields.dart';
import 'db/open_native.dart' if (dart.library.js_interop) 'db/open_web.dart';
import 'db/published_songs_db.dart';
import 'published_songs_asset.dart';
import 'song_rows.dart';
import 'song_search_index.dart';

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
  /// `searchableWords`): id → jak pasuje — jak [SongSearchFields.match]
  /// (`searchPublishedSongs`).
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
    final (:headers, :errors) = await readPublishedSongHeaders(db);
    final List<SongHeader> official = [], hidden = [];
    for(final header in headers)
      (header.isHidden? hidden: official).add(header);
    // Podmiana na końcu, bez `await` po drodze — przy odświeżaniu nikt nie
    // zobaczy pustego spisu.
    _official = official;
    _hidden = hidden;
    _byId = {for(final header in headers) header.id: header};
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

  Future<ParsedSong?> _song(String id) async {
    final PublishedSongsDb? db = _db;
    return db == null? null: readPublishedSong(db, id);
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
    if(db == null || pool.isOwn) return {};
    return {
      for(final song in await readPublishedSongs(db, pool))
        song.header.id: jsonEncode(songToMap(song)),
    };
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String searchablePhrase, {required Set<SongPool> pools, required Set<String> registeredEmails}) async {
    final PublishedSongsDb? db = _db;
    if(db == null) return {};
    return searchPublishedSongs(db, searchablePhrase, pools: pools, registeredEmails: registeredEmails);
  }

  @override
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async {
    final PublishedSongsDb? db = _db;
    if(db == null || pool.isOwn) return {};
    return readPublishedContributorRefs(db, pool);
  }

}
