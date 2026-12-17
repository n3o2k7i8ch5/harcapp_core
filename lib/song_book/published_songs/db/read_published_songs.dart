// Bez Fluttera: odczyt pełnych piosenek śpiewnika z tabel ([songRows]) —
// w apce, na stronie i w generatorze. Tylko dla bazy śpiewnika
// ([PublishedSongsDb]): piosenek własnych tak się nie czyta (tabele oddają
// je ze stratą, prawdą jest ich kod — `songs_schema.dart`).

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../../contributor_data.dart';
import '../../song.dart';
import '../../song_origin.dart';
import '../../song_text.dart';
import '../../songs_db/song_headers.dart';
import '../../songs_db/song_rows.dart';
import '../../songs_db/songs_schema.dart';
import 'song_pool_sql.dart';

/// Piosenki z puli [pool] w kolejności [SongIndex.position] — złożone
/// z kolumn i wierszy części, bez żadnej kopii mapy. Zepsuta piosenka —
/// [FormatException] z jej id.
///
/// Tylko to, co niosą tabele ([songRows]): bez pierwowzoru, z ujednoliconym
/// adresem osoby dodającej. Dla śpiewnika to cała piosenka; piosenkę własną
/// czyta się z jej kodu, nie stąd.
Future<List<Song>> readPublishedSongs(SongTables db, SongPool pool) =>
    _readSongs(db, (id) => songInPool(id, pool));

/// Piosenka [id] ([readPublishedSongs] — te same straty); `null`, gdy jej nie ma.
Future<Song?> readPublishedSong(SongTables db, String id) async =>
    (await _readSongs(db, (songId) => songId.equals(id))).firstOrNull;

/// Piosenki, których id spełnia [where], w kolejności śpiewnika. Części
/// i osoby czytane po tym samym warunku na swoim `song_id` — po kluczu,
/// bez złączenia.
Future<List<Song>> _readSongs(SongTables db, Expression<bool> Function(Expression<String> id) where) async {
  final $SongsTable table = db.songs;
  final $SongIndexTable index = db.songIndex;
  final List<SongRow> songs = [
    for(final row in await (db.select(table).join([
      innerJoin(index, index.songId.equalsExp(table.id), useColumns: false),
    ])
      ..where(where(table.id))
      ..orderBy([OrderingTerm.asc(index.position)])
    ).get())
      row.readTable(table),
  ];
  final List<SongPartRow> parts = await (db.select(db.songParts)
    ..where((p) => where(p.songId))
    ..orderBy([(p) => OrderingTerm.asc(p.songId), (p) => OrderingTerm.asc(p.position)])
  ).get();
  final List<SongContributorRow> contributors = await (db.select(db.songContributors)
    ..where((c) => where(c.songId))
    ..orderBy([(c) => OrderingTerm.asc(c.songId), (c) => OrderingTerm.asc(c.position)])
  ).get();
  return songsOf(songs, parts, contributors);
}

/// Osoby dodające piosenki z puli [pool], w kolejności [SongIndex.position]:
/// id → osoby. Tylko piosenki, które je mają.
Future<Map<String, List<ContributorRef>>> readPublishedContributorRefs(SongTables db, SongPool pool) async {
  final $SongContributorsTable contributors = db.songContributors;
  final $SongIndexTable index = db.songIndex;
  final List<TypedResult> rows = await (db.select(contributors).join([
    innerJoin(index, index.songId.equalsExp(contributors.songId), useColumns: false),
  ])
    ..where(songInPool(contributors.songId, pool))
    ..orderBy([OrderingTerm.asc(index.position), OrderingTerm.asc(contributors.position)])
  ).get();
  final Map<String, List<ContributorRef>> refs = {};
  for(final row in rows){
    final SongContributorRow contributor = row.readTable(contributors);
    (refs[contributor.songId] ??= []).add(decodingSong(contributor.songId, () => _contributorRefOf(contributor)));
  }
  return refs;
}

/// Piosenki z wierszy bazy, w kolejności [songs]; części i osoby dodające
/// po `position`. Zepsuta piosenka (np. powtórzenie refrenu bez refrenu,
/// kolumny niezgodne z rodzajem części) — [FormatException] z jej id.
List<Song> songsOf(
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
      decodingSong(song.id, () => _songOf(song, partsBySong[song.id] ?? const [], contributorsBySong[song.id] ?? const [])),
  ];
}

Song _songOf(SongRow song, List<SongPartRow> parts, List<SongContributorRow> contributors){
  final SongContent content = SongContent(
    _bodyOf(parts),
    hidTitles: jsonStrings(song.hidTitles),
    origins: SongOrigin.listFromJson(jsonDecode(song.origins)),
    authors: jsonStrings(song.authors),
    composers: jsonStrings(song.composers),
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
      _ => throw const FormatException('ContributorData: dane osoby dodającej niepełne'),
    },
  );
  return Song(
    id: song.id,
    title: song.title,
    performers: jsonStrings(song.performers),
    tags: jsonStrings(song.tags),
    youtubeVideoId: song.ytVideoId,
    content: content,
  );
}

/// Tekst piosenki z wierszy `song_parts` (po `position`). Powtórzenie
/// refrenu bez refrenu odrzuca dopiero `songPartsOf` — jedna reguła dla
/// bazy i mapy piosenki.
SongBody _bodyOf(List<SongPartRow> rows){
  SongStanza? refren;
  final List<SongBodyPart> parts = [];
  for(final row in rows){
    switch(row){
      case SongPartRow(kind: SongPartKind.refrenRepeat, :final times?, partText: null, chords: null, shift: null):
        parts.add(SongRefrenRepeat(times));
      case SongPartRow(kind: SongPartKind.refren || SongPartKind.verse, :final partText?, :final chords?, :final shift?, times: null):
        final SongStanza stanza = SongStanza(partText, chords, shift: shift);
        if(row.kind == SongPartKind.verse) parts.add(stanza);
        else if(refren == null) refren = stanza;
        else throw FormatException('SongPartRow: drugi refren (część ${row.position})');
      default:
        throw FormatException('SongPartRow ${row.position}: kolumny niezgodne z rodzajem „${row.kind.name}”');
    }
  }
  return SongBody(refren: refren, parts: parts);
}

/// Osoba dodająca z wiersza `song_contributors`.
ContributorRef _contributorRefOf(SongContributorRow row) => ContributorRef.fromApiRespMap({
  if(row.person case final person?)
    ContributorRef.PARAM_PERSON: switch(jsonDecode(person)){
      final Map<String, dynamic> map => map,
      final other => throw FormatException('ContributorRef: osoba dodająca to nie mapa: $other'),
    },
  ContributorRef.PARAM_EMAIL_REF: row.emailRef,
  ContributorRef.PARAM_USER_KEY_REF: row.userKeyRef,
});

