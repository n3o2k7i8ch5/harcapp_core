import 'package:drift/drift.dart';

import '../../song_pool.dart';

part 'published_songs_db.g.dart';

/// Piosenki śpiewnika (oficjalne i ukryte). Plik bazy buduje generator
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
  /// Części i refren piosenki, spakowany JSON (`encodeSongBody`). Z nagłówkiem
  /// daje całą mapę piosenki (`songMapOf`).
  BlobColumn get body => blob()();
  /// Słowa piosenki po `searchableString` — do szukania po tekście.
  TextColumn get searchText => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Dane o pliku bazy: klucz → wartość (np. [PublishedSongsDb.versionKey]).
@DataClassName('PublishedSongsDbInfoRow')
class PublishedSongsDbInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Songs, PublishedSongsDbInfo])
class PublishedSongsDb extends _$PublishedSongsDb{

  /// Wersja śpiewnika w [PublishedSongsDbInfo] — ta sama, co w pliku `.version` obok
  /// bazy w assetach.
  static const String versionKey = 'version';

  /// Wersja schematu. Wchodzi do wersji śpiewnika: po zmianie schematu apka
  /// podmienia plik bazy, nawet gdy piosenki się nie zmieniły.
  static const int schema = 3;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

  Future<String?> readInfo(String key) async =>
      (await (select(publishedSongsDbInfo)..where((r) => r.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeInfo(String key, String value) =>
      into(publishedSongsDbInfo).insertOnConflictUpdate(PublishedSongsDbInfoCompanion.insert(key: key, value: value));

}
