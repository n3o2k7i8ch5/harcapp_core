import 'package:drift/drift.dart';

import '../../song.dart';
import '../../song_search_fields.dart';
import '../../songs_db/song_headers.dart';
import '../../songs_db/song_search_index.dart';
import '../../songs_db/song_rows.dart';
import '../../songs_db/songs_schema.dart';
import '../own_song_code.dart';
import 'own_songs_db.drift.dart';

export '../../songs_db/songs_schema.dart';

/// Kody piosenek własnych — źródło prawdy bazy [OwnSongsDb]. Kod to mapa
/// piosenki w JSON (format wymiany, `own_song_code.dart`); wiersz na
/// piosenkę, także na taką, której kodu nie da się odczytać.
@DataClassName('OwnSongCodeRow')
class OwnSongCodes extends Table{
  TextColumn get id => text()();
  TextColumn get code => text()();
  /// Kodu nie da się odczytać ([ownSongFromCode]): piosenki nie ma
  /// w tabelach piosenek, ale kod zostaje — może go odczytać nowsza apka.
  BoolColumn get broken => boolean()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Piosenki własne użytkownika w osobnym pliku na telefonie — plik
/// śpiewnika podmienia każda aktualizacja apki.
///
/// Źródłem prawdy są kody piosenek ([OwnSongCodes]). Tabele wspólnego
/// schematu piosenek ([SongTables]) i indeks szukania to tylko indeks
/// z kodów: daje spis, nagłówki i szukanie tym samym kodem, co w bazie
/// śpiewnika. Pełną piosenkę czyta się z kodu — tabele piosenek oddają ją
/// ze stratą (`songs_schema.dart`).
///
/// Indeks pisze wyłącznie [writeCodes], [addMissingCodes] i [deleteCode]:
/// kod i indeks zmieniają się w jednej transakcji, a piosenka w indeksie
/// jest zawsze usuwana i wstawiana od nowa — indeksu szukania nie poprawia
/// UPDATE (`SongTables`).
@DriftDatabase(
  tables: [Songs, SongIndex, SongParts, SongContributors, OwnSongCodes],
  views: [SongHeaders],
  daos: [SongTables],
)
class OwnSongsDb extends $OwnSongsDb{

  /// Wersja schematu. Podbić przy każdej zmianie wspólnego schematu
  /// piosenek (`songs_schema.dart`) albo tego, co z piosenki liczy indeks
  /// (`songRows`, `songSearchRows`): nowa wersja przebudowuje indeks
  /// z kodów ([_rebuildIndex]). Kodów nic nie migruje — ich format zmienia
  /// tylko kodek piosenki (`Song.fromMap`). Zmiana samej tabeli kodów
  /// wymagałaby osobnego kroku w [migration].
  static const int schema = 1;

  OwnSongsDb(super.executor);

