import 'package:drift/drift.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../../song.dart';
import '../../song_search_fields.dart';
import '../../db/song_headers.dart';
import '../../db/song_rows.dart';
import '../../db/song_search_index.dart';
import '../../db/songs_schema.dart';
import 'song_formats.dart';
import 'song_from_rows.dart';
import 'song_pool_filter.dart';
import 'published_songs_db.drift.dart';

export '../../db/songs_schema.dart';
export 'song_formats.dart';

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
  tables: [Songs, SongIndex, SongParts, SongContributors, SongFormats, PublishedSongsDbInfo],
  views: [SongHeaders],
  daos: [SongTables],
)
class PublishedSongsDb extends $PublishedSongsDb{

  /// Tabela z wersją śpiewnika ([BundledDbFile]) — tą samą, co w pliku
  /// `.version` obok bazy w assetach.
  static const String infoTable = 'published_songs_db_info';

  /// 11: format zapisu piosenki ([SongFormats]).
  static const int schema = 11;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await songTables.createSearchIndex();
    },
    // Pragmy przy każdym otwarciu, w każdym środowisku (apka, strona, generator).
    beforeOpen: (details) => songTables.applyPragmas(),
  );

  /// Nagłówki wszystkich piosenek w kolejności śpiewnika ([readSongHeaders]).
  Future<({List<SongHeader> headers, List<String> errors})> readHeaders() => readSongHeaders(songTables);

  /// Piosenka [id] z tabel; `null`, gdy jej nie ma.
  Future<Song?> readSong(String id) async =>
      (await _readSongsWhere((songId) => songId.equals(id))).firstOrNull;

  /// Piosenki puli [pool] w kolejności [SongIndex.position], składane
  /// z kolumn i części. Zepsuta piosenka — [FormatException] z jej id. Dla
  /// śpiewnika to cała piosenka (zob. `songs_schema.dart` o stratach).
  Future<List<Song>> readSongs(SongPool pool) => _readSongsWhere((id) => songInPool(id, pool));

  /// Piosenki, których id spełnia [where], w kolejności śpiewnika. Części,
  /// osoby i formaty czytane po tym samym warunku na swoim `song_id` — po
  /// kluczu, bez złączenia.
  Future<List<Song>> _readSongsWhere(Expression<bool> Function(Expression<String> id) where) async {
    final $SongsTable table = songTables.songs;
    final $SongIndexTable index = songTables.songIndex;
    final List<SongRow> songs = [
      for(final row in await (select(table).join([
        innerJoin(index, index.songId.equalsExp(table.id), useColumns: false),
      ])
        ..where(where(table.id))
        ..orderBy([OrderingTerm.asc(index.position)])
      ).get())
        row.readTable(table),
    ];
    final List<SongPartRow> parts = await (select(songTables.songParts)
      ..where((p) => where(p.songId))
      ..orderBy([(p) => OrderingTerm.asc(p.songId), (p) => OrderingTerm.asc(p.position)])
    ).get();
    final List<SongContributorRow> contributors = await (select(songTables.songContributors)
      ..where((c) => where(c.songId))
      ..orderBy([(c) => OrderingTerm.asc(c.songId), (c) => OrderingTerm.asc(c.position)])
    ).get();
    final List<SongFormatRow> formats = await (select(songFormats)
      ..where((f) => where(f.songId))
    ).get();
    return songsFromRows(songs, parts, contributors, formats);
  }

  /// Osoby dodające piosenki z puli [pool], w kolejności [SongIndex.position]:
  /// id → osoby. Tylko piosenki, które je mają.
  Future<Map<String, List<ContributorRef>>> readContributorRefs(SongPool pool) async {
    final $SongContributorsTable contributors = songTables.songContributors;
    final $SongIndexTable index = songTables.songIndex;
    final List<TypedResult> rows = await (select(contributors).join([
      innerJoin(index, index.songId.equalsExp(contributors.songId), useColumns: false),
    ])
      ..where(songInPool(contributors.songId, pool))
      ..orderBy([OrderingTerm.asc(index.position), OrderingTerm.asc(contributors.position)])
    ).get();
    return contributorRefsFromRows([for(final row in rows) row.readTable(contributors)]);
  }

  /// Szukanie w indeksie piosenek z [pools] ([searchSongIndex]).
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) =>
      searchSongIndex(songTables, phrase, pools: pools);

}

/// Wstawia do bazy [db] w [batch] piosenki [songs], każdą z jej miejscem
/// w spisie puli (`SongIndex.position`): wiersze wspólnego schematu
/// ([insertSongRows]) i format ([songFormatRow]) — bez niego piosenki nie da
/// się odczytać.
void insertPublishedSongs(Batch batch, PublishedSongsDb db, Iterable<(Song, int)> songs){
  insertSongRows(batch, db.songTables, [for(final (song, position) in songs) songRows(song, position: position)]);
  batch.insertAll(db.songFormats, [for(final (song, _) in songs) songFormatRow(song)]);
}
