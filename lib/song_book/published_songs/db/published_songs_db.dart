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
/// tylko indeks: kolejność śpiewnika, „czy ma chwyty” i adresy osób
/// dodających. Wiersz na piosenkę.
@DataClassName('SongIndexRow')
class SongIndex extends Table{
  TextColumn get songId => text().references(Songs, #id, onDelete: KeyAction.cascade)();
  /// Miejsce w puli — kolejność śpiewnika (z tytułów).
  IntColumn get position => integer()();
  /// `SongText.hasChords` — liczone w Dart, ta sama reguła w apce i w bazie.
  BoolColumn get hasChords => boolean()();
  /// Adresy osób dodających (`SongSearchColumns.emailsColumn`), każdy między
  /// `\n` (puste, gdy brak). Osoby z rejestru szuka się po adresach — imion
  /// z rejestru w bazie nie ma — i tylko całym adresem, więc poza FTS5.
  TextColumn get contribEmails => text()();

  @override
  Set<Column> get primaryKey => {songId};

  @override
  bool get withoutRowId => true;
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
    // tylko liczbę razy (co najmniej raz), refren i zwrotka — tylko tekst,
    // chwyty i przesunięcie. NULL w CHECK przechodzi, więc nigdzie go nie
    // ma: nieznany rodzaj — `ELSE 0`, brak liczby razy — `IS NOT NULL`.
    "CHECK (CASE kind"
    " WHEN 'refrenRepeat' THEN times IS NOT NULL AND times >= 1 AND text IS NULL AND chords IS NULL AND shift IS NULL"
    " WHEN 'refren' THEN times IS NULL AND text IS NOT NULL AND chords IS NOT NULL AND shift IS NOT NULL"
    " WHEN 'verse' THEN times IS NULL AND text IS NOT NULL AND chords IS NOT NULL AND shift IS NOT NULL"
    ' ELSE 0 END)',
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
  /// piosenki (tytuł, tytuł ukryty, twórca…) — `words` po `searchableWords`,
  /// do tego id piosenki i kod rodzaju pola. Wiersze i zapytanie:
  /// `song_search_index.dart`.
  static const String searchTable = 'song_search';

  // Drift nie opisze tabeli FTS5 w Dart, więc SQL wprost.
  // - Bez kopii tekstu (`content=''`): tekst leży już w `songs`
  //   i `song_parts`.
  // - `song_id` i `kind` bez indeksu, ale zapisane
  //   (`contentless_unindexed=1`, SQLite ≥ 3.48) — trafienie od razu mówi,
  //   która piosenka i jakie pole.
  // - `contentless_delete=1`: wiersze da się usuwać — po `song_id`.
  // - Tokenizer `ascii`: tekst już ujednolicony w Dart, a ten dzieli tylko
  //   na znakach ASCII spoza liter i cyfr — słowa w bazie to te same, co
  //   w `SongSearchFields.match`.
  //
  // Kaskada kluczy obcych do tabeli wirtualnej nie sięga, więc wiersze
  // usuniętej piosenki sprząta wyzwalacz [createSearchCleanup]. Działa przy
  // DELETE i przy INSERT OR REPLACE piosenki (z `recursive_triggers`, jak
  // kaskada) — nowe wiersze indeksu wstawia ten, kto wstawia piosenkę.
  // UPDATE (także upsert) indeksu nie rusza.
  static const String createSearchTable =
      'CREATE VIRTUAL TABLE $searchTable USING fts5(words, song_id UNINDEXED, kind UNINDEXED,'
      " content='', contentless_delete=1, contentless_unindexed=1, tokenize='ascii')";

  /// Wyzwalacz: usunięta piosenka znika z [searchTable] ([createSearchTable]).
  static const String createSearchCleanup =
      'CREATE TRIGGER song_search_cleanup AFTER DELETE ON songs'
      ' BEGIN DELETE FROM $searchTable WHERE song_id = OLD.id; END';

  static const int schema = 9;

  PublishedSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(createSearchTable);
      await customStatement(createSearchCleanup);
    },
    // SQLite domyślnie nie pilnuje kluczy obcych — bez tego kaskada i
    // `REFERENCES` nic nie znaczą. `recursive_triggers`: INSERT OR REPLACE
    // piosenki uruchamia wyzwalacz [createSearchCleanup] tak, jak kaskadę.
    // Pragmy działają na połączenie, więc przy każdym otwarciu (w apce, na
    // stronie i w generatorze).
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA recursive_triggers = ON');
    },
  );

}
