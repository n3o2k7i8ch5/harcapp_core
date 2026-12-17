// Bez Fluttera: odczyt wierszy bazy ([songRows]) — ten sam kod w apce, na
// stronie i w narzędziach, na każdej bazie ze wspólnym schematem piosenek
// ([SongTables]).

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../contributor_data.dart';
import '../song.dart';
import '../song_origin.dart';
import '../song_text.dart';
import 'song_pool_sql.dart';
import 'song_rows.dart';
import 'songs_schema.dart';

/// Nagłówki wszystkich piosenek w bazie w kolejności [SongIndex.position]
/// (pule przemieszane — każda ma własną kolejność), z widoku [SongHeaders].
/// [errors] — id piosenek, których nagłówka nie dało się odczytać.
Future<({List<SongHeader> headers, List<String> errors})> readSongHeaders(SongTables db) async {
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

/// Piosenki z puli [pool] w kolejności [SongIndex.position] — złożone
/// z kolumn i wierszy części, bez żadnej kopii mapy. Zepsuta piosenka —
/// [FormatException] z jej id.
///
/// Tylko to, co niosą tabele ([songRows]): bez pierwowzoru, z ujednoliconym
/// adresem osoby dodającej. Dla śpiewnika to cała piosenka; piosenkę własną
/// czyta się z jej kodu, nie stąd.
Future<List<Song>> readSongs(SongTables db, SongPool pool) =>
    _readSongs(db, (id) => songInPool(id, pool));

/// Piosenka [id] ([readSongs] — te same straty); `null`, gdy jej nie ma.
Future<Song?> readSong(SongTables db, String id) async =>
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
Future<Map<String, List<ContributorRef>>> readContributorRefs(SongTables db, SongPool pool) async {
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
    (refs[contributor.songId] ??= []).add(_decoding(contributor.songId, () => _contributorRefOf(contributor)));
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

Song _songOf(SongRow song, List<SongPartRow> parts, List<SongContributorRow> contributors){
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
  return Song(
    id: song.id,
    title: song.title,
    performers: _strings(song.performers),
    tags: _strings(song.tags),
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
