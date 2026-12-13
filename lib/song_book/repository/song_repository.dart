import 'song_summary.dart';

export 'song_summary.dart';

/// Dostęp do piosenek śpiewnika — jedyna droga, którą apka czyta piosenki.
/// Nie zakłada technologii: za interfejsem może stać plik w pamięci, baza
/// na telefonie albo baza przeglądarki.
///
/// W pamięci siedzi tylko spis lekkich opisów ([SongSummary]); treść
/// piosenki ([code]) i szukanie po słowach ([idsWithText]) idą do źródła
/// i są asynchroniczne.
abstract class SongRepository{

  /// Przygotowuje spis. Do czasu zakończenia pozostałe metody nie działają.
  Future<void> open();

  bool get isOpen;

  /// Opisy piosenek z puli w kolejności śpiewnika: oficjalne i niejawne
  /// alfabetycznie wg śpiewnika, własne — alfabetycznie po tytule.
  List<SongSummary> summaries(SongPool pool);

  /// Opis piosenki o tym id z dowolnej puli. `null`, gdy nie ma.
  SongSummary? summary(String id);

  /// Kod piosenki — mapa JSON zapisana jak w `.hrcpsng` (bez id). Źródło
  /// tekstu, chwytów i wszystkiego, co trzeba przy edycji, wysyłce czy
  /// udostępnianiu. `null`, gdy piosenki nie ma.
  Future<String?> code(String id);

  /// Id piosenek, których słowa zawierają [searchablePhrase] (fraza już po
  /// `searchableString`). [pools] zawęża szukanie; `null` — wszystkie pule.
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools});

  /// Zapisuje własną piosenkę — nową albo zmienioną. Spis jest od razu
  /// aktualny.
  Future<SongSummary> saveOwn(String id, String code);

  /// Usuwa własną piosenkę. `false`, gdy jej nie było.
  Future<bool> deleteOwn(String id);

}