  @override
  int get schemaVersion => schema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await songTables.createSearchIndex();
    },
    onUpgrade: (m, from, to) => _rebuildIndex(m),
    beforeOpen: (details) => songTables.applyPragmas(),
  );

  /// Kod piosenki [id], którą da się odczytać; `null`, gdy jej nie ma albo
  /// jej kod jest zepsuty.
  Future<String?> code(String id) async => (await (select(ownSongCodes)
    ..where((c) => c.id.equals(id) & c.broken.not())
  ).getSingleOrNull())?.code;

  /// Kody wszystkich piosenek, które da się odczytać: id → kod.
  Future<Map<String, String>> codes() async => {
    for(final row in await (select(ownSongCodes)..where((c) => c.broken.not())).get())
      row.id: row.code,
  };

  /// Id piosenek, których kodu nie da się odczytać ([OwnSongCodes.broken]).
  Future<List<String>> brokenIds() async => [
    for(final row in await (select(ownSongCodes)..where((c) => c.broken)).get()) row.id,
  ];

  /// Nagłówki z indeksu, w kolejności indeksu ([readSongHeaders]).
  /// Pełnej piosenki z tabel nie ma celowo — oddają ją ze stratą, czyta się
  /// ją z kodu ([code]).
  Future<({List<SongHeader> headers, List<String> errors})> readHeaders() => readSongHeaders(songTables);

  /// Szukanie w indeksie piosenek z [pools] ([searchSongs]).
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) =>
      searchSongs(songTables, phrase, pools: pools);

  /// Zapisuje [codes] (id → kod) — nowe i zmienione piosenki — w jednej
  /// transakcji: wszystkie albo żaden. Kod, którego nie da się odczytać,
  /// też jest zapisany, z [OwnSongCodes.broken].
  Future<void> writeCodes(Map<String, String> codes) => batch((b) => _replace(b, codes));

  /// [writeCodes] tylko dla id, których w bazie jeszcze nie ma — kod
  /// w bazie wygrywa. Zwraca id dopisanych.
  Future<Set<String>> addMissingCodes(Map<String, String> codes) async {
    if(codes.isEmpty) return const {};
    return transaction(() async {
      // Wszystkie id, a nie `IN (…)` z id [codes]: bez limitu parametrów
      // zapytania, a przy przenoszeniu całego pliku i tak to prawie wszystko.
      final Set<String> existing = {
        for(final row in await (selectOnly(ownSongCodes)..addColumns([ownSongCodes.id])).get())
          row.read(ownSongCodes.id)!,
      };
      final Map<String, String> missing = {...codes}..removeWhere((id, _) => existing.contains(id));
      await batch((b) => _replace(b, missing));
      return missing.keys.toSet();
    });
  }

  /// Usuwa piosenkę [id] — kod i indeks. `false`, gdy jej nie było.
  Future<bool> deleteCode(String id) => transaction(() async {
    await (delete(songTables.songs)..where((s) => s.id.equals(id))).go();
    return await (delete(ownSongCodes)..where((c) => c.id.equals(id))).go() > 0;
  });

  /// Jedyny zapis kodów i indeksu. Piosenkę w indeksie najpierw usuwa —
  /// kaskada kluczy obcych i wyzwalacz czyszczą jej części, osoby, indeks
  /// i wiersze szukania — potem wstawia od nowa.
  void _replace(Batch batch, Map<String, String> codes){
    if(codes.isEmpty) return;
    final Map<String, Song?> songs = {
      for(final MapEntry(key: id, value: code) in codes.entries) id: _songOrNull(id, code),
    };
    batch.deleteWhere(songTables.songs, (s) => s.id.isIn(codes.keys));
    batch.insertAll(ownSongCodes, [
      for(final MapEntry(key: id, value: code) in codes.entries)
        OwnSongCodesCompanion.insert(id: id, code: code, broken: songs[id] == null),
    ], mode: InsertMode.insertOrReplace);
    // Kolejność własnych liczy się przy odczycie (alfabetycznie), nie w bazie.
    insertSongRows(batch, songTables, [
      for(final song in songs.values.nonNulls) songRows(song, position: 0),
    ]);
  }

  static Song? _songOrNull(String id, String code){
    try {
      return ownSongFromCode(id, code);
    } on Object {
      return null;
    }
  }

  /// Indeks od nowa z kodów: wszystko poza tabelą kodów — tabele piosenek,
  /// widoki, wyzwalacze, indeks szukania, także te, których nowy schemat już
  /// nie ma — usunięte i założone w nowym schemacie; kody przeczytane jeszcze
  /// raz, także zepsute, bo nowa apka mogła nauczyć się je czytać.
  Future<void> _rebuildIndex(Migrator m) => transaction(() async {
    await songTables.dropSearchIndex();
    await _dropAllBut(ownSongCodes.actualTableName);
    for(final entity in allSchemaEntities)
      if(entity != ownSongCodes) await m.create(entity);
    await songTables.createSearchIndex();

    final Map<String, String> codes = {
      for(final row in await select(ownSongCodes).get()) row.id: row.code,
    };
    await batch((b) => _replace(b, codes));
  });

  /// Usuwa z bazy wszystko poza tabelą [keep] (z jej indeksami
  /// i wyzwalaczami) i obiektami wewnętrznymi SQLite — z listy
  /// w `sqlite_master`, nie ze schematu, więc znika też to, co zostało po
  /// starszym schemacie. Najpierw wyzwalacze i widoki, potem tabele
  /// wirtualne (z nimi ich tabele wewnętrzne), na koniec zwykłe tabele —
  /// od ostatnio założonej, więc tabela z kluczem obcym przed tą, do której
  /// on prowadzi.
  Future<void> _dropAllBut(String keep) async {
    Future<List<(String, String)>> objects() async => [
      for(final row in await customSelect(
        "SELECT CASE WHEN type = 'table' AND sql LIKE 'CREATE VIRTUAL%' THEN 'virtual' ELSE type END AS kind, name"
        " FROM sqlite_master WHERE type IN ('trigger', 'view', 'table')"
        " AND name NOT GLOB 'sqlite_*' AND name != ?1 AND tbl_name != ?1 ORDER BY rowid DESC",
        variables: [Variable.withString(keep)],
      ).get())
        (row.read<String>('kind'), row.read<String>('name')),
    ];
    for(final (kind, statement) in const [('trigger', 'TRIGGER'), ('view', 'VIEW'), ('virtual', 'TABLE'), ('table', 'TABLE')])
      for(final (k, name) in await objects())
        if(k == kind) await customStatement('DROP $statement IF EXISTS "${name.replaceAll('"', '""')}"');
  }

}
