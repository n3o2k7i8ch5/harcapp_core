import 'dart:async';
import 'dart:collection';

import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/values/people/utils.dart';

import 'displayed_song.dart';
import 'own_songs/own_song_store.dart';
import 'published_songs/published_song_store.dart';
import 'song.dart';
import 'song_search_fields.dart';
import 'song_store.dart';
import 'song_user_state.dart';

export 'displayed_song.dart';

/// Śpiewnik: jedyne wejście apki i strony do piosenek. Składa źródła —
/// śpiewnik ([PublishedSongStore], oficjalne i ukryte) i piosenki własne
/// ([OwnSongStore]) — i kieruje każde pytanie według puli: z przedrostka id
/// ([SongPool.ofId]) albo podanej wprost. Brak źródła (np. strona bez
/// własnych) to brak jego piosenek.
///
/// Piosenkę do pokazania daje [open]: z pełną piosenką i stanem użytkownika
/// z [SongUserStateStore]. Ostatnio otwierane trzyma w pamięci, a zmiana
/// własnej piosenki je stamtąd usuwa i ogłasza w [changes].
///
/// Tylko czyta; własne piosenki zapisuje się w [own].
class SongBook{

  final PublishedSongStore? _published;

  /// Piosenki własne — także do zapisu. `null`, gdy ich nie ma (strona).
  final OwnSongStore? own;

  final SongUserStateStore? _userStates;

  /// Ile otwartych piosenek ([open]) trzymać w pamięci.
  final int openedCapacity;

  /// [userStates] — ocena i transpozycja otwieranych piosenek; bez niego
  /// piosenki są bez stanu użytkownika (narzędzia, wątek synchronizacji).
  SongBook({
    PublishedSongStore? published,
    this.own,
    SongUserStateStore? userStates,
    this.openedCapacity = 40,
  }): _published = published, _userStates = userStates {
    _ownChanges = own?.changes.listen(_onOwnChanged);
  }

  SongStore? _storeOf(SongPool pool) => pool.isOwn? own: _published;

  Iterable<SongStore> get _stores => [
    if(_published case final published?) published,
    if(own case final own?) own,
  ];

  /// Otwarte piosenki (id → piosenka), od najdawniej otwieranej.
  final LinkedHashMap<String, DisplayedSong> _opened = LinkedHashMap();

  /// Trwające odczyty [open] — drugie otwarcie tej samej piosenki na nie czeka.
  final Map<String, Future<DisplayedSong?>> _opening = {};

  /// Rośnie przy każdym zapomnieniu otwartych ([_forget]) — odczyt zaczęty
  /// wcześniej nie trafia już do pamięci.
  int _openedGeneration = 0;

  StreamSubscription<Set<String>>? _ownChanges;
  final StreamController<Set<String>> _changes = StreamController.broadcast();

  /// Id piosenek, które się zmieniły albo zniknęły: własnych — po zapisie,
  /// ze spisem już aktualnym; po ponownym [load] — wszystkich sprzed
  /// i po nim (cały spis mógł się zmienić). Kto pokazuje którąś z nich,
  /// otwiera ją od nowa ([open]).
  Stream<Set<String>> get changes => _changes.stream;

  /// Czy spis już raz się wczytał ([load]).
  bool _loaded = false;

