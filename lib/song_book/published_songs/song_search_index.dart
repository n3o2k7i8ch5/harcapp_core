// Bez Fluttera: wiersze indeksu liczy generator śpiewnika
// (`tool/published_songs.dart`), a szuka ten sam kod w apce i na stronie.

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_pool.dart';
import '../song_search_fields.dart';
import 'db/published_songs_db.dart';
import 'song_rows.dart';

/// Wiersz [PublishedSongsDb.searchTable]: rowid ([songSearchRowId]) i słowa.
typedef SongSearchRow = ({int rowId, String words});

// Rowid wiersza `song_search`: klucz piosenki, rodzaj pola (indeks
// [SongSearchMatch]) i numer wartości w polu — piosenka i rodzaj trafienia
// wprost z indeksu, bez kopii tekstu i bez osobnej tabeli. Wiersze piosenki
// to jeden przedział rowid (usuwanie po kluczu).
const int _searchKindShift = 7;
const int _searchKeyShift = 10;
const int _searchMaxValues = 1 << _searchKindShift;
const int _searchKindMask = (1 << (_searchKeyShift - _searchKindShift)) - 1;

/// Rowid wiersza [PublishedSongsDb.searchTable]: wartość [index] pola [kind]
/// piosenki o kluczu [songKey] (`SongIndex.songKey`).
int songSearchRowId(int songKey, SongSearchMatch kind, int index){
  assert(kind != SongSearchMatch.titleStart && kind.index <= _searchKindMask);
  assert(songKey >= 0 && index >= 0 && index < _searchMaxValues);
  return songKey << _searchKeyShift | kind.index << _searchKindShift | index;
}

/// Wiersze [PublishedSongsDb.searchTable] piosenki o kluczu [songKey]: wartość
/// pola na wiersz — fraza nie przejdzie z jednego tytułu czy twórcy w drugi,
/// a `^` w FTS5 zaczepia ją o początek każdego tytułu z osobna. Puste
/// wartości pomija — i tak niczego nie znajdą.
List<SongSearchRow> songSearchRows(int songKey, SongSearchFields fields) => [
  for(final (kind, values) in [
    (SongSearchMatch.title, fields.titles),
    (SongSearchMatch.creators, fields.creators),
    (SongSearchMatch.origin, fields.origins),
    (SongSearchMatch.text, [fields.text]),
    (SongSearchMatch.contributor, fields.contributorNames),
  ])
    if(values.length > _searchMaxValues)
      throw FormatException('ponad $_searchMaxValues wartości pola ${kind.name} do szukania')
    else
      for(final (i, words) in values.indexed)
        if(words.isNotEmpty) (rowId: songSearchRowId(songKey, kind, i), words: words),
];

/// Adresy osób dodających ([SongIndex.contribEmails]): każdy między `\n` —
/// pasuje tylko cały adres.
extension SongSearchColumns on SongSearchFields{
  String get emailsColumn => contributorEmails.isEmpty? '': '\n${contributorEmails.join('\n')}\n';
}

/// Piosenki z pul [pools] pasujące do [searchablePhrase] (niepustej, po
/// `searchableWords`): id → jak pasuje. To samo co [SongSearchFields.match]:
/// fraza FTS5 `"…"*` to słowa jedno po drugim, ostatnie jako początek słowa;
/// z `^` — od początku wartości, czyli tytułu. Rodzaj trafienia z rowid
/// ([songSearchRowId]); z kilku trafień piosenki najmocniejsze.
/// [registeredEmails] — adresy osób z rejestru, których imię pasuje do frazy.
///
/// Jedyne zapytanie pisane ręcznie: FTS5 i `json_each` Drift w Dart nie opisze.
Future<Map<String, SongSearchMatch>> searchPublishedSongs(PublishedSongsDb db, String searchablePhrase, {
  required Set<SongPool> pools,
  required Set<String> registeredEmails,
}) async {
  final List<SongPool> bookPools = [for(final pool in pools) if(!pool.isOwn) pool];
  if(bookPools.isEmpty || searchablePhrase.isEmpty) return {};
  // W słowach same litery i cyfry — cudzysłów ani operator FTS5 się nie wkradnie.
  assert(searchablePhrase == searchableWords(searchablePhrase));
  final String phrase = '"$searchablePhrase"*';
  // Pula jak w [publishedSongInPool]: przedział id `?4`/`?5`, `?6`/`?7`…
  final List<String> inPools = [];
  final List<Variable> ranges = [];
  for(final pool in bookPools){
    final (String from, String to) = publishedSongIdRange(pool);
    inPools.add('(i.song_id >= ?${ranges.length + 4} AND i.song_id < ?${ranges.length + 5})');
    ranges.addAll([Variable.withString(from), Variable.withString(to)]);
  }
  final String inPool = '(${inPools.join(' OR ')})';
  const String search = PublishedSongsDb.searchTable;
  const String kind = '(rowid >> $_searchKindShift) & $_searchKindMask';
  // Osoby z rejestru po adresie — tylko w piosenkach bez innego trafienia:
  // przy krótkiej frazie adresów jest wiele, a pasuje prawie cały śpiewnik.
  final String byEmail = registeredEmails.isEmpty? '': ' UNION ALL'
      ' SELECT i.song_id, ${SongSearchMatch.contributor.index} FROM song_index i'
      ' WHERE $inPool AND i.song_key NOT IN (SELECT song_key FROM hits)'
      ' AND EXISTS (SELECT 1 FROM json_each(?3) e WHERE instr(i.contrib_emails, char(10) || e.value || char(10)) > 0)';
  final List<QueryRow> rows = await db.customSelect(
    'WITH hits(song_key, lvl) AS MATERIALIZED ('
      'SELECT rowid >> $_searchKeyShift, ${SongSearchMatch.titleStart.index} FROM $search'
      ' WHERE $search MATCH ?1 AND $kind = ${SongSearchMatch.title.index}'
      ' UNION ALL'
      ' SELECT rowid >> $_searchKeyShift, $kind FROM $search WHERE $search MATCH ?2'
    ')'
    ' SELECT i.song_id, MIN(h.lvl) AS lvl FROM hits h JOIN song_index i ON i.song_key = h.song_key'
    ' WHERE $inPool GROUP BY i.song_id$byEmail',
    variables: [
      Variable.withString('^$phrase'),
      Variable.withString(phrase),
      Variable.withString(jsonEncode(registeredEmails.toList())),
      ...ranges,
    ],
    readsFrom: {db.songIndex},
  ).get();
  return {
    for(final row in rows)
      row.read<String>('song_id'): SongSearchMatch.values[row.read<int>('lvl')],
  };
}
