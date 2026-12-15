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
