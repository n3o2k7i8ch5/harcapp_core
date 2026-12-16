// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`), a czyta je ten sam kod w apce, na stronie
// i w narzędziach.

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../contributor_data.dart';
import '../parse_song.dart';
import '../song_origin.dart';
import '../song_search_fields.dart';
import '../song_text.dart';
import 'db/published_songs_db.dart';

/// Wiersze bazy jednej piosenki ([publishedSongRows]).
typedef PublishedSongRows = ({
  SongsCompanion song,
  SongIndexCompanion index,
  List<SongPartsCompanion> parts,
  List<SongContributorsCompanion> contributors,
  List<SongSearchRow> search,
});

/// Wiersz [PublishedSongsDb.searchTable]: rowid ([songSearchRowId]) i słowa.
typedef SongSearchRow = ({int rowId, String words});

/// Wiersze bazy z piosenki: kolumna na pole, części i osoby dodające osobno,
/// do tego to, co z niej wyliczone ([SongIndex], [songSearchRows]). Czyta je
/// z powrotem [readPublishedSongs]. [key] — `SongIndex.songKey`, inny dla
/// każdej piosenki.
PublishedSongRows publishedSongRows(ParsedSong song, {required int position, required int key}){
  final (:header, :content) = song;
  final String id = header.id;
  final SongSearchFields search = SongSearchFields.of(header, content);
  final ContributorData? contributorData = content.contributorData;
  final SongBody body = content.body;
  return (
    song: SongsCompanion.insert(
      id: id,
      title: header.title,
      hidTitles: jsonEncode(content.hidTitles),
      authors: jsonEncode(content.authors),
      composers: jsonEncode(content.composers),
      performers: jsonEncode(header.performers),
      tags: jsonEncode(header.tags),
      origins: jsonEncode([for(final origin in content.origins) origin.toJsonMap()]),
      releaseDate: Value(content.releaseDate?.toIso8601String()),
      showRelDateMonth: content.showRelDateMonth,
      showRelDateDay: content.showRelDateDay,
      ytVideoId: Value(header.youtubeVideoId),
      contributorEmail: Value(contributorData?.email),
      contributionDate: Value(contributorData?.contributionDate.toIso8601String()),
      contributionRulesVersion: Value(contributorData?.acceptedRulesVersion),
    ),
    index: SongIndexCompanion.insert(
      songKey: Value(key),
      songId: id,
      position: position,
      hasChords: content.hasChords,
      contribEmails: search.emailsColumn,
    ),
    parts: [
      for(final (i, (kind, part)) in [
        if(body.refren case final refren?) (SongPartKind.refren, refren),
        for(final part in body.parts)
          (part is SongVerse? SongPartKind.verse: SongPartKind.refrenRepeat, part),
      ].indexed)
        switch(part){
          SongVerse(:final text, :final chords, :final shift) => SongPartsCompanion.insert(
            songId: id, position: i, kind: kind,
            partText: Value(text), chords: Value(chords), shift: Value(shift),
          ),
          SongRefrenRepeat(:final times) => SongPartsCompanion.insert(
            songId: id, position: i, kind: kind, times: Value(times),
          ),
        },
    ],
    contributors: [
      for(final (i, ref) in content.contribRefs.indexed)
        SongContributorsCompanion.insert(
          songId: id,
          position: i,
          emailRef: Value(ref.emailRef),
          userKeyRef: Value(ref.userKeyRef),
          // Osoba tak, jak w mapie piosenki — czyta ją z powrotem ten sam
          // parser (`ContributorRef.fromApiRespMap`).
          person: Value(switch(ref.person){
            final person? => jsonEncode(person.toApiJsonMap()),
            null => null,
          }),
        ),
    ],
    search: songSearchRows(key, search),
  );
}

/// Warunek „id piosenki z puli [pool]” jako przedział: przedrostek ≤ id <
/// przedrostek z ostatnim znakiem o jeden dalej. SQLite porównuje napisy
/// bajtami (BINARY), więc przedział to dokładnie id z tym przedrostkiem,
/// a czyta go z indeksu klucza — bez przeglądania całej tabeli.
Expression<bool> publishedSongInPool(Expression<String> id, SongPool pool){
  final (String from, String to) = publishedSongIdRange(pool);
  return id.isBiggerOrEqualValue(from) & id.isSmallerThanValue(to);
}

