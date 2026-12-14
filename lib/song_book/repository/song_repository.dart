import '../song_text.dart';
import 'song_header.dart';

export '../song_text.dart' show SongContent;
export 'song_header.dart';

/// Dostęp do piosenek śpiewnika — jedyna droga, którą apka czyta piosenki.
/// Nie zakłada technologii: za interfejsem może stać plik w pamięci, baza
/// na telefonie albo baza przeglądarki.
///
/// W pamięci siedzą tylko nagłówki piosenek ([SongHeader]); treść
/// piosenki ([content], [code]) i szukanie po słowach ([idsWithText]) idą
/// do źródła i są asynchroniczne.
abstract class SongRepository{

  /// Przygotowuje spis. Do czasu zakończenia pozostałe metody nie działają.
  Future<void> open();

  /// Zamyka źródło (np. połączenie z bazą). Potem żadna metoda nie działa.
  Future<void> close();

  /// Id piosenek, których nie dało się odczytać przy [open] — nie ma ich
  /// w spisie. Własne zostają jednak w źródle: nic ich nie nadpisze.
  List<String> get errors;

  /// Nagłówki piosenek z puli w kolejności śpiewnika: oficjalne i niejawne
  /// alfabetycznie wg śpiewnika, własne — alfabetycznie po tytule.
  List<SongHeader> headers(SongPool pool);

  /// Nagłówek piosenki o tym id z dowolnej puli. `null`, gdy nie ma.
  SongHeader? header(String id);

  /// Tekst, chwyty i części piosenki — do pokazania i wydruku. `null`, gdy
  /// piosenki nie ma.
  Future<SongContent?> content(String id);

  /// Kod piosenki — mapa JSON zapisana jak w `.hrcpsng` (bez id): format
  /// wymiany, potrzebny przy edycji, wysyłce i udostępnianiu. `null`, gdy
  /// piosenki nie ma.
  Future<String?> code(String id);

  /// Kody wszystkich piosenek z puli w kolejności [headers]: id → kod.
  /// Dla tych, którzy potrzebują całego śpiewnika naraz (porównania na
  /// stronie) — szybciej niż [code] po kolei.
  Future<Map<String, String>> allCodes(SongPool pool);

  /// Id piosenek, których słowa zawierają [searchablePhrase] (fraza już po
  /// `searchableString`). [pools] zawęża szukanie; `null` — wszystkie pule.
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools});

  /// Zapisuje własną piosenkę — nową albo zmienioną. Spis jest aktualny,
  /// zanim zapis się skończy. Rzuca, gdy [code] nie jest piosenką albo [id]
  /// ma przedrostek piosenek śpiewnika (`o!_`, `oc!_`).
  Future<SongHeader> saveOwn(String id, String code);

  /// [saveOwn] dla wielu piosenek naraz, jednym zapisem (import, migracja):
  /// id → kod. Gdy któryś kod nie jest piosenką, nic nie jest zapisane.
  Future<List<SongHeader>> saveOwnAll(Map<String, String> codes);

  /// Usuwa własną piosenkę. `false`, gdy jej nie było.
  Future<bool> deleteOwn(String id);

}
