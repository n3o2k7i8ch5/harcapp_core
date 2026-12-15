import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/values/people/utils.dart';

import 'song_core.dart';
import 'song_header.dart';
import 'song_search_fields.dart';

export 'song_search_fields.dart';

/// Pola piosenki sprowadzone do postaci do szukania ([searchableString]),
/// z metadanych [SongMeta]. tmp: zastępuje je [SongSearchFields] — liczone
/// z mapy piosenki, tak samo w pamięci i w bazie.
/// Liczone leniwie, raz — kto szuka wiele razy w tych samych piosenkach
/// (strona), trzyma wpisy; kto raz (apka, po każdej zmianie frazy), tworzy
/// je na bieżąco i płaci tylko za to, czego szukanie faktycznie dotknęło.
///
/// O słowa piosenki pyta [textMatches] — np. wynik
/// [SongRepository.idsWithText] albo tekst piosenki ([SongSearchEntry.withText]).
class SongSearchEntry{

  final SongMeta song;

  /// Czy słowa piosenki zawierają frazę (już po [searchableString]).
  final bool Function(String searchablePhrase) textMatches;

  SongSearchEntry(this.song, {required this.textMatches});

  /// Wpis dla piosenki, która ma tekst pod ręką — słowa sprowadzane do
  /// postaci do szukania przy pierwszym pytaniu.
  factory SongSearchEntry.withText(SongCore song){
    String? searchableText;
    return SongSearchEntry(song, textMatches: (phrase) =>
        (searchableText ??= searchableString(song.text)).contains(phrase));
  }

  late final List<String> _titles = [
    searchableString(song.title),
    for(final hidTitle in song.hidTitles) searchableString(hidTitle),
  ];

  late final List<String> _meta = [
    for(final author in song.authors) searchableString(author),
    for(final composer in song.composers) searchableString(composer),
    for(final performer in song.performers) searchableString(performer),
    for(final origin in song.origins) searchableString(origin.value),
  ];

  late final List<String> _contributors = [
    for(final ContributorRef ref in song.contribRefs) ...[
      if(ref.person?.name != null) searchableString(ref.person!.name),
      if(registeredPersonByEmail(ref.emailRef) case final registered?) searchableString(registered.person.name),
    ],
  ];

  /// [phrase] już po [searchableString]. `null` — nie pasuje wcale.
  SongSearchMatch? match(String phrase){
    if(_titles.any((title) => title.startsWith(phrase))) return SongSearchMatch.titleStart;
    if(_titles.any((title) => title.contains(phrase))) return SongSearchMatch.title;
    if(_meta.any((meta) => meta.contains(phrase))) return SongSearchMatch.meta;
    if(textMatches(phrase)) return SongSearchMatch.text;
    if(_contributors.any((name) => name.contains(phrase))) return SongSearchMatch.contributor;
    return null;
  }

}

/// Czy piosenka ma wszystkie zaznaczone tagi.
bool songHasTags(SongHeader song, List<String> checkedTags) =>
    checkedTags.every(song.tags.contains);

/// Pozycje pasujących elementów [items], ułożone wg [SongSearchMatch],
/// a w obrębie grupy — w kolejności [items]. Pusta fraza pasuje do
/// wszystkiego. [stillValid] pozwala przerwać szukanie, gdy fraza się już
/// zmieniła — wtedy wynik `null`.
///
/// Pola piosenki daje [fieldsOf] (osoby z rejestru szukane po adresach,
/// [registeredEmailsMatching] liczone raz na szukanie) albo — tmp, po
/// staremu — [entryOf]. Dokładnie jedno z nich.
List<int>? searchSongs<T>(
    List<T> items,
    String phrase,
    { SongSearchFields Function(T item)? fieldsOf,
      SongSearchEntry Function(T item)? entryOf,
      bool Function(T item)? filter,
      bool Function()? stillValid,
    }){

  assert((fieldsOf == null) != (entryOf == null), 'Podaj fieldsOf albo entryOf');

  final String searchablePhrase = searchableString(phrase);
  Set<String>? registeredEmails;
  final List<List<int>> groups = [for(final _ in SongSearchMatch.values) []];

  for(int i=0; i<items.length; i++){
    if(stillValid != null && !stillValid()) return null;
    final T item = items[i];
    if(filter != null && !filter(item)) continue;
    final SongSearchMatch? match = fieldsOf != null?
      fieldsOf(item).match(searchablePhrase, registeredEmails: registeredEmails ??= registeredEmailsMatching(searchablePhrase)):
      entryOf!(item).match(searchablePhrase);
    if(match != null) groups[match.index].add(i);
  }

  return [for(final group in groups) ...group];
}
