import 'dart:async';

import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'displayed_song.dart';
import 'opened_songs.dart';
import 'own_songs/own_song_store.dart';
import 'published_songs/published_song_store.dart';
import 'song.dart';
import 'song_search.dart';
import 'song_store.dart';
import 'song_user_state.dart';

export 'displayed_song.dart';

/// Śpiewnik: jedyne wejście apki i strony do piosenek. Składa źródła
/// ([PublishedSongStore], [OwnSongStore]) i kieruje pytanie do źródła tej puli
/// ([SongStore.pools]) — z przedrostka id ([SongPool.ofId]) albo podanej
/// wprost. Brak źródła (np. strona bez własnych) to brak jego piosenek.
/// [open] daje piosenkę ze stanem użytkownika z [userStates]; ostatnio
/// otwierane trzyma [OpenedSongs], zmiana własnej piosenki usuwa ją stamtąd
/// i trafia do [changes]. Sam tylko czyta — zapis idzie przez [own]
/// i [userStates].
class SongBook{

  final PublishedSongStore? _published;

  /// Piosenki własne — także do zapisu. `null`, gdy ich nie ma (strona).
  final OwnSongStore? own;

  /// Ocena i transpozycja otwieranych piosenek ([open]) — także do zapisu.
  /// `null`, gdy piosenki są bez stanu użytkownika (narzędzia).
  final SongUserStateStore? userStates;

  /// Ile otwartych piosenek ([open]) trzymać w pamięci.
  final int openedCapacity;

  /// Źródło każdej puli, która jakieś ma.
  final Map<SongPool, SongStore> _storeOfPool;

  late final OpenedSongs _opened = OpenedSongs(capacity: openedCapacity, read: _read);

  SongBook({
    PublishedSongStore? published,
    this.own,
    this.userStates,
    this.openedCapacity = 40,
  }): _published = published,
      _storeOfPool = _storesByPool([
        if(published case final published?) published,
        if(own case final own?) own,
      ]) {
    _ownChanges = own?.changes.listen(_onOwnChanged);
  }

  static Map<SongPool, SongStore> _storesByPool(List<SongStore> stores){
    final Map<SongPool, SongStore> byPool = {};
    for(final store in stores){
      for(final pool in store.pools){
        if(byPool.containsKey(pool)) throw ArgumentError('SongBook: dwa SongStore z puli $pool.');
        byPool[pool] = store;
      }
    }
    return byPool;
  }

  Iterable<SongStore> get _stores => [
    if(_published case final published?) published,
    if(own case final own?) own,
  ];

  StreamSubscription<Set<String>>? _ownChanges;
  final StreamController<Set<String>> _changes = StreamController.broadcast();

  /// Id piosenek, które się zmieniły albo zniknęły: własnych — po zapisie,
  /// ze spisem już aktualnym; po ponownym [load] — wszystkich sprzed
  /// i po nim (cały spis mógł się zmienić). Kto pokazuje którąś z nich,
  /// otwiera ją od nowa ([open]).
  Stream<Set<String>> get changes => _changes.stream;

  bool _loaded = false;

  /// Czy już zamknięty ([close]) — także w trakcie [load].
  bool _closed = false;

  /// Wczytuje spis wszystkich źródeł ([SongStore.load]); kolejne wołanie
  /// wczytuje go od nowa, zapomina otwarte piosenki ([open]) i ogłasza
  /// to w [changes]. Wołania w trakcie innego czekają na jego koniec.
  /// Zamknięcie ([close]) w trakcie przerywa wczytywanie bez błędu; po nim
  /// [load] rzuca.
  Future<void> load() async {
    if(_closed) throw StateError('SongBook: zamknięty.');
    final Future<void> loading = _loading = _loadAfter(_loading);
    try {
      await loading;
    } finally {
      if(identical(_loading, loading)) _loading = null;
    }
  }

  Future<void>? _loading;

  // Nie `SerialQueue`: ta zaczyna dopiero w następnej mikrotasce, a [load]
  // bez poprzedniego zaczyna od razu — [close] zaraz po nim przerywa je
  // w trakcie wczytywania, a nie przed nim.
  Future<void> _loadAfter(Future<void>? previous) async {
    if(previous != null){
      try {
        await previous;
      } on Object {
        // Błąd poprzedniego dostał jego wołający.
      }
      // Zamknięty, czekając: jak zamknięty w trakcie.
      if(_closed) return;
    }
    final bool reload = _loaded;
    final Set<String> before = reload? _allIds(): const {};
    try {
      // Pętla z klamrami: DDC (strona w trybie debug) kończy `for-in` bez
      // klamer z `await` w środku po pierwszym obrocie.
      for(final store in _stores){
        // Zamknięty w trakcie: kolejne źródła już zamknięte.
        if(_closed) return;
        await store.load();
      }
      if(!_closed) _loaded = true;
    } finally {
      _opened.forget();
      // Zamknięty w trakcie: spisu już nie ma, `changes` zamknięte.
      if(reload && !_closed){
        final Set<String> changed = {...before, ..._allIds()};
        if(changed.isNotEmpty) _changes.add(changed);
      }
    }
  }