/// Przedział id puli [pool] ([publishedSongInPool]): `[od, do)`.
(String, String) publishedSongIdRange(SongPool pool){
  if(pool.isOwn) throw ArgumentError.value(pool, 'pool', 'w bazie śpiewnika nie ma własnych piosenek');
  final String prefix = pool.idPrefix;
  final int last = prefix.codeUnitAt(prefix.length - 1);
  // Kolejny znak ASCII to kolejny bajt UTF-8.
  assert(last < 0x7F);
  return (prefix, prefix.substring(0, prefix.length - 1) + String.fromCharCode(last + 1));
}

/// Nagłówki całego śpiewnika w kolejności śpiewnika (pule przemieszane —
/// każda ma własną kolejność), z widoku [SongHeaders]. [errors] — id
/// piosenek, których nagłówka nie dało się odczytać.
Future<({List<SongHeader> headers, List<String> errors})> readPublishedSongHeaders(PublishedSongsDb db) async {
  final List<SongHeaderRow> rows = await (db.select(db.songHeaders)
    ..orderBy([(h) => OrderingTerm.asc(h.position)])
  ).get();
  final List<SongHeader> headers = [];
  final List<String> errors = [];
  for(final row in rows){
    try {
      headers.add(_decoding(row.id, () => SongHeader(
        id: row.id,
        title: row.title,
        performers: _strings(row.performers),
        tags: _strings(row.tags),
        youtubeVideoId: row.ytVideoId,
        hasChords: row.hasChords,
      )));
    } on FormatException {
      errors.add(row.id);
    }
  }
  return (headers: headers, errors: errors);
}

/// Piosenki z puli [pool] w kolejności śpiewnika — złożone z kolumn i wierszy
/// części, bez żadnej kopii mapy. Zepsuta piosenka — [FormatException] z jej id.
Future<List<ParsedSong>> readPublishedSongs(PublishedSongsDb db, SongPool pool) =>
    _readSongs(db, (id) => publishedSongInPool(id, pool));

/// Piosenka [id] ([readPublishedSongs]); `null`, gdy jej nie ma.
Future<ParsedSong?> readPublishedSong(PublishedSongsDb db, String id) async =>
    (await _readSongs(db, (songId) => songId.equals(id))).firstOrNull;

/// Piosenki, których id spełnia [where], w kolejności śpiewnika. Części
/// i osoby czytane po tym samym warunku na swoim `song_id` — po kluczu,
/// bez złączenia.
Future<List<ParsedSong>> _readSongs(PublishedSongsDb db, Expression<bool> Function(Expression<String> id) where) async {
  final $SongsTable songs = db.songs;
  final $SongIndexTable index = db.songIndex;
  final List<SongRow> songRows = [
    for(final row in await (db.select(songs).join([
      innerJoin(index, index.songId.equalsExp(songs.id), useColumns: false),
    ])
      ..where(where(songs.id))
      ..orderBy([OrderingTerm.asc(index.position)])
    ).get())
      row.readTable(songs),
  ];
  final List<SongPartRow> parts = await (db.select(db.songParts)
    ..where((p) => where(p.songId))
    ..orderBy([(p) => OrderingTerm.asc(p.songId), (p) => OrderingTerm.asc(p.position)])
  ).get();
  final List<SongContributorRow> contributors = await (db.select(db.songContributors)
    ..where((c) => where(c.songId))
    ..orderBy([(c) => OrderingTerm.asc(c.songId), (c) => OrderingTerm.asc(c.position)])
  ).get();
  return publishedSongsOf(songRows, parts, contributors);
}

/// Osoby dodające piosenki z puli [pool], w kolejności śpiewnika: id → osoby.
/// Tylko piosenki, które je mają.
Future<Map<String, List<ContributorRef>>> readPublishedContributorRefs(PublishedSongsDb db, SongPool pool) async {
  final $SongContributorsTable contributors = db.songContributors;
  final $SongIndexTable index = db.songIndex;
  final List<TypedResult> rows = await (db.select(contributors).join([
    innerJoin(index, index.songId.equalsExp(contributors.songId), useColumns: false),
  ])
    ..where(publishedSongInPool(contributors.songId, pool))
    ..orderBy([OrderingTerm.asc(index.position), OrderingTerm.asc(contributors.position)])
  ).get();
  final Map<String, List<ContributorRef>> refs = {};
  for(final row in rows){
    final SongContributorRow contributor = row.readTable(contributors);
    (refs[contributor.songId] ??= []).add(_decoding(contributor.songId, () => _contributorRefOf(contributor)));
  }
  return refs;
}

