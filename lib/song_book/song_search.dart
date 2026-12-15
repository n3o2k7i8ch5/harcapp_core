import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/utils.dart';

import 'song_header.dart';
import 'song_search_fields.dart';

export 'song_search_fields.dart';

/// Czy piosenka ma wszystkie zaznaczone tagi.
bool songHasTags(SongHeader song, List<String> checkedTags) =>
    checkedTags.every(song.tags.contains);

/// Pozycje pasujących elementów [items], ułożone wg [SongSearchMatch],
/// a w obrębie grupy — w kolejności [items]. Pusta fraza pasuje do
/// wszystkiego. [stillValid] pozwala przerwać szukanie, gdy fraza się już
/// zmieniła — wtedy wynik `null`.
///
/// Pola piosenki daje [fieldsOf] (osoby z rejestru szukane po adresach,
/// [registeredEmailsMatching] liczone raz na szukanie).
List<int>? searchSongs<T>(
    List<T> items,
    String phrase,
    { required SongSearchFields Function(T item) fieldsOf,
      bool Function(T item)? filter,
      bool Function()? stillValid,
    }){

  final String searchablePhrase = searchableString(phrase);
  Set<String>? registeredEmails;
  final List<List<int>> groups = [for(final _ in SongSearchMatch.values) []];

  for(int i=0; i<items.length; i++){
    if(stillValid != null && !stillValid()) return null;
    final T item = items[i];
    if(filter != null && !filter(item)) continue;
    final SongSearchMatch? match = fieldsOf(item).match(searchablePhrase,
        registeredEmails: registeredEmails ??= registeredEmailsMatching(searchablePhrase));
    if(match != null) groups[match.index].add(i);
  }

  return [for(final group in groups) ...group];
}
