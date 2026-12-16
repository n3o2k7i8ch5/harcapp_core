// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';

import '../parse_song.dart';
import '../song_map_keys.dart';
import '../song_search_fields.dart';
import 'db/published_songs_db.dart';

/// Wiersz bazy z mapy piosenki (jak w YAML-u i `.hrcpsng`, bez id).
/// Piosenka w dwóch kawałkach, bez powtórzeń: reszta mapy (wszystko poza
/// częściami i refrenem) jako JSON i części z refrenem jako spakowany JSON.
/// Do tego kolumny nagłówka ([publishedSongHeaderOf] czyta je z powrotem)
/// i do szukania ([SongSearchColumns]) — z [parseSong], jak w apce i na
/// stronie.
SongsCompanion publishedSongRow({
  required SongPool pool,
  required String id,
  required int position,
  required Map song,
}){
  final (:header, :content) = parseSong(id, pool, song);
  final SongSearchFields search = SongSearchFields.of(header, content);
  return SongsCompanion.insert(
    id: id,
    pool: pool,
    position: position,
    title: header.title,
    performers: jsonEncode(header.performers),
    tags: jsonEncode(header.tags),
    ytVideoId: Value(header.youtubeVideoId),
    hasChords: header.hasChords,
    metaMap: jsonEncode(metaMapOf(song)),
    body: encodeSongBody(song),
    searchTitles: search.titlesColumn,
    searchCreators: search.creatorsColumn,
    searchOrigins: search.originsColumn,
    searchText: search.text,
    searchContributors: search.contributorsColumn,
    contribEmails: search.emailsColumn,
  );
}

/// Kolumny nagłówka — wystarczą do [publishedSongHeaderOf].
List<Expression> publishedSongHeaderColumns($SongsTable t) =>
    [t.id, t.pool, t.title, t.performers, t.tags, t.ytVideoId, t.hasChords];

/// Nagłówek z wiersza bazy ([publishedSongHeaderColumns]) — bez parsowania
/// mapy piosenki.
SongHeader publishedSongHeaderOf(TypedResult row, $SongsTable t) => SongHeader(
  id: row.read(t.id)!,
  pool: t.pool.converter.fromSql(row.read(t.pool)!),
  title: row.read(t.title)!,
  performers: _strings(row.read(t.performers)!),
  tags: _strings(row.read(t.tags)!),
  youtubeVideoId: row.read(t.ytVideoId),
  hasChords: row.read(t.hasChords)!,
);

List<String> _strings(String json) => List<String>.from(jsonDecode(json) as List);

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

/// Mapa piosenki bez części i refrenu.
Map metaMapOf(Map songMap) => {
  for(final MapEntry e in songMap.entries)
    if(e.key != SongKeys.PARAM_PARTS && e.key != SongKeys.PARAM_REFREN) e.key: e.value,
};

/// Części i refren piosenki, spakowane.
Uint8List encodeSongBody(Map songMap) => ZLibEncoder().encodeBytes(utf8.encode(jsonEncode({
  for(final MapEntry e in songMap.entries)
    if(e.key == SongKeys.PARAM_PARTS || e.key == SongKeys.PARAM_REFREN) e.key: e.value,
})));

String _songBodyJson(Uint8List body) => utf8.decode(ZLibDecoder().decodeBytes(body));

/// Części i refren z [encodeSongBody] — tyle wystarczy do treści piosenki.
Map decodeSongBody(Uint8List body) => jsonDecode(_songBodyJson(body)) as Map;

/// Kod całej piosenki (JSON) z wiersza bazy — sklejony z obu obiektów
/// bez parsowania, żeby wczytanie całego śpiewnika nie kosztowało więcej.
String songCodeOf(String metaMap, Uint8List body){
  final String bodyJson = _songBodyJson(body);
  if(bodyJson == '{}') return metaMap;
  if(metaMap == '{}') return bodyJson;
  return '${metaMap.substring(0, metaMap.length - 1)},${bodyJson.substring(1)}';
}

/// Cała mapa piosenki z wiersza bazy: reszta mapy i części.
Map songMapOf(String metaMap, Uint8List body) => {
  ...jsonDecode(metaMap) as Map,
  ...decodeSongBody(body),
};
