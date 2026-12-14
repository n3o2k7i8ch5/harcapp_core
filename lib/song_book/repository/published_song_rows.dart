import 'dart:convert';

import '../../comm_classes/text_utils.dart';
import '../song_core.dart';
import '../song_text.dart';
import '../source/published_songs_file.dart';
import 'song_db.dart';
import 'song_header.dart';

/// Wiersze bazy z pliku `.hrcpsng` śpiewnika ([publishedSongEntriesOf]).
/// Same dane — można je policzyć w osobnym wątku ([parse]) i wgrać do bazy
/// w jednej transakcji.
class PublishedSongRows{

  final List<SongsCompanion> songs;

  /// Id piosenek, których nie dało się odczytać.
  final List<String> errors;

  const PublishedSongRows(this.songs, this.errors);

  static PublishedSongRows parse(String hrcpsng){
    final List<SongsCompanion> songs = [];
    final List<String> errors = [];
    final Map<SongPool, int> positions = {};
    for(final (:pool, :id, :song) in publishedSongEntriesOf(hrcpsng)){
      try {
        final Map songMap = song as Map;
        final SongContent content = SongContent.fromSongMap(songMap);
        // Sprawdza, że to piosenka (np. ma tytuł) — tak samo jak spis po wgraniu.
        SongHeader.fromSongMap(id, pool, songMap, hasChords: content.hasChords);
        final int position = positions[pool] ?? 0;
        positions[pool] = position + 1;
        songs.add(SongsCompanion.insert(
          id: id,
          pool: pool,
          position: position,
          headerMap: jsonEncode(headerMapOf(songMap)),
          hasChords: content.hasChords,
          code: jsonEncode(songMap),
          searchText: searchableString(content.text),
        ));
      } on Object {
        errors.add(id);
      }
    }
    return PublishedSongRows(songs, errors);
  }

  /// Mapa piosenki bez części i refrenu — z niej [SongHeader.fromSongMap].
  static Map headerMapOf(Map songMap) => {
    for(final MapEntry e in songMap.entries)
      if(e.key != SongCore.PARAM_PARTS && e.key != SongCore.PARAM_REFREN) e.key: e.value,
  };

}