  Set<String> _allIds() => {
    for(final pool in SongPool.values)
      for(final header in headers(pool)) header.id,
  };

  /// Zamyka wszystkie źródła — każde, także gdy wcześniejsze rzuci. Potem
  /// [load] i metody czytające ze źródeł rzucają. Kolejne wołania czekają
  /// na to samo zamknięcie.
  Future<void> close() => _closing ??= _close();

  Future<void>? _closing;

  Future<void> _close() async {
    _closed = true;
    await _ownChanges?.cancel();
    _opened.forget();
    try {
      await _published?.close();
    } finally {
      try {
        await own?.close();
      } finally {
        await _changes.close();
      }
    }
  }

  List<String> get errors => List.unmodifiable([
    for(final store in _stores) ...store.errors,
  ]);

  /// Nagłówki piosenek z puli w kolejności śpiewnika ([SongStore.headers]).
  List<SongHeader> headers(SongPool pool) => _storeOfPool[pool]?.headers(pool) ?? const [];

  /// Jak [SongStore.header], z dowolnej puli.
  SongHeader? header(String id) => _storeOfPool[SongPool.ofId(id)]?.header(id);

  /// Jak [SongStore.song], z dowolnej puli.
  Future<Song?> song(String id) async => _storeOfPool[SongPool.ofId(id)]?.song(id);

  /// Piosenka do pokazania, ze stanem użytkownika; `null`, gdy jej nie ma.
  /// Ostatnio otwierane (najwyżej [openedCapacity]) czekają w pamięci;
  /// zmieniona własna z niej wypada ([changes]).
  Future<DisplayedSong?> open(String id) => _opened.open(id);

  Future<DisplayedSong?> _read(String id) async => switch(await song(id)){
    final song? => DisplayedSong(song, userStates),
    null => null,
  };

  /// Piosenka otwarta niedawno ([open]), jeszcze w pamięci — bez czekania.
  /// `null`, gdy trzeba ją otworzyć.
  DisplayedSong? opened(String id) => _opened.opened(id);

  /// Otwiera z wyprzedzeniem piosenki [ids] (np. sąsiednie strony
  /// śpiewnika) — potem [opened] daje je od razu. Błędy odczytu pomija:
  /// wyjdą przy [open].
  void prefetch(Iterable<String> ids) => _opened.prefetch(ids);

  void _onOwnChanged(Set<String> ids){
    _opened.forget(ids);
    _changes.add(ids);
  }

  /// Wszystkie piosenki z puli w kolejności [headers] ([SongStore.songs]).
  Future<List<Song>> songs(SongPool pool) async => await _storeOfPool[pool]?.songs(pool) ?? const [];

  /// Piosenki pasujące do [phrase] (surowej, jak ją wpisano): id → jak
  /// pasuje ([SongSearchMatch]; reguły — [SongSearchFields.match]). Kolejność
  /// wyników ustala wołający. [pools] zawęża szukanie; `null` — wszystkie
  /// pule. Pusta fraza — pusty wynik. Wyniki źródeł są rozłączne (pula z id).
  Future<Map<String, SongSearchMatch>> search(String phrase, {Set<SongPool>? pools}) async {
    final Set<SongPool> searched = pools ?? SongPool.values.toSet();
    final List<Map<String, SongSearchMatch>> results = await Future.wait([
      for(final store in _stores)
        if(store.pools.intersection(searched) case final storePools when storePools.isNotEmpty)
          store.search(phrase, pools: storePools),
    ]);
    return {for(final result in results) ...result};
  }

  /// Piosenki z [songs] pasujące do [phrase] (w [pools]; `null` — wszystkie
  /// pule) i [where], ułożone wg [SongSearchMatch], a w grupie w kolejności
  /// wejściowej [songs]. Bez frazy — sam filtr [where], bez pytania bazy.
  Future<List<SongHeader>> searchIn(
    List<SongHeader> songs, {
    String phrase = '',
    Set<SongPool>? pools,
    bool Function(SongHeader song)? where,
  }) => searchSongsIn(
    songs,
    phrase: phrase,
    matchInStore: (p) => search(p, pools: pools),
    where: where,
  );

  /// Osoby dodające piosenki śpiewnika z puli (oficjalne albo ukryte; dla
  /// własnych — pusto), w kolejności [headers]: id → osoby. Tylko piosenki,
  /// które je mają (zob. [PublishedSongStore.contributorRefs]).
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async {
    final PublishedSongStore? published = _published;
    if(published == null || !published.pools.contains(pool)) return {};
    return published.contributorRefs(pool);
  }

}
