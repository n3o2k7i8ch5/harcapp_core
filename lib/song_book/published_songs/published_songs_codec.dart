// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`), a czyta je ten sam kod w apce, na stronie
// i w narzędziach.

import 'dart:convert';

import 'package:drift/drift.dart';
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
  List<SongPartsCompanion> parts,
  List<SongContributorsCompanion> contributors,
});

/// Wiersze bazy z piosenki: kolumna na pole, części i osoby dodające osobno,
/// do tego indeks do szukania ([SongSearchColumns]). Czyta je z powrotem
/// [publishedSongsOf].
PublishedSongRows publishedSongRows(ParsedSong song, {required int position}){
  final (:header, :content) = song;
  final String id = header.id;
  final SongSearchFields search = SongSearchFields.of(header, content);
  final ContributorData? contributorData = content.contributorData;
  final SongBody body = content.body;
  return (
    song: SongsCompanion.insert(
      id: id,
      position: position,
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
      searchTitles: search.titlesColumn,
      searchCreators: search.creatorsColumn,
      searchOrigins: search.originsColumn,
      searchText: search.text,
      searchContributors: search.contributorsColumn,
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
        _contributorRow(id, i, ref),
    ],
  );
}

SongContributorsCompanion _contributorRow(String songId, int position, ContributorRef ref){
  // Wartości osoby tak, jak w mapie piosenki — czyta je z powrotem ten sam
  // parser (`ContributorRef.fromApiRespMap`).
  final Map? person = ref.person?.toApiJsonMap();
  return SongContributorsCompanion.insert(
    songId: songId,
    position: position,
    emailRef: Value(ref.emailRef),
    userKeyRef: Value(ref.userKeyRef),
    personName: Value(person?['name']),
    personRankHarc: Value(person?['rankHarc']),
    personRankInstr: Value(person?['rankInstr']),
    personDruzyna: Value(person?['druzyna']),
    personSrodowisko: Value(person?['srodowisko'] == null? null: jsonEncode(person!['srodowisko'])),
    personComment: Value(person?['comment']),
  );
}

/// Osoba dodająca z wiersza `song_contributors`.
ContributorRef publishedContributorRefOf(Map<String, Object?> row) => ContributorRef.fromApiRespMap({
  if(row['person_name'] != null)
    ContributorRef.PARAM_PERSON: <String, Object?>{
      'name': row['person_name'],
      'rankHarc': row['person_rank_harc'],
      'rankInstr': row['person_rank_instr'],
      'druzyna': row['person_druzyna'],
      'srodowisko': switch(row['person_srodowisko']){
        final String json => jsonDecode(json),
        _ => null,
      },
      'comment': row['person_comment'],
    },
  ContributorRef.PARAM_EMAIL_REF: row['email_ref'],
  ContributorRef.PARAM_USER_KEY_REF: row['user_key_ref'],
});

/// Znaki, które `String.trim` w Dart uznaje za odstęp.
const List<int> _dartWhitespace = [
  0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680,
  0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A,
  0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF,
];

/// Czy piosenka (wiersz `songs`) ma chwyty — z jej części, ta sama reguła co
/// [SongText.hasChords]: chwyty z samych odstępów to brak chwytów, refren
/// liczy się tylko wtedy, gdy się go śpiewa.
final String publishedSongHasChordsSql = 'EXISTS ('
  'SELECT 1 FROM song_parts p WHERE p.song_id = songs.id'
  " AND trim(p.chords, char(${_dartWhitespace.join(', ')})) != ''"
  " AND (p.kind = '${SongPartKind.verse.name}' OR EXISTS ("
  'SELECT 1 FROM song_parts r WHERE r.song_id = songs.id'
  " AND r.kind = '${SongPartKind.refrenRepeat.name}' AND r.times > 0"
  '))'
  ')';

/// Nagłówki całego śpiewnika w kolejności śpiewnika (każda pula osobno),
/// tylko kolumny nagłówka — czyta je [publishedSongHeaderOf].
final String publishedSongHeadersSql =
  'SELECT id, title, performers, tags, yt_video_id, $publishedSongHasChordsSql AS has_chords'
  ' FROM songs ORDER BY position';

/// Nagłówek z wiersza [publishedSongHeadersSql].
SongHeader publishedSongHeaderOf(Map<String, Object?> row) => SongHeader(
  id: row['id'] as String,
  title: row['title'] as String,
  performers: _strings(row['performers']),
  tags: _strings(row['tags']),
  youtubeVideoId: row['yt_video_id'] as String?,
  hasChords: _bool(row['has_chords']),
);

/// Warunek „piosenka z puli [pool]” na tabeli `songs` — po przedrostku id
/// ([SongPool.idPrefix]), bo puli baza nie trzyma. `substr`, nie LIKE: `_`
/// w przedrostku to dla LIKE dowolny znak.
String publishedSongPoolSql(SongPool pool){
  if(pool.isOwn) throw ArgumentError.value(pool, 'pool', 'w bazie śpiewnika nie ma własnych piosenek');
  return "substr(songs.id, 1, ${pool.idPrefix.length}) = '${pool.idPrefix}'";
}

/// Zapytania o całe piosenki spełniające [where] (warunek na `songs`,
/// np. [publishedSongPoolSql]): piosenki w kolejności śpiewnika, ich części
/// i osoby dodające. Składa je [publishedSongsOf].
({String songs, String parts, String contributors}) publishedSongsSql(String where) => (
  songs: 'SELECT id, title, hid_titles, authors, composers, performers, tags, origins,'
    ' release_date, show_rel_date_month, show_rel_date_day, yt_video_id,'
    ' contributor_email, contribution_date, contribution_rules_version'
    ' FROM songs WHERE $where ORDER BY position',
  parts: 'SELECT p.* FROM song_parts p JOIN songs ON songs.id = p.song_id'
    ' WHERE $where ORDER BY p.song_id, p.position',
  contributors: 'SELECT c.* FROM song_contributors c JOIN songs ON songs.id = c.song_id'
    ' WHERE $where ORDER BY c.song_id, c.position',
);

