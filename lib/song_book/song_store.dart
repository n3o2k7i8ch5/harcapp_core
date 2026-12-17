import 'song.dart';
import 'song_search_fields.dart';

/// Źródło piosenek do odczytu: śpiewnik (`PublishedSongStore`) albo piosenki
/// własne (`OwnSongStore`). Nie zakłada technologii: za interfejsem może stać
/// baza na telefonie, baza w przeglądarce albo plik.
///
/// W pamięci siedzą tylko nagłówki ([SongHeader]) — wystarczają do spisu.
/// Pełna piosenka ([song], [songs]) i szukanie ([search]) idą do źródła
/// i są asynchroniczne. Źródła składa `SongBook` i to on kieruje pytania do
/// źródła według [pools] — źródło dostaje tylko pule ze swoich [pools].
///
/// Przed pierwszym udanym [load] i po [close] każda metoda poza [pools]
/// i [close] rzuca [StateError].
abstract interface class SongStore{

  /// Pule, których piosenki trzyma to źródło. Stałe.
  Set<SongPool> get pools;

  /// Wczytuje spis; pierwsze wołanie otwiera źródło. Kolejne wołanie
  /// wczytuje spis od nowa, a do końca zostaje poprzedni — nikt nie zobaczy
  /// pustego.
  Future<void> load();

  /// Zamyka źródło (np. połączenie z bazą). Ponowne wołanie nic nie robi.
  Future<void> close();

  /// Id piosenek, których nie dało się odczytać przy [load] — nie ma ich
  /// w spisie.
  List<String> get errors;

  /// Nagłówki piosenek z puli w kolejności śpiewnika: oficjalne i ukryte
  /// tak, jak je ułożył generator, własne — alfabetycznie po tytule.
  ///
  /// Lista niezmienna, bez kopiowania: ta sama, póki spis puli się nie
  /// zmieni, a po zmianie nowa — wołający poznaje zmianę po tożsamości
  /// listy.
  List<SongHeader> headers(SongPool pool);

  /// Nagłówek piosenki o tym id. `null`, gdy jej nie ma.
  SongHeader? header(String id);

  /// Pełna piosenka — do pokazania, wydruku, edycji i wysyłki. `null`, gdy
  /// jej nie ma.
  Future<Song?> song(String id);

  /// Wszystkie piosenki z puli w kolejności [headers] — dla tych, którzy
  /// potrzebują całego śpiewnika naraz (porównania na stronie); szybciej niż
  /// [song] po kolei.
  Future<List<Song>> songs(SongPool pool);

  /// Piosenki z [pools] pasujące do [phrase] (surowej, jak ją wpisano):
  /// id → jak pasuje ([SongSearchFields.match]). Pusta fraza — pusto.
  /// Kolejność wyników ustala wołający.
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools});

}
