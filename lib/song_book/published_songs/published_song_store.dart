import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../song.dart';
import '../song_search_fields.dart';
import '../song_store.dart';
import '../songs_db/song_rows.dart';
import '../songs_db/song_search_index.dart';
import 'db/open_native.dart' if (dart.library.js_interop) 'db/open_web.dart';
import 'db/published_songs_db.dart';
import 'published_songs_asset.dart';

/// Śpiewnik: piosenki oficjalne i ukryte, tylko do odczytu, z bazy SQLite
/// (drift; na stronie SQLite w WebAssembly). Plik bazy buduje generator
/// z YAML-i — store tylko z niego czyta, a w pamięci trzyma wyłącznie
/// nagłówki.
class PublishedSongStore implements SongStore{

  final Future<PublishedSongsDb> Function() _openDb;
  PublishedSongsDb? _db;

  PublishedSongStore(this._openDb);

  /// Śpiewnik z assetów `harcapp_core`. W apce kopia w pliku [path],
  /// podmieniana, gdy w assetach jest nowsza wersja; na stronie w pamięci
  /// ([path] niepotrzebne; potrzebny `sqlite3.wasm` w katalogu `web/`).
  factory PublishedSongStore.bundled({String? path}) =>
      PublishedSongStore(() => openPublishedSongsDb(publishedSongsAsset(), path: path));

  /// Śpiewnik z podanego [asset] (np. z bajtów w testach).
  factory PublishedSongStore.fromAsset(BundledDbAsset asset, {String? path}) =>
      PublishedSongStore(() => openPublishedSongsDb(asset, path: path));

  /// Listy niezmienne, podmieniane przy [load] — [headers] oddaje je bez
  /// kopiowania.
  List<SongHeader> _official = const [];
  List<SongHeader> _hidden = const [];
  Map<String, SongHeader> _byId = const {};
  List<String> _errors = const [];

  @override
  List<String> get errors => List.unmodifiable(_errors);

  @override
  Future<void> load() async {
    final PublishedSongsDb db = _db ??= await _openDb();
    final (:headers, :errors) = await readSongHeaders(db.songTables);
    final List<SongHeader> official = [], hidden = [];
    for(final header in headers)
      (header.isHidden? hidden: official).add(header);
    // Podmiana na końcu, bez `await` po drodze — przy odświeżaniu nikt nie
    // zobaczy pustego spisu.
    _official = List.unmodifiable(official);
    _hidden = List.unmodifiable(hidden);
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
    SongPool.official => _official,
    SongPool.hidden => _hidden,
    SongPool.own => const [],
  };

  @override
  SongHeader? header(String id) => _byId[id];

  @override
  Future<Song?> song(String id) async {
    final PublishedSongsDb? db = _db;
    return db == null? null: readSong(db.songTables, id);
  }

  @override
  Future<List<Song>> songs(SongPool pool) async {
    final PublishedSongsDb? db = _db;
    if(db == null || pool.isOwn) return const [];
    return readSongs(db.songTables, pool);
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String words, {
    required Set<SongPool> pools,
    required Set<String> registeredEmails,
  }) async {
    final PublishedSongsDb? db = _db;
    if(db == null || words.isEmpty || pools.every((pool) => pool.isOwn)) return {};
    return searchSongs(db.songTables, words, pools: pools, registeredEmails: registeredEmails);
  }

  /// Osoby dodające piosenki z puli ([SongPool.official] albo
  /// [SongPool.hidden]), w kolejności [headers]: id → osoby. Tylko piosenki,
  /// które je mają. Dla rankingu osób dodających.
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async {
    final PublishedSongsDb? db = _db;
    if(db == null || pool.isOwn) return {};
    return readContributorRefs(db.songTables, pool);
  }

}
