import 'package:drift/drift.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../../song.dart';
import '../../song_search_fields.dart';
import '../../songs_db/song_headers.dart';
import '../../songs_db/song_search_index.dart';
import '../../songs_db/songs_schema.dart';
import 'read_published_songs.dart';
import 'published_songs_db.drift.dart';

export '../../songs_db/songs_schema.dart';

/// Dane o pliku bazy: klucz → wartość (np. wersja, [BundledDbFile.versionKey]).
@DataClassName('PublishedSongsDbInfoRow')
class PublishedSongsDbInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Piosenki śpiewnika (oficjalne i ukryte) na wspólnym schemacie piosenek
/// ([SongTables]). Plik bazy buduje generator z YAML-i
/// (`tool/published_songs.dart`); apka i strona tylko z niego czytają.
@DriftDatabase(
  tables: [Songs, SongIndex, SongParts, SongContributors, PublishedSongsDbInfo],
  views: [SongHeaders],
  daos: [SongTables],
)
class PublishedSongsDb extends $PublishedSongsDb{

  /// Tabela z wersją śpiewnika ([BundledDbFile]) — tą samą, co w pliku
  /// `.version` obok bazy w assetach.
  static const String infoTable = 'published_songs_db_info';

  static const int schema = 10;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await songTables.createSearchIndex();
    },
    // W apce, na stronie i w generatorze.
    beforeOpen: (details) => songTables.applyPragmas(),
  );

  /// Nagłówki wszystkich piosenek w kolejności śpiewnika ([readSongHeaders]).
  Future<({List<SongHeader> headers, List<String> errors})> readHeaders() => readSongHeaders(songTables);

  /// Piosenka [id] cała, z tabel ([readPublishedSong]); `null`, gdy jej nie ma.
  Future<Song?> readSong(String id) => readPublishedSong(songTables, id);

  /// Piosenki z puli [pool] całe, z tabel ([readPublishedSongs]).
  Future<List<Song>> readSongs(SongPool pool) => readPublishedSongs(songTables, pool);

  /// Osoby dodające piosenki z puli [pool] ([readPublishedContributorRefs]).
  Future<Map<String, List<ContributorRef>>> readContributorRefs(SongPool pool) =>
      readPublishedContributorRefs(songTables, pool);

  /// Szukanie w indeksie piosenek z [pools] ([searchSongs]).
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) =>
      searchSongs(songTables, phrase, pools: pools);

}
