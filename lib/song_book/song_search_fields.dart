// Bez Fluttera: z tego liczy kolumny do szukania także generator śpiewnika.

import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/email.dart';

import 'song_map_keys.dart';
import 'song_text.dart';

/// Jak mocno piosenka pasuje do szukanej frazy. Wyniki układa się w tej
/// kolejności: najpierw tytuły zaczynające się od frazy, na końcu trafienia
/// tylko po osobie dodającej.
enum SongSearchMatch{
  /// Tytuł (albo tytuł ukryty) zaczyna się od frazy.
  titleStart,
  /// Fraza jest gdzieś w tytule (albo tytule ukrytym).
  title,
  /// Autor słów, kompozytor, wykonawca albo pochodzenie
  /// („Shrek” znajduje „All Star”, „Kraina lodu” — „Mam tę moc”).
  meta,
  /// Słowa piosenki.
  text,
  /// Osoba, która piosenkę dodała.
  contributor,
}

/// Pola piosenki do szukania, już po [searchableString]. Liczone z mapy
/// piosenki — tak samo w pamięci ([match]) i w kolumnach bazy śpiewnika
/// (`*Column`), więc szukanie w bazie i w pamięci daje to samo.
///
/// Osoby z rejestru piosenka wskazuje adresem — ich imion tu nie ma.
/// Dopasowuje je [match] po adresach: `registeredEmailsMatching` z frazy.
class SongSearchFields{

  /// Tytuł i tytuły ukryte.
  final List<String> titles;
  /// Autorzy słów, kompozytorzy, wykonawcy, pochodzenie.
  final List<String> meta;
  /// Słowa piosenki, sklejone (fraza może przejść przez koniec linii).
  final String text;
  /// Imiona osób dodających zapisane w piosence.
  final List<String> contributorNames;
  /// Adresy osób dodających ([normalizedEmail]).
  final Set<String> contributorEmails;

  const SongSearchFields({
    required this.titles,
    required this.meta,
    required this.text,
    required this.contributorNames,
    required this.contributorEmails,
  });

  /// Pola z mapy piosenki (jak w `.hrcpsng`). [text] — gdy wołający już
  /// policzył tekst; inaczej liczony tutaj.
  factory SongSearchFields.fromSongMap(Map song, {SongText? text}){
    final List<Map> refs = [
      if(song[SongKeys.PARAM_CONTRIB_REFS] case final List list)
        for(final ref in list) if(ref is Map) ref,
    ];
    return SongSearchFields(
      titles: [
        if(song[SongKeys.PARAM_TITLE] case final String title) searchableString(title),
        for(final hidTitle in songStrings(song[SongKeys.PARAM_HID_TITLES])) searchableString(hidTitle),
      ],
      meta: [
        for(final author in songStrings(song[SongKeys.PARAM_TEXT_AUTHORS])) searchableString(author),
        for(final composer in songStrings(song[SongKeys.PARAM_COMPOSERS])) searchableString(composer),
        for(final performer in songStrings(song[SongKeys.PARAM_PERFORMERS])) searchableString(performer),
        if(song[SongKeys.PARAM_ORIGINS] case final List origins)
          for(final origin in origins)
            if(origin is Map && origin['value'] is String) searchableString(origin['value']),
      ],
      text: searchableString((text ?? SongText.fromSongMap(song)).text),
      contributorNames: [
        for(final ref in refs)
          if(ref['person'] case {'name': final String name}) searchableString(name),
      ],
      contributorEmails: {
        for(final ref in refs)
          if(ref['email_ref'] case final String email when normalizedEmail(email).isNotEmpty)
            normalizedEmail(email),
      },
    );
  }

  /// [searchablePhrase] już po [searchableString]; [registeredEmails] —
  /// adresy osób z rejestru, których imię pasuje do frazy. `null` — nie
  /// pasuje wcale.
  SongSearchMatch? match(String searchablePhrase, {Set<String> registeredEmails = const {}}){
    if(titles.any((title) => title.startsWith(searchablePhrase))) return SongSearchMatch.titleStart;
    if(titles.any((title) => title.contains(searchablePhrase))) return SongSearchMatch.title;
    if(meta.any((meta) => meta.contains(searchablePhrase))) return SongSearchMatch.meta;
    if(text.contains(searchablePhrase)) return SongSearchMatch.text;
    if(contributorNames.any((name) => name.contains(searchablePhrase))) return SongSearchMatch.contributor;
    if(contributorEmails.any(registeredEmails.contains)) return SongSearchMatch.contributor;
    return null;
  }

  // Kolumny bazy: wartości rozdzielone `\n` — [searchableString] go nie
  // zostawia, więc fraza nie przejdzie z jednej wartości w drugą.

  /// Każdy tytuł poprzedzony `\n`: „zaczyna się od” to `instr(kolumna, '\n' || fraza)`.
  String get titlesColumn => titles.map((title) => '\n$title').join();
  String get metaColumn => meta.join('\n');
  String get contributorsColumn => contributorNames.join('\n');
  /// Każdy adres między `\n` — pasuje tylko cały adres.
  String get emailsColumn => contributorEmails.isEmpty? '': '\n${contributorEmails.join('\n')}\n';

}