/// Piosenki z wierszy bazy, w kolejności [songs]; części i osoby dodające
/// po `position`. Zepsuta piosenka (np. powtórzenie refrenu bez refrenu,
/// kolumny niezgodne z rodzajem części) — [FormatException] z jej id.
List<ParsedSong> publishedSongsOf(
  Iterable<SongRow> songs,
  Iterable<SongPartRow> parts,
  Iterable<SongContributorRow> contributors,
){
  final Map<String, List<SongPartRow>> partsBySong = {};
  for(final part in parts) (partsBySong[part.songId] ??= []).add(part);
  final Map<String, List<SongContributorRow>> contributorsBySong = {};
  for(final contributor in contributors) (contributorsBySong[contributor.songId] ??= []).add(contributor);
  return [
    for(final song in songs)
      _decoding(song.id, () => _songOf(song, partsBySong[song.id] ?? const [], contributorsBySong[song.id] ?? const [])),
  ];
}

/// [decode] piosenki [id]; zepsute dane — [FormatException] z id, a nie
/// błąd typu w środku składania.
T _decoding<T>(String id, T Function() decode){
  try {
    return decode();
  } on FormatException catch(e){
    throw FormatException('$id: ${e.message}');
  } on TypeError catch(e){
    throw FormatException('$id: zepsute dane w bazie ($e)');
  }
}

ParsedSong _songOf(SongRow song, List<SongPartRow> parts, List<SongContributorRow> contributors){
  final SongContent content = SongContent(
    _bodyOf(parts),
    hidTitles: _strings(song.hidTitles),
    origins: SongOrigin.listFromJson(jsonDecode(song.origins)),
    authors: _strings(song.authors),
    composers: _strings(song.composers),
    releaseDate: switch(song.releaseDate){
      final date? => DateTime.parse(date),
      null => null,
    },
    showRelDateMonth: song.showRelDateMonth,
    showRelDateDay: song.showRelDateDay,
    contribRefs: [for(final row in contributors) _contributorRefOf(row)],
    contributorData: switch((song.contributorEmail, song.contributionDate, song.contributionRulesVersion)){
      (null, null, null) => null,
      (final email?, final date?, final rulesVersion?) => ContributorData(
        email: email,
        contributionDate: DateTime.parse(date),
        acceptedRulesVersion: rulesVersion,
      ),
      _ => throw const FormatException('dane osoby dodającej niepełne'),
    },
  );
  final SongHeader header = SongHeader(
    id: song.id,
    title: song.title,
    performers: _strings(song.performers),
    tags: _strings(song.tags),
    youtubeVideoId: song.ytVideoId,
    hasChords: content.hasChords,
  );
  return (header: header, content: content);
}

/// Tekst piosenki z wierszy `song_parts` (po `position`). Powtórzenie
/// refrenu bez refrenu odrzuca dopiero `songPartsOf` — jedna reguła dla
/// bazy i mapy piosenki.
SongBody _bodyOf(List<SongPartRow> rows){
  SongVerse? refren;
  final List<SongBodyPart> parts = [];
  for(final row in rows){
    switch(row){
      case SongPartRow(kind: SongPartKind.refrenRepeat, :final times?, partText: null, chords: null, shift: null):
        parts.add(SongRefrenRepeat(times));
      case SongPartRow(kind: SongPartKind.refren || SongPartKind.verse, :final partText?, :final chords?, :final shift?, times: null):
        final SongVerse verse = SongVerse(partText, chords, shift: shift);
        if(row.kind == SongPartKind.verse) parts.add(verse);
        else if(refren == null) refren = verse;
        else throw FormatException('drugi refren (część ${row.position})');
      default:
        throw FormatException('część ${row.position}: kolumny niezgodne z rodzajem „${row.kind.name}”');
    }
  }
  return SongBody(refren: refren, parts: parts);
}

/// Osoba dodająca z wiersza `song_contributors`.
ContributorRef _contributorRefOf(SongContributorRow row) => ContributorRef.fromApiRespMap({
  if(row.person case final person?)
    ContributorRef.PARAM_PERSON: switch(jsonDecode(person)){
      final Map<String, dynamic> map => map,
      final other => throw FormatException('osoba dodająca to nie mapa: $other'),
    },
  ContributorRef.PARAM_EMAIL_REF: row.emailRef,
  ContributorRef.PARAM_USER_KEY_REF: row.userKeyRef,
});

/// Lista napisów z kolumny JSON.
List<String> _strings(String json) => switch(jsonDecode(json)){
  final List list when list.every((e) => e is String) => List<String>.from(list),
  final other => throw FormatException('to nie lista napisów: $other'),
};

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
