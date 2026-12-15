// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;

import '../song_header_fields.dart';
import '../song_map_keys.dart';
import '../song_pool.dart';
import '../song_search_fields.dart';
import '../song_text.dart';
import 'db/published_songs_db.dart';

/// Wiersz bazy z mapy piosenki (jak w YAML-u i `.hrcpsng`, bez id).
/// Piosenka w dwóch kawałkach, bez powtórzeń: reszta mapy (wszystko poza
/// częściami i refrenem) jako JSON i części z refrenem jako spakowany JSON.
/// Do tego kolumny nagłówka i do szukania — liczone tak samo, jak w apce
/// i na stronie ([songHeaderFieldsOf], [SongSearchFields]).
SongsCompanion publishedSongRow({
  required SongPool pool,
  required String id,
  required int position,
  required Map song,
}){
  final SongText text = SongText.fromSongMap(song);
  final SongHeaderFields header = songHeaderFieldsOf(song, hasChords: text.hasChords);
  final SongSearchFields search = SongSearchFields.fromSongMap(song, text: text);
  return SongsCompanion.insert(
    id: id,
    pool: pool,
    position: position,
    title: header.title,
    performers: jsonEncode(header.performers),
    tags: jsonEncode(header.tags),
    ytVideoId: Value(header.ytVideoId),
    hasChords: header.hasChords,
    metaMap: jsonEncode(metaMapOf(song)),
    body: encodeSongBody(song),
    searchTitles: search.titlesColumn,
    searchMeta: search.metaColumn,
    searchText: search.text,
    searchContributors: search.contributorsColumn,
    contribEmails: search.emailsColumn,
  );
}

/// Mapa piosenki bez części i refrenu.
Map metaMapOf(Map songMap) => {
  for(final MapEntry e in songMap.entries)
    if(e.key != kSongPartsKey && e.key != kSongRefrenKey) e.key: e.value,
};

/// Części i refren piosenki, spakowane.
Uint8List encodeSongBody(Map songMap) => ZLibEncoder().encodeBytes(utf8.encode(jsonEncode({
  for(final MapEntry e in songMap.entries)
    if(e.key == kSongPartsKey || e.key == kSongRefrenKey) e.key: e.value,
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
