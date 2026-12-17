// Bez Fluttera: z tego liczy indeks do szukania także generator śpiewnika.

import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/email.dart';

import 'song.dart';

/// Jak mocno piosenka pasuje do szukanej frazy. Wyniki układa się w tej
/// kolejności: najpierw tytuły zaczynające się od frazy, na końcu trafienia
/// tylko po osobie dodającej. „Pasuje” — słowa frazy jedno po drugim,
/// ostatnie jako początek słowa ([containsSearchPhrase]).
enum SongSearchMatch{
  /// Tytuł (albo tytuł ukryty) zaczyna się od frazy.
  titleStart,
  /// Fraza jest gdzieś w tytule (albo tytule ukrytym).
  title,
  /// Autor słów, kompozytor albo wykonawca.
  creators,
  /// Pochodzenie („Shrek” znajduje „All Star”, „Kraina lodu” — „Mam tę moc”).
  origin,
  /// Słowa piosenki.
  text,
  /// Osoba, która piosenkę dodała.
  contributor,
}

/// Pola piosenki do szukania, już po [searchableWords]. Z nich powstaje
/// indeks FTS5 każdej bazy piosenek (`song_search_index.dart`), a [match]
/// to ta sama reguła szukania w pamięci — wzorzec, z którym testy
/// porównują bazę. Apka i strona szukają tylko w bazie.
///
/// Osoby z rejestru piosenka wskazuje adresem — ich imion tu nie ma.
/// Dopasowuje je [match] po adresach: `registeredEmailsMatching` z frazy.
class SongSearchFields{

  /// Tytuł i tytuły ukryte.
  final List<String> titles;
  /// Autorzy słów, kompozytorzy, wykonawcy.
  final List<String> creators;
  /// Nazwy z pochodzenia (bajka, film, serial, musical, pierwowzór przeróbki).
  final List<String> origins;
  /// Słowa piosenki, razem (fraza może przejść przez koniec linii).
  final String text;
  /// Imiona osób dodających zapisane w piosence.
  final List<String> contributorNames;
  /// Adresy osób dodających ([normalizedEmail]).
  final Set<String> contributorEmails;

  const SongSearchFields({
    required this.titles,
    required this.creators,
    required this.origins,
    required this.text,
    required this.contributorNames,
    required this.contributorEmails,
  });

  /// Pola z nagłówka i treści piosenki — szukane jest to, co widać na
  /// ekranie.
  factory SongSearchFields.of(Song song) => _of(song.header, song.content);

  static SongSearchFields _of(SongHeader header, SongContent content) => SongSearchFields(
    titles: [
      searchableWords(header.title),
      for(final hidTitle in content.hidTitles) searchableWords(hidTitle),
    ],
    creators: [
      for(final author in content.authors) searchableWords(author),
      for(final composer in content.composers) searchableWords(composer),
      for(final performer in header.performers) searchableWords(performer),
    ],
    origins: [
      for(final origin in content.origins) searchableWords(origin.value),
    ],
    text: searchableWords(content.text),
    contributorNames: [
      for(final ref in content.contribRefs)
        if(ref.person case final person?) searchableWords(person.name),
    ],
    contributorEmails: {
      for(final ref in content.contribRefs)
        if(ref.emailRef case final email? when normalizedEmail(email).isNotEmpty)
          normalizedEmail(email),
    },
  );

  /// [searchablePhrase] już po [searchableWords];
  /// [registeredEmails] — adresy osób z rejestru, których imię pasuje do
  /// frazy. `null` — nie pasuje wcale; pusta fraza też (jak w bazie).
  SongSearchMatch? match(String searchablePhrase, {Set<String> registeredEmails = const {}}){
    if(searchablePhrase.isEmpty) return null;
    bool has(String value) => containsSearchPhrase(value, searchablePhrase);
    if(titles.any((title) => title.startsWith(searchablePhrase))) return SongSearchMatch.titleStart;
    if(titles.any(has)) return SongSearchMatch.title;
    if(creators.any(has)) return SongSearchMatch.creators;
    if(origins.any(has)) return SongSearchMatch.origin;
    if(has(text)) return SongSearchMatch.text;
    if(contributorNames.any(has)) return SongSearchMatch.contributor;
    if(contributorEmails.any(registeredEmails.contains)) return SongSearchMatch.contributor;
    return null;
  }

}
