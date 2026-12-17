import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

/// Piosenka z pliku bazy śpiewnika: id i mapa piosenki (`Song.toMap`).
typedef PublishedSongEntry = ({String id, Map song});

/// Piosenki z pliku bazy śpiewnika (`assets/songs`), w kolejności śpiewnika
/// — tak, jak czyta je apka.
Future<List<Song>> publishedSongs() => PublishedSongsDbFile.read(PublishedSongsYaml.dbFile);

/// [publishedSongs] jako mapy piosenek — jak kody piosenek z apki.
Future<List<PublishedSongEntry>> publishedSongEntries() async => [
  for(final song in await publishedSongs()) (id: song.id, song: song.toMap()),
];

/// [publishedSongEntries] jako [SongRaw] — jak szkice po imporcie śpiewnika
/// do warsztatu.
Future<List<SongRaw>> publishedSongRaws() async => [
  for(final (:id, :song) in await publishedSongEntries()) SongRaw.fromApiRespMap(id, song),
];
