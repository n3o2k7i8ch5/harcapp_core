import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

/// Piosenki z pliku bazy śpiewnika (`assets/songs`), w kolejności śpiewnika.
List<PublishedSongEntry> publishedSongEntries() => PublishedSongsDbFile.read(PublishedSongsYaml.dbFile);

/// [publishedSongEntries] jako [SongRaw] — jak czyta je piosenkomat i strona.
List<SongRaw> publishedSongRaws() => [
  for(final (:pool, :id, :song) in publishedSongEntries()) SongRaw.fromApiRespMap(id, song),
];
