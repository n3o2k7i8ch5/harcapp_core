// Bez Fluttera: wiersze indeksu liczy generator śpiewnika
// (`tool/published_songs.dart`), a szuka ten sam kod w apce i na stronie.

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_pool.dart';
import '../song_search_fields.dart';
import 'db/published_songs_db.dart';

/// Wiersz [PublishedSongsDb.searchTable]: słowa jednej wartości pola
/// piosenki [songId] (np. jednego tytułu). [kind] — rodzaj pola, bez
/// [SongSearchMatch.titleStart] (to wynik zapytania, nie pole).
typedef SongSearchRow = ({String songId, SongSearchMatch kind, String words});

/// Kod rodzaju pola w kolumnie `kind` [PublishedSongsDb.searchTable]. Stały
/// zapis w pliku bazy — nazwy i kolejność [SongSearchMatch] mogą się
/// zmieniać, kody nie.
const Map<SongSearchMatch, String> songSearchKindCodes = {
  SongSearchMatch.title: 'title',
  SongSearchMatch.creators: 'creator',
  SongSearchMatch.origin: 'origin',
  SongSearchMatch.text: 'text',
  SongSearchMatch.contributor: 'contributor',
};

/// Wiersze [PublishedSongsDb.searchTable] piosenki [songId]: wartość pola na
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

/// Dopisuje [rows] do [PublishedSongsDb.searchTable] w [batch].
void insertSongSearchRows(Batch batch, Iterable<SongSearchRow> rows){
  for(final (:songId, :kind, :words) in rows)
    batch.customStatement(
      'INSERT INTO ${PublishedSongsDb.searchTable} (words, song_id, kind) VALUES (?, ?, ?)',
      [words, songId, songSearchKindCodes[kind]!],
    );
}

/// Scala indeks w jeden kawałek: mniejszy plik i szybsze szukanie. Dla bazy,
/// która się już nie zmienia (generator śpiewnika).
Future<void> optimizeSongSearchIndex(PublishedSongsDb db) => db.customStatement(
  "INSERT INTO ${PublishedSongsDb.searchTable} (${PublishedSongsDb.searchTable}) VALUES ('optimize')",
);

/// Adresy osób dodających ([SongIndex.contribEmails]): każdy między `\n` —
/// pasuje tylko cały adres.
extension SongSearchColumns on SongSearchFields{
  String get emailsColumn => contributorEmails.isEmpty? '': '\n${contributorEmails.join('\n')}\n';
}

// Siła trafienia z kodu rodzaju: kolejność [SongSearchMatch], tylko na czas
// zapytania — z kilku trafień piosenki zostaje najmocniejsze (`MIN`).
final String _strengthOfKind = 'CASE kind${[
  for(final MapEntry(key: match, value: code) in songSearchKindCodes.entries) " WHEN '$code' THEN ${match.index}",
].join()} END';

/// Piosenki z pul [pools] pasujące do [phrase]: id → jak pasuje. To samo co
/// [SongSearchFields.match]: fraza FTS5 `"…"*` to słowa jedno po drugim,
/// ostatnie jako początek słowa; z `^` — od początku wartości, czyli tytułu.
/// [registeredEmails] — adresy osób z rejestru, których imię pasuje do frazy.
///
/// [phrase] dowolna: ujednolica ją tu [searchableWords] — w słowach zostają
/// same litery i cyfry, więc cudzysłów, `*`, `^`, `NEAR`, `kolumna:` ani inna
/// składnia FTS5 do zapytania się nie dostanie. Pusta — nic.
///
/// Szuka w całym śpiewniku, pule odsiewa po id ([SongPool.ofId]) — są dwie,
/// a trafień mało. Jedyne zapytanie pisane ręcznie: FTS5 i `json_each` Drift
/// w Dart nie opisze.
Future<Map<String, SongSearchMatch>> searchPublishedSongs(PublishedSongsDb db, String phrase, {
  required Set<SongPool> pools,
  required Set<String> registeredEmails,
}) async {
  final String words = searchableWords(phrase);
  if(words.isEmpty || pools.every((pool) => pool.isOwn)) return {};
  final String match = '"$words"*';
  const String search = PublishedSongsDb.searchTable;
  final String titleCode = songSearchKindCodes[SongSearchMatch.title]!;
  // Osoby z rejestru po adresie — tylko w piosenkach bez innego trafienia:
  // przy krótkiej frazie adresów jest wiele, a pasuje prawie cały śpiewnik.
  final String byEmail = registeredEmails.isEmpty? '': ' UNION ALL'
      ' SELECT song_id, ${SongSearchMatch.contributor.index} FROM song_index'
      ' WHERE song_id NOT IN (SELECT song_id FROM hits)'
      ' AND EXISTS (SELECT 1 FROM json_each(?3) e WHERE instr(contrib_emails, char(10) || e.value || char(10)) > 0)';
  final List<QueryRow> rows = await db.customSelect(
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
    readsFrom: {db.songIndex},
  ).get();
  return {
    for(final row in rows)
      if(row.read<String>('song_id') case final id when pools.contains(SongPool.ofId(id)))
        id: SongSearchMatch.values[row.read<int>('strength')],
  };
}
