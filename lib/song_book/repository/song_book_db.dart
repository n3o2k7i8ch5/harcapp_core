import 'package:drift/drift.dart';

import '../song_pool.dart';

part 'song_book_db.g.dart';

/// Piosenki śpiewnika (oficjalne i niejawne), wgrane z pliku generowanego
/// z YAML-i. Treść nie siedzi w pamięci — w pamięci są tylko nagłówki.
@DataClassName('BookSongRow')
class BookSongs extends Table{
  TextColumn get id => text()();
  TextColumn get pool => textEnum<SongPool>()();
  /// Miejsce w puli — kolejność śpiewnika.
  IntColumn get position => integer()();
  /// Mapa piosenki bez części i refrenu (JSON) — z niej nagłówek.
  TextColumn get headerMap => text()();
  BoolColumn get hasChords => boolean()();
  /// Cała mapa piosenki (JSON), jak w `.hrcpsng`.
  TextColumn get code => text()();
  /// Słowa piosenki po `searchableString` — do szukania po tekście.
  TextColumn get searchText => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Stan wgrania śpiewnika: jego wersja i piosenki, których nie dało się
/// wgrać.
@DataClassName('ImportStateRow')
class ImportState extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [BookSongs, ImportState])
class SongBookDb extends _$SongBookDb{

  SongBookDb(super.executor);

  @override
  int get schemaVersion => 1;

  Future<String?> readImportState(String key) async =>
      (await (select(importState)..where((r) => r.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeImportState(String key, String value) =>
      into(importState).insertOnConflictUpdate(ImportStateCompanion.insert(key: key, value: value));

}
