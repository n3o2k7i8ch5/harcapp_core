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
  /// Metadane: mapa piosenki bez części i refrenu (JSON) — z nich nagłówek.
  TextColumn get meta => text()();
  BoolColumn get hasChords => boolean()();
  /// Cała mapa piosenki (JSON), jak w `.hrcpsng`.
  TextColumn get code => text()();
  /// Słowa piosenki po `searchableString` — do szukania po tekście.
  TextColumn get searchText => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Stan bazy: wersja wgranego śpiewnika i piosenki, których nie dało się
/// wgrać.
@DataClassName('BookInfoRow')
class BookInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [BookSongs, BookInfo])
class SongBookDb extends _$SongBookDb{

  SongBookDb(super.executor);

  @override
  int get schemaVersion => 1;

  Future<String?> info(String key) async =>
      (await (select(bookInfo)..where((r) => r.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setInfo(String key, String value) =>
      into(bookInfo).insertOnConflictUpdate(BookInfoCompanion.insert(key: key, value: value));

}
