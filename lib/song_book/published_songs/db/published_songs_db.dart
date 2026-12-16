import 'package:drift/drift.dart';

part 'published_songs_db.g.dart';

/// Piosenki śpiewnika (oficjalne i ukryte). Plik bazy buduje generator
/// z YAML-i (`tool/published_songs.dart`); apka i strona tylko z niego czytają.
/// Każde pole piosenki leży w jednym miejscu: tu kolumna na pole, części
/// w [SongParts], osoby dodające w [SongContributors]. Mapę piosenki (kod do
/// edycji i udostępniania) składa z nich `songToMap`. Pula wynika z przedrostka
/// id (`SongPool.ofId`), „czy ma chwyty” — z [SongParts].
/// W pamięci apki są tylko nagłówki — z kolumn nagłówka, bez treści.
@DataClassName('SongRow')
class Songs extends Table{
  TextColumn get id => text()();
  /// Miejsce w puli — kolejność śpiewnika.
  IntColumn get position => integer()();

  TextColumn get title => text()();
  // Listy napisów (JSON).
  TextColumn get hidTitles => text()();
  TextColumn get authors => text()();
  TextColumn get composers => text()();
  TextColumn get performers => text()();
  TextColumn get tags => text()();
  /// Lista pochodzeń (JSON, `SongOrigin.toJsonMap`).
  TextColumn get origins => text()();
  /// Data jak w mapie piosenki (ISO 8601).
  TextColumn get releaseDate => text().nullable()();
  BoolColumn get showRelDateMonth => boolean()();
  BoolColumn get showRelDateDay => boolean()();
  TextColumn get ytVideoId => text().nullable()();

  // Kto dodał piosenkę i na jakich zasadach (`ContributorData`) — wszystkie
  // trzy albo żadna.
  TextColumn get contributorEmail => text().nullable()();
  /// ISO 8601.
  TextColumn get contributionDate => text().nullable()();
  TextColumn get contributionRulesVersion => text().nullable()();

  // Indeks do szukania (`SongSearchColumns`): nie dane piosenki, tylko to, co
  // generator z nich wylicza (`SongSearchFields`), wszystko po
  // `searchableString`. Szukanie w bazie daje dzięki temu to samo, co
  // `SongSearchFields.match` w pamięci.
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

/// Rodzaj wiersza [SongParts].
enum SongPartKind{
  /// Refren: raz na piosenkę, przed częściami.
  refren,
  /// Zwrotka.
  verse,
  /// Refren śpiewany w tym miejscu [SongParts.times] razy.
  refrenRepeat,
}

/// Refren i części piosenki tak, jak je zapisano (`SongBody`): wiersz na
/// refren, zwrotkę albo powtórzenie refrenu.
@DataClassName('SongPartRow')
class SongParts extends Table{
  TextColumn get songId => text().references(Songs, #id)();
  /// Kolejność w piosence.
  IntColumn get position => integer()();
  TextColumn get kind => textEnum<SongPartKind>()();
  // Refren i zwrotka; przy powtórzeniu refrenu `NULL`.
  TextColumn get partText => text().named('text').nullable()();
  TextColumn get chords => text().nullable()();
  BoolColumn get shift => boolean().nullable()();
  /// Tylko przy powtórzeniu refrenu.
  IntColumn get times => integer().nullable()();

  @override
  Set<Column> get primaryKey => {songId, position};

  // Wiersze leżą w kolejności klucza — bez osobnego indeksu na klucz.
  @override
  bool get withoutRowId => true;
}

/// Osoby dodające piosenkę (`ContributorRef`), w kolejności z piosenki.
@DataClassName('SongContributorRow')
class SongContributors extends Table{
  TextColumn get songId => text().references(Songs, #id)();
  IntColumn get position => integer()();
  TextColumn get emailRef => text().nullable()();
  TextColumn get userKeyRef => text().nullable()();
  // Osoba (`Person`) — `NULL` w [personName], gdy wpis jej nie ma.
  TextColumn get personName => text().nullable()();
  /// `RankHarc.apiParam`.
  TextColumn get personRankHarc => text().nullable()();
  /// `RankInstr.apiParam`.
  TextColumn get personRankInstr => text().nullable()();
  TextColumn get personDruzyna => text().nullable()();
  /// `Srodowisko.toJsonMap` (JSON).
  TextColumn get personSrodowisko => text().nullable()();
  TextColumn get personComment => text().nullable()();

  @override
  Set<Column> get primaryKey => {songId, position};

  @override
  bool get withoutRowId => true;
}

/// Dane o pliku bazy: klucz → wartość (np. wersja, [BundledDbFile.versionKey]).
@DataClassName('PublishedSongsDbInfoRow')
class PublishedSongsDbInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Songs, SongParts, SongContributors, PublishedSongsDbInfo])
class PublishedSongsDb extends _$PublishedSongsDb{

  /// Tabela z wersją śpiewnika ([BundledDbFile]) — tą samą, co w pliku
  /// `.version` obok bazy w assetach.
  static const String infoTable = 'published_songs_db_info';

  static const int schema = 6;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

}
