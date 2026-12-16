import 'package:drift/drift.dart';

import '../../song_pool.dart';

part 'published_songs_db.g.dart';

/// Piosenki śpiewnika (oficjalne i ukryte). Plik bazy buduje generator
/// z YAML-i (`tool/published_songs.dart`); apka i strona tylko z niego czytają.
/// W pamięci apki są tylko nagłówki — z kolumn nagłówka, bez parsowania mapy.
@DataClassName('SongRow')
class Songs extends Table{
  TextColumn get id => text()();
  TextColumn get pool => textEnum<SongPool>()();
  /// Miejsce w puli — kolejność śpiewnika.
  IntColumn get position => integer()();

  // Nagłówek (`publishedSongHeaderOf`).
  TextColumn get title => text()();
  /// Lista napisów (JSON).
  TextColumn get performers => text()();
  /// Lista napisów (JSON).
  TextColumn get tags => text()();
  TextColumn get ytVideoId => text().nullable()();
  BoolColumn get hasChords => boolean()();

  /// Mapa piosenki bez części i refrenu (JSON) — z nią i [body] cała mapa.
  TextColumn get metaMap => text()();
  /// Części i refren piosenki, spakowany JSON (`encodeSongBody`). Z [metaMap]
  /// daje całą mapę piosenki (`songMapOf`).
  BlobColumn get body => blob()();

  // Do szukania (`SongSearchColumns`), wszystko po `searchableString`.
  /// Tytuł i tytuły ukryte, każdy poprzedzony `\n`.
  TextColumn get searchTitles => text()();
  /// Autorzy, kompozytorzy, wykonawcy — rozdzielone `\n`.
  TextColumn get searchCreators => text()();
  /// Nazwy z pochodzenia — rozdzielone `\n`.
  TextColumn get searchOrigins => text()();
  /// Słowa piosenki.
  TextColumn get searchText => text()();
  /// Imiona osób dodających zapisane w piosence — rozdzielone `\n`.
  TextColumn get searchContributors => text()();
  /// Adresy osób dodających, każdy między `\n` (puste, gdy brak). Osoby
  /// z rejestru szuka się po adresach — imion z rejestru w bazie nie ma.
  TextColumn get contribEmails => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Dane o pliku bazy: klucz → wartość (np. wersja, [BundledDbFile.versionKey]).
@DataClassName('PublishedSongsDbInfoRow')
class PublishedSongsDbInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Songs, PublishedSongsDbInfo])
class PublishedSongsDb extends _$PublishedSongsDb{

  /// Tabela z wersją śpiewnika ([BundledDbFile]) — tą samą, co w pliku
  /// `.version` obok bazy w assetach.
  static const String infoTable = 'published_songs_db_info';

  static const int schema = 5;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

}
