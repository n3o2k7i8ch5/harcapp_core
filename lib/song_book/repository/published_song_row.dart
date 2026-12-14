// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`).

import 'dart:convert';

import '../../comm_classes/text_utils.dart';
import '../song_map_keys.dart';
import '../song_pool.dart';
import '../song_text.dart';
import 'published_songs_db.dart';

/// Wiersz bazy z mapy piosenki (jak w YAML-u i `.hrcpsng`, bez id).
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
    code: jsonEncode(song),
    searchText: searchableString(content.text),
  );
}

/// Mapa piosenki bez części i refrenu — z niej nagłówek piosenki.
Map headerMapOf(Map songMap) => {
  for(final MapEntry e in songMap.entries)
    if(e.key != kSongPartsKey && e.key != kSongRefrenKey) e.key: e.value,
};