/// Piosenki z wierszy zapytań [publishedSongsSql], w kolejności [songs].
List<ParsedSong> publishedSongsOf(
  Iterable<Map<String, Object?>> songs,
  Iterable<Map<String, Object?>> parts,
  Iterable<Map<String, Object?>> contributors,
){
  final Map<String, List<Map<String, Object?>>> partsBySong = _bySong(parts);
  final Map<String, List<Map<String, Object?>>> contributorsBySong = _bySong(contributors);
  return [
    for(final song in songs)
      _songOf(song, partsBySong[song['id']] ?? const [], contributorsBySong[song['id']] ?? const []),
  ];
}

Map<String, List<Map<String, Object?>>> _bySong(Iterable<Map<String, Object?>> rows){
  final Map<String, List<Map<String, Object?>>> bySong = {};
  for(final row in rows)
    (bySong[row['song_id'] as String] ??= []).add(row);
  return bySong;
}

ParsedSong _songOf(Map<String, Object?> song, List<Map<String, Object?>> parts, List<Map<String, Object?>> contributors){
  final String? contributorEmail = song['contributor_email'] as String?;
  final SongContent content = SongContent(
    _bodyOf(parts),
    hidTitles: _strings(song['hid_titles']),
    origins: SongOrigin.listFromJson(jsonDecode(song['origins'] as String)),
    authors: _strings(song['authors']),
    composers: _strings(song['composers']),
    releaseDate: switch(song['release_date']){
      final String date => DateTime.parse(date),
      _ => null,
    },
    showRelDateMonth: _bool(song['show_rel_date_month']),
    showRelDateDay: _bool(song['show_rel_date_day']),
    contribRefs: [for(final row in contributors) publishedContributorRefOf(row)],
    contributorData: contributorEmail == null? null: ContributorData(
      email: contributorEmail,
      contributionDate: DateTime.parse(song['contribution_date'] as String),
      acceptedRulesVersion: song['contribution_rules_version'] as String,
    ),
  );
  final SongHeader header = SongHeader(
    id: song['id'] as String,
    title: song['title'] as String,
    performers: _strings(song['performers']),
    tags: _strings(song['tags']),
    youtubeVideoId: song['yt_video_id'] as String?,
    hasChords: content.hasChords,
  );
  return (header: header, content: content);
}

/// Tekst piosenki z wierszy `song_parts` (po `position`).
SongBody _bodyOf(List<Map<String, Object?>> rows){
  SongVerse? refren;
  final List<SongBodyPart> parts = [];
  for(final row in rows){
    final SongPartKind kind = SongPartKind.values.byName(row['kind'] as String);
    if(kind == SongPartKind.refrenRepeat){
      parts.add(SongRefrenRepeat(row['times'] as int));
      continue;
    }
    final SongVerse verse = SongVerse(
      row['text'] as String,
      row['chords'] as String,
      shift: _bool(row['shift']),
    );
    if(kind == SongPartKind.refren) refren = verse;
    else parts.add(verse);
  }
  return SongBody(refren: refren, parts: parts);
}

List<String> _strings(Object? json) => List<String>.from(jsonDecode(json as String) as List);

/// SQLite trzyma prawdę/fałsz jako 1/0.
bool _bool(Object? value) => value == 1 || value == true;

/// Kolumny do szukania: wartości rozdzielone `\n` — [searchableString] go
/// nie zostawia, więc fraza nie przejdzie z jednej wartości w drugą. Czyta
/// je [publishedSongMatchSql].
extension SongSearchColumns on SongSearchFields{
  /// Każdy tytuł poprzedzony `\n`: „zaczyna się od” to `instr(kolumna, '\n' || fraza)`.
  String get titlesColumn => titles.map((title) => '\n$title').join();
  String get creatorsColumn => creators.join('\n');
  String get originsColumn => origins.join('\n');
  String get contributorsColumn => contributorNames.join('\n');
  /// Każdy adres między `\n` — pasuje tylko cały adres.
  String get emailsColumn => contributorEmails.isEmpty? '': '\n${contributorEmails.join('\n')}\n';
}

/// [SongSearchMatch.index] z kolumn do szukania ([SongSearchColumns]) albo
/// `NULL` — te same progi co [SongSearchFields.match]. `?1` — fraza po
/// `searchableString`, `?2` — adresy z rejestru (lista JSON). `instr`,
/// nie LIKE: `%` i `_` we frazie to zwykłe znaki.
final String publishedSongMatchSql = 'CASE'
  ' WHEN instr(search_titles, char(10) || ?1) > 0 THEN ${SongSearchMatch.titleStart.index}'
  ' WHEN instr(search_titles, ?1) > 0 THEN ${SongSearchMatch.title.index}'
  ' WHEN instr(search_creators, ?1) > 0 THEN ${SongSearchMatch.creators.index}'
  ' WHEN instr(search_origins, ?1) > 0 THEN ${SongSearchMatch.origin.index}'
  ' WHEN instr(search_text, ?1) > 0 THEN ${SongSearchMatch.text.index}'
  ' WHEN instr(search_contributors, ?1) > 0'
  '  OR EXISTS (SELECT 1 FROM json_each(?2) e WHERE instr(songs.contrib_emails, char(10) || e.value || char(10)) > 0)'
  ' THEN ${SongSearchMatch.contributor.index}'
  ' END';
