import 'song.dart';
import 'song_search_fields.dart';

/// Źródło piosenek do odczytu: śpiewnik (`PublishedSongStore`) albo piosenki
/// własne (`OwnSongStore`). Nie zakłada technologii: za interfejsem może stać
/// baza na telefonie, baza w przeglądarce albo plik.
///
/// W pamięci siedzą tylko nagłówki ([SongHeader]) — wystarczają do spisu.
/// Pełna piosenka ([song], [songs]) i szukanie ([search]) idą do źródła
/// i są asynchroniczne. Źródła składa `SongBook`.
abstract interface class SongStore{

  /// Wczytuje spis; pierwsze wołanie otwiera źródło. Do końca pierwszego
  /// wczytania pozostałe metody nie działają. Kolejne wołanie wczytuje spis
  /// od nowa, a do końca zostaje poprzedni — nikt nie zobaczy pustego.
  Future<void> load();

  /// Zamyka źródło (np. połączenie z bazą). Potem żadna metoda nie działa.
  Future<void> close();

  /// Id piosenek, których nie dało się odczytać przy [load] — nie ma ich
  /// w spisie.
  List<String> get errors;

  /// Nagłówki piosenek z puli w kolejności śpiewnika: oficjalne i ukryte
  /// tak, jak je ułożył generator, własne — alfabetycznie po tytule. Pula,
  /// której źródło nie trzyma — pusto.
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

  /// Piosenki z [pools] pasujące do [words] (fraza po `searchableWords`,
  /// niepusta): id → jak pasuje ([SongSearchFields.match]). Kolejność wyników
  /// ustala wołający. [registeredEmails] — adresy osób z rejestru, których
  /// imię pasuje do frazy (`registeredEmailsMatching`).
  Future<Map<String, SongSearchMatch>> search(String words, {
    required Set<SongPool> pools,
    required Set<String> registeredEmails,
  });

}
