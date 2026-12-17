import '../comm_classes/text_utils.dart';
import 'song_header.dart';
import 'song_search_fields.dart';

export 'song_search_fields.dart';

/// Czy piosenka ma wszystkie zaznaczone tagi.
bool songHasTags(SongHeader song, List<String> checkedTags) =>
    checkedTags.every(song.tags.contains);

/// Elementy [items], do których [matchOf] daje trafienie, ułożone wg
/// [SongSearchMatch], a w obrębie grupy — w kolejności [items]. `null` —
/// element wypada. Kolejność wyników szukania wspólna dla apki i strony.
List<T> orderByMatch<T>(Iterable<T> items, SongSearchMatch? Function(T item) matchOf){
  final List<List<T>> groups = [for(final _ in SongSearchMatch.values) []];
  for(final T item in items)
    if(matchOf(item) case final match?) groups[match.index].add(item);
  return [for(final group in groups) ...group];
}

/// Piosenki z [songs] pasujące do szukania: trafione we frazę ([hits]: id →
/// jak pasuje; `null` — bez frazy, pasują wszystkie) i przepuszczone przez
/// [filter] (tagi, oceny…; `null` — bez filtra), ułożone [orderByMatch].
/// Bez frazy i filtra — wszystkie w kolejności [songs]. Wspólne dla apki
/// i strony.
List<SongHeader> selectSongs(
  List<SongHeader> songs,
  Map<String, SongSearchMatch>? hits, {
  bool Function(SongHeader song)? filter,
}){
  if(hits == null && filter == null) return List.of(songs);
  return orderByMatch(songs, (song) {
    if(filter != null && !filter(song)) return null;
    return hits == null? SongSearchMatch.titleStart: hits[song.id];
  });
}

/// Szukanie frazy w śpiewniku, z którego liczy się tylko najnowsze: wynik
/// szukania, które w międzyczasie zastąpiło nowe ([run]) albo porzucono
/// ([cancel]), przepada. Wspólne dla apki i strony.
final class LatestSongSearch{

  /// Piosenki pasujące do frazy: id → jak pasuje (np. `SongBook.search`).
  final Future<Map<String, SongSearchMatch>> Function(String phrase) search;

  LatestSongSearch(this.search);

  int _lastRunId = 0;

  /// Szuka [phrase] i podaje trafienia [onHits] — chyba że w międzyczasie
  /// zaczęło się nowe szukanie albo [cancel]. Fraza bez słów
  /// ([searchableWords]) — bez szukania, trafienia `null`. Błąd [search]
  /// przepada razem z wynikiem nieaktualnego szukania; aktualnego — leci dalej.
  Future<void> run(
    String phrase,
    void Function(Map<String, SongSearchMatch>? hits) onHits,
  ) async {
    final int runId = ++_lastRunId;
    bool stillValid() => runId == _lastRunId;

    final Map<String, SongSearchMatch>? hits;
    try {
      hits = searchableWords(phrase).isEmpty? null: await search(phrase);
    } on Object {
      if(!stillValid()) return;
      rethrow;
    }
    if(!stillValid()) return;

    onHits(hits);
  }

  /// Porzuca trwające szukanie — jego wynik nie trafi do `onHits` ([run]).
  void cancel() => _lastRunId++;

}
