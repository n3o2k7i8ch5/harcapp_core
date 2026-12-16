import 'package:drift/drift.dart';

part 'published_songs_db.g.dart';

/// Piosenki śpiewnika (oficjalne i ukryte). Plik bazy buduje generator
/// z YAML-i (`tool/published_songs.dart`); apka i strona tylko z niego czytają.
/// Każde pole piosenki leży w jednym miejscu: tu kolumna na pole, części
/// w [SongParts], osoby dodające w [SongContributors]. Mapę piosenki (kod do
/// edycji i udostępniania) składa z nich `songToMap`. Pula wynika z przedrostka
/// id (`SongPool.ofId`). To, co generator z piosenki wylicza, leży osobno
/// w [SongIndex] — tu są tylko dane źródłowe.
@DataClassName('SongRow')
class Songs extends Table{
  TextColumn get id => text()();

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

  // Kto dodał piosenkę i na jakich zasadach (`ContributorData`).
  TextColumn get contributorEmail => text().nullable()();
  /// ISO 8601.
  TextColumn get contributionDate => text().nullable()();
  TextColumn get contributionRulesVersion => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    // `ContributorData`: wszystkie trzy albo żadne.
    'CHECK ((contributor_email IS NULL) = (contribution_date IS NULL)'
    ' AND (contributor_email IS NULL) = (contribution_rules_version IS NULL))',
  ];
}

/// Co generator wylicza z piosenki ([Songs] i jej części) — nie dane piosenki,
/// tylko indeks: kolejność śpiewnika, „czy ma chwyty”, klucz wierszy
/// [PublishedSongsDb.searchTable] i adresy osób dodających. Wiersz na piosenkę.
@DataClassName('SongIndexRow')
class SongIndex extends Table{
  /// Liczbowy klucz piosenki: z niego rowid jej wierszy w
  /// [PublishedSongsDb.searchTable] (`songSearchRowId`). Własny rowid tabeli
  /// (INTEGER PRIMARY KEY) — VACUUM w generatorze nie przenumeruje go jak
  /// ukrytego rowid.
  IntColumn get songKey => integer()();
  TextColumn get songId => text().unique().references(Songs, #id, onDelete: KeyAction.cascade)();
  /// Miejsce w puli — kolejność śpiewnika (z tytułów).
  IntColumn get position => integer()();
  /// `SongText.hasChords` — liczone w Dart, ta sama reguła w apce i w bazie.
  BoolColumn get hasChords => boolean()();
  /// Adresy osób dodających (`SongSearchColumns.emailsColumn`), każdy między
  /// `\n` (puste, gdy brak). Osoby z rejestru szuka się po adresach — imion
  /// z rejestru w bazie nie ma — i tylko całym adresem, więc poza FTS5.
  TextColumn get contribEmails => text()();

  @override
  Set<Column> get primaryKey => {songKey};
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
  TextColumn get songId => text().references(Songs, #id, onDelete: KeyAction.cascade)();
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

  @override
  List<String> get customConstraints => [
    // Kolumny zgodne z rodzajem (`SongPartKind`): powtórzenie refrenu ma
    // tylko liczbę razy, refren i zwrotka — tylko tekst, chwyty i przesunięcie.
    "CHECK (CASE kind"
    " WHEN 'refrenRepeat' THEN times IS NOT NULL AND text IS NULL AND chords IS NULL AND shift IS NULL"
    " WHEN 'refren' THEN times IS NULL AND text IS NOT NULL AND chords IS NOT NULL AND shift IS NOT NULL"
    " WHEN 'verse' THEN times IS NULL AND text IS NOT NULL AND chords IS NOT NULL AND shift IS NOT NULL"
    ' END)',
  ];
}

/// Osoby dodające piosenkę (`ContributorRef`), w kolejności z piosenki.
@DataClassName('SongContributorRow')
class SongContributors extends Table{
  TextColumn get songId => text().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get emailRef => text().nullable()();
  TextColumn get userKeyRef => text().nullable()();
  /// Osoba (`Person.toApiJsonMap`, JSON) tak, jak w mapie piosenki — migawka,
  /// po której nic się nie filtruje. `NULL`, gdy wpis jej nie ma.
  TextColumn get person => text().nullable()();

  @override
  Set<Column> get primaryKey => {songId, position};

  @override
  bool get withoutRowId => true;
}

/// Nagłówek piosenki do spisu (`SongHeader`): kolumny nagłówka z [Songs],
/// „czy ma chwyty” i kolejność z [SongIndex] — bez treści. Widok, bo Drift
/// czyta go jak tabelę, jednym wierszem; złączenie czytane kolumna po kolumnie
/// (`TypedResult.read`) wczytywało spis 3× dłużej.
@DataClassName('SongHeaderRow')
abstract class SongHeaders extends View{
  Songs get songs;
  SongIndex get songIndex;

  @override
  Query as() => select([
    songs.id, songs.title, songs.performers, songs.tags, songs.ytVideoId,
    songIndex.hasChords, songIndex.position,
  ]).from(songs).join([innerJoin(songIndex, songIndex.songId.equalsExp(songs.id))]);
}

/// Dane o pliku bazy: klucz → wartość (np. wersja, [BundledDbFile.versionKey]).
@DataClassName('PublishedSongsDbInfoRow')
class PublishedSongsDbInfo extends Table{
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Songs, SongIndex, SongParts, SongContributors, PublishedSongsDbInfo], views: [SongHeaders])
class PublishedSongsDb extends _$PublishedSongsDb{

  /// Tabela z wersją śpiewnika ([BundledDbFile]) — tą samą, co w pliku
  /// `.version` obok bazy w assetach.
  static const String infoTable = 'published_songs_db_info';

  /// Indeks pełnotekstowy (FTS5) do szukania: wiersz na wartość pola
  /// piosenki (tytuł, tytuł ukryty, twórca…), słowa po `searchableWords`.
  /// Rowid niesie piosenkę i rodzaj pola (`songSearchRowId`), zapytanie
  /// jest w `searchPublishedSongs`.
  static const String searchTable = 'song_search';

  // Drift nie opisze tabeli FTS5 w Dart, więc SQL wprost.
  // - Bez kopii tekstu (`content=''`): tekst leży już w `songs`
  //   i `song_parts`.
  // - `contentless_delete=1`: wiersze da się usuwać i podmieniać — własne
  //   piosenki (ten sam schemat) zmieniają się w apce.
  // - Tokenizer `ascii`: tekst już ujednolicony w Dart, a ten dzieli tylko
  //   na znakach ASCII spoza liter i cyfr — słowa w bazie to te same, co
  //   w `SongSearchFields.match`.
  static const String createSearchTable =
      "CREATE VIRTUAL TABLE $searchTable USING fts5(words, content='', contentless_delete=1, tokenize='ascii')";

  static const int schema = 8;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(createSearchTable);
    },
    // SQLite domyślnie nie pilnuje kluczy obcych — bez tego kaskada i
    // `REFERENCES` nic nie znaczą. Pragma działa na połączenie, więc przy
    // każdym otwarciu (w apce, na stronie i w generatorze).
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );

}