  /// Wczytuje spis wszystkich źródeł ([SongStore.load]); kolejne wołanie
  /// wczytuje go od nowa, zapomina otwarte piosenki ([open]) i ogłasza
  /// to w [changes].
  Future<void> load() async {
    final bool reload = _loaded;
    final Set<String> before = reload? _allIds(): const {};
    try {
      // Pętla z klamrami: DDC (strona w trybie debug) kończy `for-in` bez
      // klamer z `await` w środku po pierwszym obrocie.
      for(final store in _stores){
        await store.load();
      }
      _loaded = true;
    } finally {
      _forget();
      if(reload){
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
  /// żadna metoda nie działa.
  Future<void> close() async {
    await _ownChanges?.cancel();
    _forget();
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

  /// Id piosenek, których nie dało się odczytać przy [load].
  List<String> get errors => List.unmodifiable([
    for(final store in _stores) ...store.errors,
  ]);

  /// Nagłówki piosenek z puli w kolejności śpiewnika ([SongStore.headers]).
  List<SongHeader> headers(SongPool pool) => _storeOf(pool)?.headers(pool) ?? const [];

  /// Nagłówek piosenki o tym id z dowolnej puli. `null`, gdy jej nie ma.
  SongHeader? header(String id) => _storeOf(SongPool.ofId(id))?.header(id);

  /// Pełna piosenka o tym id z dowolnej puli. `null`, gdy jej nie ma.
  Future<Song?> song(String id) async => await _storeOf(SongPool.ofId(id))?.song(id);

  /// Piosenka o tym id do pokazania — jedyna droga do [DisplayedSong].
  /// `null`, gdy jej nie ma. Ostatnio otwierane (najwyżej [openedCapacity])
  /// czeka w pamięci; zmieniona własna wypada z niej ([changes]).
  Future<DisplayedSong?> open(String id){
    if(opened(id) case final displayed?) return Future.value(displayed);
    return _opening[id] ??= _read(id);
  }

  Future<DisplayedSong?> _read(String id) async {
    final int generation = _openedGeneration;
    try {
      final Song? song = await this.song(id);
      if(song == null) return null;
      final DisplayedSong displayed = DisplayedSong(song, _userStates);
      if(generation == _openedGeneration) _remember(displayed);
      return displayed;
    } finally {
      if(generation == _openedGeneration) _opening.remove(id);
    }
  }

  /// Piosenka otwarta niedawno ([open]), jeszcze w pamięci — bez czekania.
  /// `null`, gdy trzeba ją otworzyć.
  DisplayedSong? opened(String id){
    final DisplayedSong? displayed = _opened.remove(id);
    if(displayed != null) _opened[id] = displayed;
    return displayed;
  }

  /// Otwiera z wyprzedzeniem piosenki [ids] (np. sąsiednie strony
  /// śpiewnika) — potem [opened] daje je od razu. Błędy odczytu pomija:
  /// wyjdą przy [open].
  void prefetch(Iterable<String> ids){
    for(final String id in ids)
      if(!_opened.containsKey(id) && !_opening.containsKey(id))
        open(id).ignore();
  }

  void _remember(DisplayedSong displayed){
    _opened[displayed.id] = displayed;
    while(_opened.length > openedCapacity)
      _opened.remove(_opened.keys.first);
  }

  /// Zapomina otwarte piosenki [ids] (`null` — wszystkie) i porzuca
  /// wszystkie trwające odczyty: skończą się, ale nie trafią do pamięci.
  void _forget([Set<String>? ids]){
    _openedGeneration++;
    _opening.clear();
    if(ids == null) _opened.clear();
    else _opened.removeWhere((id, _) => ids.contains(id));
  }

  void _onOwnChanged(Set<String> ids){
    _forget(ids);
    _changes.add(ids);
  }

  /// Wszystkie piosenki z puli w kolejności [headers] ([SongStore.songs]).
  Future<List<Song>> songs(SongPool pool) async => await _storeOf(pool)?.songs(pool) ?? const [];

  /// Piosenki pasujące do [phrase] (surowej, jak ją wpisano): id → jak
  /// pasuje ([SongSearchMatch]; reguły — [SongSearchFields.match]). Kolejność
  /// wyników ustala wołający. [pools] zawęża szukanie; `null` — wszystkie
  /// pule. Pusta fraza — pusty wynik. Każde źródło szuka tym samym
  /// ujednoliceniem frazy, wyniki są rozłączne (pula z id).
  Future<Map<String, SongSearchMatch>> search(String phrase, {Set<SongPool>? pools}) async {
    final String words = searchableWords(phrase);
    if(words.isEmpty) return {};
    final Set<SongPool> searched = pools ?? SongPool.values.toSet();
    final Set<SongStore> stores = {
      for(final pool in searched)
        if(_storeOf(pool) case final store?) store,
    };
    if(stores.isEmpty) return {};
    final Set<String> registeredEmails = registeredEmailsMatching(words);
    final List<Map<String, SongSearchMatch>> results = await Future.wait([
      for(final store in stores)
        store.search(words, pools: searched, registeredEmails: registeredEmails),
    ]);
    return {for(final result in results) ...result};
  }

  /// Osoby dodające piosenki śpiewnika z puli (oficjalne albo ukryte; dla
  /// własnych — pusto), w kolejności [headers]: id → osoby. Tylko piosenki,
  /// które je mają. Dla rankingu osób dodających.
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async =>
      pool.isOwn? {}: await _published?.contributorRefs(pool) ?? {};

}
