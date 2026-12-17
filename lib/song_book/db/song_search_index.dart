// Bez Fluttera: wiersze indeksu liczy generator śpiewnika
// (`tool/published_songs.dart`), a szuka ten sam kod w apce i na stronie —
// w każdej bazie ze wspólnym schematem piosenek ([SongTables]).

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/utils.dart';

import '../song_pool.dart';
import '../song_search_fields.dart';
import 'songs_schema.dart';

/// Wiersz [SongTables.searchTable]: słowa jednej wartości pola
/// piosenki [songId] (np. jednego tytułu). [kind] — rodzaj pola, bez
/// [SongSearchMatch.titleStart] (to wynik zapytania, nie pole).
typedef SongSearchRow = ({String songId, SongSearchMatch kind, String words});

/// Kod rodzaju pola w kolumnie `kind` [SongTables.searchTable]. Stały
/// zapis w pliku bazy — nazwy i kolejność [SongSearchMatch] mogą się
/// zmieniać, kody nie.
const Map<SongSearchMatch, String> songSearchKindCodes = {
  SongSearchMatch.title: 'title',
  SongSearchMatch.creators: 'creator',
  SongSearchMatch.origin: 'origin',
  SongSearchMatch.text: 'text',
  SongSearchMatch.contributor: 'contributor',
};

/// Wiersze [SongTables.searchTable] piosenki [songId]: wartość pola na
/// wiersz — fraza nie przejdzie z jednego tytułu czy twórcy w drugi, a `^`
/// w FTS5 zaczepia ją o początek każdego tytułu z osobna. Puste wartości
/// pomija — i tak niczego nie znajdą.
List<SongSearchRow> songSearchRows(String songId, SongSearchFields fields) => [
  for(final (kind, values) in [
    (SongSearchMatch.title, fields.titles),
    (SongSearchMatch.creators, fields.creators),
    (SongSearchMatch.origin, fields.origins),
    (SongSearchMatch.text, [fields.text]),
    (SongSearchMatch.contributor, fields.contributorNames),
  ])
    for(final words in values)
      if(words.isNotEmpty) (songId: songId, kind: kind, words: words),
];

/// Dopisuje [rows] do [SongTables.searchTable] w [batch].
void insertSongSearchRows(Batch batch, Iterable<SongSearchRow> rows){
  for(final (:songId, :kind, :words) in rows)
    batch.customStatement(
      'INSERT INTO ${SongTables.searchTable} (words, song_id, kind) VALUES (?, ?, ?)',
      [words, songId, songSearchKindCodes[kind]!],
    );
}

/// Scala indeks w jeden kawałek: mniejszy plik i szybsze szukanie. Dla bazy,
/// która się już nie zmienia (generator śpiewnika).
Future<void> optimizeSongSearchIndex(SongTables tables) => tables.customStatement(
  "INSERT INTO ${SongTables.searchTable} (${SongTables.searchTable}) VALUES ('optimize')",
);

// Siła trafienia z kodu rodzaju: kolejność [SongSearchMatch], tylko na czas
// zapytania — z kilku trafień piosenki zostaje najmocniejsze (`MIN`).
final String _strengthOfKind = 'CASE kind${[
  for(final MapEntry(key: match, value: code) in songSearchKindCodes.entries) " WHEN '$code' THEN ${match.index}",
].join()} END';

/// Piosenki z pul [pools] w bazie [tables] pasujące do [phrase]: id → jak
/// pasuje. To samo co [SongSearchFields.match]: fraza FTS5 `"…"*` to słowa
/// jedno po drugim, ostatnie jako początek słowa; z `^` — od początku
/// wartości, czyli tytułu. Osoby z rejestru, których imię pasuje do frazy
/// ([registeredEmailsMatching]), szuka po adresie.
///
/// [phrase] surowa, jak ją wpisano: ujednolica ją tu [searchableWords] —
/// jedyne takie miejsce. W słowach zostają same litery i cyfry, więc
/// cudzysłów, `*`, `^`, `NEAR`, `kolumna:` ani inna składnia FTS5 do
/// zapytania się nie dostanie. Pusta — nic.
///
/// Szuka w całej bazie, pule odsiewa po id ([SongPool.ofId]) — trafień mało.
/// Jedyne zapytanie pisane ręcznie: FTS5 i `json_each` Drift w Dart nie
/// opisze.
Future<Map<String, SongSearchMatch>> searchSongs(SongTables tables, String phrase, {
  required Set<SongPool> pools,
}) async {
  final String words = searchableWords(phrase);
  if(words.isEmpty || pools.isEmpty) return {};
  final Set<String> registeredEmails = registeredEmailsMatching(words);
  final String match = '"$words"*';
  const String search = SongTables.searchTable;
  final String titleCode = songSearchKindCodes[SongSearchMatch.title]!;
  // Osoby z rejestru po adresie — tylko w piosenkach bez innego trafienia:
  // przy krótkiej frazie adresów jest wiele, a pasuje prawie cały śpiewnik.
  // `email_ref` ujednolicony przy wstawianiu (`songRows`), więc porównanie
  // wprost.
  final String byEmail = registeredEmails.isEmpty? '': ' UNION ALL'
      ' SELECT DISTINCT song_id, ${SongSearchMatch.contributor.index} FROM song_contributors'
      ' WHERE email_ref IN (SELECT value FROM json_each(?3))'
      ' AND song_id NOT IN (SELECT song_id FROM hits)';
  final List<QueryRow> rows = await tables.customSelect(
    'WITH hits(song_id, strength) AS MATERIALIZED ('
      "SELECT song_id, ${SongSearchMatch.titleStart.index} FROM $search WHERE $search MATCH ?1 AND kind = '$titleCode'"
      ' UNION ALL'
      ' SELECT song_id, $_strengthOfKind FROM $search WHERE $search MATCH ?2'
    ')'
    ' SELECT song_id, MIN(strength) AS strength FROM hits GROUP BY song_id$byEmail',
    variables: [
      Variable.withString('^$match'),
      Variable.withString(match),
      if(registeredEmails.isNotEmpty) Variable.withString(jsonEncode(registeredEmails.toList())),
    ],
    readsFrom: {tables.songContributors},
  ).get();
  return {
    for(final row in rows)
      if(row.read<String>('song_id') case final id when pools.contains(SongPool.ofId(id)))
        id: SongSearchMatch.values[row.read<int>('strength')],
  };
}
