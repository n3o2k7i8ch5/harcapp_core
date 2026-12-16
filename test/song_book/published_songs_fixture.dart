import 'package:harcapp_core/song_book/parse_song.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

/// Piosenka z pliku bazy śpiewnika: id i mapa piosenki (`songToMap`).
typedef PublishedSongEntry = ({String id, Map song});

/// Piosenki z pliku bazy śpiewnika (`assets/songs`), w kolejności śpiewnika
/// — tak, jak czyta je apka.
List<ParsedSong> publishedParsedSongs() => PublishedSongsDbFile.read(PublishedSongsYaml.dbFile);

/// [publishedParsedSongs] jako mapy piosenek — jak kody piosenek z apki.
List<PublishedSongEntry> publishedSongEntries() => [
  for(final song in publishedParsedSongs()) (id: song.header.id, song: songToMap(song)),
];

/// [publishedSongEntries] jako [SongRaw] — jak szkice po imporcie śpiewnika
/// do warsztatu.
List<SongRaw> publishedSongRaws() => [
  for(final (:id, :song) in publishedSongEntries()) SongRaw.fromApiRespMap(id, song),
];
