// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../comm_classes/text_utils.dart';
import '../song_map_keys.dart';
import '../song_pool.dart';
import '../song_text.dart';
import 'db/published_songs_db.dart';

/// Wiersz bazy z mapy piosenki (jak w YAML-u i `.hrcpsng`, bez id).
/// Piosenka w dwóch kawałkach, bez powtórzeń: nagłówek (wszystko poza
/// częściami i refrenem) jako JSON i części z refrenem jako spakowany JSON.
SongsCompanion publishedSongRow({
  required SongPool pool,
  required String id,
  required int position,
  required Map song,
}){
  final SongContent content = SongContent.fromSongMap(song);
  return SongsCompanion.insert(
    id: id,
    pool: pool,
    position: position,
    headerMap: jsonEncode(headerMapOf(song)),
    hasChords: content.hasChords,
    body: encodeSongBody(song),
    searchText: searchableString(content.text),
  );
}

/// Mapa piosenki bez części i refrenu — z niej nagłówek piosenki.
Map headerMapOf(Map songMap) => {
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
String songCodeOf(String headerMap, Uint8List body){
  final String bodyJson = _songBodyJson(body);
  if(bodyJson == '{}') return headerMap;
  if(headerMap == '{}') return bodyJson;
  return '${headerMap.substring(0, headerMap.length - 1)},${bodyJson.substring(1)}';
}

/// Cała mapa piosenki z wiersza bazy: nagłówek i części.
Map songMapOf(String headerMap, Uint8List body) => {
  ...jsonDecode(headerMap) as Map,
  ...decodeSongBody(body),
};
