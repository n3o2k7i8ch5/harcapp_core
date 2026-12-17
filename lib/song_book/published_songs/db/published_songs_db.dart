import 'package:drift/drift.dart';

import '../../songs_db/songs_schema.dart';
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

}
