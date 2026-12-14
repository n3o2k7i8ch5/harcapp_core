import 'package:drift/drift.dart';

import '../song_pool.dart';

part 'song_db.g.dart';

/// Piosenki śpiewnika (oficjalne i niejawne). Plik bazy buduje generator
/// z YAML-i (`tool/published_songs.dart`); apka i strona tylko z niego czytają.
/// W pamięci apki są tylko nagłówki.
@DataClassName('SongRow')
class Songs extends Table{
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

/// Dane o pliku bazy: klucz → wartość (np. [SongDb.versionKey]).
@DataClassName('BookInfoRow')
class BookInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Songs, BookInfo])
class SongDb extends _$SongDb{

  /// Wersja śpiewnika w [BookInfo] — ta sama, co w pliku `.version` obok
  /// bazy w assetach.
  static const String versionKey = 'version';

  /// Wersja schematu. Wchodzi do wersji śpiewnika: po zmianie schematu apka
  /// podmienia plik bazy, nawet gdy piosenki się nie zmieniły.
  static const int schema = 1;

  SongDb(super.executor);

  @override
  int get schemaVersion => schema;

  Future<String?> readInfo(String key) async =>
      (await (select(bookInfo)..where((r) => r.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeInfo(String key, String value) =>
      into(bookInfo).insertOnConflictUpdate(BookInfoCompanion.insert(key: key, value: value));

}
