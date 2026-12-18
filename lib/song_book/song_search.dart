import '../comm_classes/text_utils.dart';
import 'song_header.dart';
import 'song_search_fields.dart';

export 'song_search_fields.dart';

/// Czy piosenka ma wszystkie zaznaczone tagi.
bool songHasTags(SongHeader song, List<String> checkedTags) =>
    checkedTags.every(song.tags.contains);

/// Szukanie w spisie apki i strony — jedyne wejście: piosenki z [songs]
/// spełniające [filter] i pasujące do [phrase], ułożone wg siły dopasowania.
///
/// Podział ról: baza tylko znajduje frazę ([findMatches], zwykle
/// `SongBook.search`) — we wszystkich piosenkach pul, nie w [songs].
/// Zawężenie do kontekstu użytkownika (album, tagi, oceny, kolejność) daje
/// wołający przez [songs] i [filter].
///
/// Kroki:
/// 1. kandydaci — piosenki [songs] spełniające [filter] (`null` — wszystkie);
/// 2. fraza bez słów ([searchableWords]) — wynikiem są kandydaci, bez bazy;
/// 3. inaczej [findMatches] daje dopasowania frazy (id → [SongSearchMatch]);
/// 4. zostają kandydaci z dopasowaniem;
/// 5. grupy wg siły dopasowania ([SongSearchMatch]), w grupie — kolejność
///    [songs].
Future<List<SongHeader>> filterAndRankSongs(
  List<SongHeader> songs, {
  String phrase = '',
  required Future<Map<String, SongSearchMatch>> Function(String phrase) findMatches,
  bool Function(SongHeader song)? filter,
}) async {
  final List<SongHeader> candidates =
      filter == null? List.of(songs): [for(final s in songs) if(filter(s)) s];

  if(searchableWords(phrase).isEmpty) return candidates;

  final Map<String, SongSearchMatch> matchesById = await findMatches(phrase);
  return _groupByMatch(candidates, matchesById);
}

List<SongHeader> _groupByMatch(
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
    bool isLatest() => runId == _lastRunId;

    final List<SongHeader> results;
    try {
      results = await search();
    } on Object {
      if(!isLatest()) return;
      rethrow;
    }
    if(!isLatest()) return;

    onResults(results);
  }

  /// Porzuca trwające szukanie — jego wynik nie trafi do `onResults` ([run]).
  void cancel() => _lastRunId++;

}
