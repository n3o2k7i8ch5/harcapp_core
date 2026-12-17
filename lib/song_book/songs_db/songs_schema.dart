// Bez Fluttera: schemat buduje też generator śpiewnika
// (`tool/published_songs.dart`).

import 'package:drift/drift.dart';

import 'songs_schema.drift.dart';

export 'songs_schema.drift.dart';

// Wspólny schemat piosenek: te same tabele w każdej bazie piosenek
// (śpiewnik — `PublishedSongsDb`, piosenki własne — `OwnSongsDb`). Kod Drift generowany modułowo (`build.yaml`):
// klasy tabel i wierszy powstają raz, tutaj, a nie osobno w każdej bazie —
// dlatego jeden kod zapisu, odczytu nagłówków i szukania (`song_rows.dart`,
// `song_headers.dart`, `song_search_index.dart`) działa na każdej bazie przez
// [SongTables].
//
// Pole piosenki leży w jednym miejscu: kolumna na pole w [Songs], części
// w [SongParts], osoby dodające w [SongContributors]. Pula wynika
// z przedrostka id (`SongPool.ofId`). To, co z piosenki wyliczone, leży
// osobno: w [SongIndex] i w indeksie szukania ([SongTables.searchTable]).
//
// Tabele NIE oddają piosenki bez strat — wystarczają śpiewnikowi, nie
// piosenkom własnym:
// - nie ma pierwowzoru (`SongContent.basedOnSongId`; śpiewnik go nie ma,
//   kolumna podbiłaby schemat bazy w apce),
// - adres osoby dodającej jest ujednolicony (`songRows`).
// Baza piosenek własnych (`OwnSongsDb`) bierze więc z tych tabel tylko
// nagłówki, indeks i szukanie, a pełną piosenkę czyta ze swojego źródła
// prawdy — kodu piosenki — nie z `PublishedSongsDb.readSong`/`readSongs` (`read_published_songs.dart`).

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

/// Co wyliczone z piosenki ([Songs] i jej części) — nie dane piosenki, tylko
/// indeks: kolejność w puli i „czy ma chwyty”. Wiersz na piosenkę.
@DataClassName('SongIndexRow')
class SongIndex extends Table{
  TextColumn get songId => text().references(Songs, #id, onDelete: KeyAction.cascade)();
  /// Miejsce w puli — kolejność śpiewnika (z tytułów).
  IntColumn get position => integer()();
  /// `SongText.hasChords` — liczone w Dart, ta sama reguła w apce i w bazie.
  BoolColumn get hasChords => boolean()();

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
  /// Adres w postaci `normalizedEmail` — ujednolicany przy wstawianiu
  /// (`songRows`). Osoby z rejestru szuka się po nim wprost (`searchSongs`).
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

/// Dostęp do tabel piosenek w dowolnej bazie, która je ma: baza wymienia te
/// tabele i widok w `tables`/`views`, a tę klasę w `daos`. Tabele szukane są
/// w bazie po nazwie, więc jeden kod czyta i szuka w każdej takiej bazie. Do
/// tego indeks szukania FTS5, którego Drift w Dart nie opisze.
@DriftAccessor(tables: [Songs, SongIndex, SongParts, SongContributors], views: [SongHeaders])
class SongTables extends DatabaseAccessor<GeneratedDatabase> with $SongTablesMixin{

  SongTables(super.attachedDatabase);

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
  // usuniętej piosenki sprząta wyzwalacz [_createSearchCleanup]. Działa przy
  // DELETE i przy INSERT OR REPLACE piosenki (z `recursive_triggers`, jak
  // kaskada) — nowe wiersze indeksu wstawia ten, kto wstawia piosenkę.
  // UPDATE (także upsert) indeksu nie rusza.
  static const String _createSearchTable =
      'CREATE VIRTUAL TABLE $searchTable USING fts5(words, song_id UNINDEXED, kind UNINDEXED,'
      " content='', contentless_delete=1, contentless_unindexed=1, tokenize='ascii')";

  /// Wyzwalacz: usunięta piosenka znika z [searchTable] ([_createSearchTable]).
  static const String _createSearchCleanup =
      'CREATE TRIGGER song_search_cleanup AFTER DELETE ON songs'
      ' BEGIN DELETE FROM $searchTable WHERE song_id = OLD.id; END';

  /// Po utworzeniu tabel (`Migrator.createAll`): indeks szukania i wyzwalacz,
  /// który go sprząta.
  Future<void> createSearchIndex() async {
    await customStatement(_createSearchTable);
    await customStatement(_createSearchCleanup);
  }

  /// Usuwa indeks szukania i wyzwalacz, który go sprząta — do przebudowy
  /// indeksu ([createSearchIndex]). FTS5 (SQLite 3.54) przy
  /// `contentless_unindexed=1` nie usuwa swojej tabeli z kolumnami bez
  /// indeksu (`…_content`), więc usuwana jest osobno.
  Future<void> dropSearchIndex() async {
    await customStatement('DROP TRIGGER IF EXISTS song_search_cleanup');
    await customStatement('DROP TABLE IF EXISTS $searchTable');
    await customStatement('DROP TABLE IF EXISTS ${searchTable}_content');
  }

  /// Pragmy, bez których schemat nie działa. SQLite domyślnie nie pilnuje
  /// kluczy obcych — bez tego kaskada i `REFERENCES` nic nie znaczą.
  /// `recursive_triggers`: INSERT OR REPLACE piosenki uruchamia wyzwalacz
  /// sprzątający indeks szukania tak, jak kaskadę. Pragmy działają na
  /// połączenie, więc przy każdym otwarciu bazy (`beforeOpen`).
  Future<void> applyPragmas() async {
    await customStatement('PRAGMA foreign_keys = ON');
    await customStatement('PRAGMA recursive_triggers = ON');
  }

}
