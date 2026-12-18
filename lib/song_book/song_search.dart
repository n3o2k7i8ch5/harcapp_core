import '../comm_classes/text_utils.dart';
import 'song_header.dart';
import 'song_search_fields.dart';

export 'song_search_fields.dart';

/// Czy piosenka ma wszystkie zaznaczone tagi.
bool songHasTags(SongHeader song, List<String> checkedTags) =>
    checkedTags.every(song.tags.contains);

/// Piosenki z [songs] pasujące do [phrase] (sprawdzanej w [matchInStore])
/// i [where], ułożone wg [SongSearchMatch] (początek tytułu → tytuł →
/// twórcy → pochodzenie → tekst → dodający), a w obrębie grupy — w kolejności
/// wejściowej [songs].
///
/// Gdy [phrase] nie ma słów ([searchableWords]), zwraca [songs] po samym
/// filtrze [where], bez pytania bazy.
Future<List<SongHeader>> searchSongsIn(
  List<SongHeader> songs, {
  String phrase = '',
  required Future<Map<String, SongSearchMatch>> Function(String phrase) matchInStore,
  bool Function(SongHeader song)? where,
}) async {
  final List<SongHeader> candidates =
      where == null? songs: [for(final s in songs) if(where(s)) s];

  if(searchableWords(phrase).isEmpty) return List.of(candidates);

  final Map<String, SongSearchMatch> matchesById = await matchInStore(phrase);
  return _groupByRelevance(candidates, matchesById);
}

List<SongHeader> _groupByRelevance(
  List<SongHeader> songs,
  Map<String, SongSearchMatch> matchesById,
){
  final Map<SongSearchMatch, List<SongHeader>> buckets = {
    for(final rank in SongSearchMatch.values) rank: [],
  };
  for(final song in songs){
    final SongSearchMatch? match = matchesById[song.id];
    if(match != null) buckets[match]!.add(song);
  }
  return [
    for(final rank in SongSearchMatch.values) ...buckets[rank]!,
  ];
}

/// Szukanie piosenek, z którego liczy się tylko najnowsze: wynik szukania,
/// które w międzyczasie zastąpiło nowe ([run]) albo porzucono ([cancel]),
/// przepada. Wspólne dla apki i strony.
final class SongSearchRunner{

  int _lastRunId = 0;

  /// Uruchamia [search] i podaje wynik [onResults] — chyba że w międzyczasie
  /// zaczęło się nowe szukanie albo [cancel]. Błąd nieaktualnego szukania
  /// przepada; aktualnego — leci dalej.
  Future<void> run(
    Future<List<SongHeader>> Function() search,
    void Function(List<SongHeader> results) onResults,
  ) async {
    final int runId = ++_lastRunId;
    bool stillValid() => runId == _lastRunId;

    final List<SongHeader> results;
    try {
      results = await search();
    } on Object {
      if(!stillValid()) return;
      rethrow;
    }
    if(!stillValid()) return;

    onResults(results);
  }

  /// Porzuca trwające szukanie — jego wynik nie trafi do `onResults` ([run]).
  void cancel() => _lastRunId++;

}
