import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/values/people/utils.dart';

import 'own_songs/own_song_store.dart';
import 'published_songs/published_song_store.dart';
import 'song.dart';
import 'song_search_fields.dart';
import 'song_store.dart';

/// Śpiewnik: jedyne wejście apki i strony do piosenek. Składa źródła —
/// śpiewnik ([PublishedSongStore], oficjalne i ukryte) i piosenki własne
/// ([OwnSongStore]) — i kieruje każde pytanie według puli: z przedrostka id
/// ([SongPool.ofId]) albo podanej wprost. Brak źródła (np. strona bez
/// własnych) to brak jego piosenek.
///
/// Tylko czyta; własne piosenki zapisuje się w [own].
class SongBook{

  final PublishedSongStore? _published;

  /// Piosenki własne — także do zapisu. `null`, gdy ich nie ma (strona).
  final OwnSongStore? own;

  SongBook({PublishedSongStore? published, this.own}): _published = published;

  SongStore? _storeOf(SongPool pool) => pool.isOwn? own: _published;

  Iterable<SongStore> get _stores => [
    if(_published case final published?) published,
    if(own case final own?) own,
  ];

  /// Wczytuje spis wszystkich źródeł ([SongStore.load]); kolejne wołanie
  /// wczytuje go od nowa.
  Future<void> load() async {
    // Pętla z klamrami: DDC (strona w trybie debug) kończy `for-in` bez
    // klamer z `await` w środku po pierwszym obrocie.
    for(final store in _stores){
      await store.load();
    }
  }

  /// Zamyka wszystkie źródła — każde, także gdy wcześniejsze rzuci. Potem
  /// żadna metoda nie działa.
  Future<void> close() async {
    try {
      await _published?.close();
    } finally {
      await own?.close();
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
