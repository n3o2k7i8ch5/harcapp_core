import 'package:harcapp_core/comm_classes/serial_queue.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../../song.dart';
import '../../song_search_fields.dart';
import '../published_song_store.dart';
import '../published_songs_asset.dart';
import 'open_native.dart' if (dart.library.js_interop) 'open_web.dart';
import 'published_songs_db.dart';

typedef _Index = ({
  List<SongHeader> official,
  List<SongHeader> hidden,
  Map<String, SongHeader> byId,
  List<String> errors,
});

/// [PublishedSongStore] z bazy SQLite (drift; na stronie SQLite
/// w WebAssembly). Plik bazy buduje generator z YAML-i — store tylko z niego
/// czyta, a w pamięci trzyma wyłącznie nagłówki.
class DriftPublishedSongStore implements PublishedSongStore{

  final Future<PublishedSongsDb> Function() _openDb;
  PublishedSongsDb? _db;
  bool _closed = false;

  /// Spis z ostatniego [load]; `null` przed nim i po [close].
  _Index? _index;

  /// [openDb] otwiera bazę przy pierwszym [load].
  DriftPublishedSongStore(this._openDb);

  /// Śpiewnik z assetów `harcapp_core`. W apce kopia w pliku [path],
  /// podmieniana, gdy w assetach jest nowsza wersja; na stronie w pamięci
  /// ([path] niepotrzebne; potrzebny `sqlite3.wasm` w katalogu `web/`).
  factory DriftPublishedSongStore.bundled({String? path}) =>
      DriftPublishedSongStore(() => openPublishedSongsDb(publishedSongsAsset(), path: path));

  /// Śpiewnik z podanego [asset] (np. z bajtów w testach).
  factory DriftPublishedSongStore.fromAsset(BundledDbAsset asset, {String? path}) =>
      DriftPublishedSongStore(() => openPublishedSongsDb(asset, path: path));

  _Index get _loaded => _index ?? (throw StateError('DriftPublishedSongStore: niewczytany albo zamknięty.'));

  PublishedSongsDb get _loadedDb{
    _loaded;
    return _db!;
  }

  @override
  Set<SongPool> get pools => const {SongPool.official, SongPool.hidden};

  @override
  List<String> get errors => _loaded.errors;

  /// [load] i [close] idą po kolei: [close] w trakcie [load] zamyka też
  /// bazę, którą ten dopiero otwiera, a nakładające się pierwsze [load]
  /// otwierają ją raz.
  final SerialQueue _queue = SerialQueue();

  @override
  Future<void> load() => _queue.run(() async {
    if(_closed) throw StateError('DriftPublishedSongStore: zamknięty.');
    final PublishedSongsDb db = _db ??= await _openDb();
    final (:headers, :errors) = await db.readHeaders();
    final List<SongHeader> official = [], hidden = [];
    for(final header in headers){
      (header.isHidden? hidden: official).add(header);
    }
    // Podmiana na końcu, bez `await` po drodze — przy odświeżaniu nikt nie
    // zobaczy pustego spisu.
    _index = (
      official: List.unmodifiable(official),
      hidden: List.unmodifiable(hidden),
      byId: {for(final header in headers) header.id: header},
      errors: List.unmodifiable(errors),
    );
  });

  @override
  Future<void> close() => _queue.run(() async {
    if(_closed) return;
    _closed = true;
    _index = null;
    final PublishedSongsDb? db = _db;
    _db = null;
    await db?.close();
  });

  @override
  List<SongHeader> headers(SongPool pool){
    assert(pools.contains(pool), 'DriftPublishedSongStore: pula spoza pools: $pool');
    final _Index index = _loaded;
    return switch(pool){
      SongPool.official => index.official,
      SongPool.hidden => index.hidden,
      SongPool.own => const [],
    };
  }

  @override
  SongHeader? header(String id) => _loaded.byId[id];

  @override
  Future<Song?> song(String id) async => _loadedDb.readSong(id);

  @override
  Future<List<Song>> songs(SongPool pool) async {
    assert(pools.contains(pool), 'DriftPublishedSongStore: pula spoza pools: $pool');
    return _loadedDb.readSongs(pool);
  }

  @override
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) async {
    assert(pools.every(this.pools.contains), 'DriftPublishedSongStore: pule spoza pools: $pools');
    return _loadedDb.search(phrase, pools: pools);
  }

  @override
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async {
    assert(pools.contains(pool), 'DriftPublishedSongStore: pula spoza pools: $pool');
    return _loadedDb.readContributorRefs(pool);
  }

}
