import 'package:harcapp_core/song_book/legacy_song_map.dart';
import 'package:harcapp_core/song_book/parse_song.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

/// Piosenki z pliku bazy śpiewnika (`assets/songs`), w kolejności śpiewnika.
List<PublishedSongEntry> publishedSongEntries() => PublishedSongsDbFile.read(PublishedSongsYaml.dbFile);

/// [publishedSongEntries] jako pary z parsera — tak śpiewnik do porównań
/// trzymają piosenkomat i strona.
List<ParsedSong> publishedParsedSongs() => [
  for(final (:pool, :id, :song) in publishedSongEntries()) parseSong(id, pool, upgradeLegacySongMap(song)),
];

/// [publishedSongEntries] jako [SongRaw] — jak szkice po imporcie śpiewnika
/// do warsztatu.
List<SongRaw> publishedSongRaws() => [
  for(final (:id, :song, pool: _) in publishedSongEntries()) SongRaw.fromApiRespMap(id, song),
];
