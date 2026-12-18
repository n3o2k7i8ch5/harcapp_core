import 'package:drift/drift.dart';

import '../../song.dart';
import '../../song_search_fields.dart';
import '../../db/song_headers.dart';
import '../../db/song_search_index.dart';
import '../../db/song_rows.dart';
import '../../db/songs_schema.dart';
import '../own_song_json.dart';
import 'own_songs_db.drift.dart';

export '../../db/songs_schema.dart';

/// JSON-y piosenek własnych — źródło prawdy bazy [OwnSongsDb]: mapa
/// piosenki w JSON (format wymiany, `own_song_json.dart`); wiersz na
/// piosenkę, także na taką, której JSON-a nie da się odczytać.
@DataClassName('OwnSongJsonRow')
class OwnSongJsons extends Table{
  // Nazwy w SQL (i w JSON-ie wiersza) z dawnego „kodu piosenki” — plik
  // bazy już je ma.
  @override
  String get tableName => 'own_song_codes';

  TextColumn get id => text()();
  @JsonKey('code')
  TextColumn get songJson => text().named('code')();
  /// JSON-a nie da się odczytać ([ownSongFromJson]): piosenki nie ma
  /// w tabelach piosenek, ale JSON zostaje — może go odczytać nowsza apka.
  BoolColumn get broken => boolean()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Piosenki własne w osobnym pliku (plik śpiewnika podmienia każda
/// aktualizacja apki). Źródłem prawdy są JSON-y ([OwnSongJsons]); tabele
/// wspólnego schematu ([SongTables]) i indeks szukania to tylko indeks z JSON-ów
/// (spis, nagłówki, szukanie). Pełną piosenkę czyta się z JSON-a (tabele oddają
/// ją ze stratą — `songs_schema.dart`). Indeks piszą tylko [writeSongJsons],
/// [addMissingSongJsons] i [deleteSong], w jednej transakcji z JSON-em; piosenka
/// w indeksie jest zawsze usuwana i wstawiana od nowa.
@DriftDatabase(
  tables: [Songs, SongIndex, SongParts, SongContributors, OwnSongJsons],
  views: [SongHeaders],
  daos: [SongTables],
)
class OwnSongsDb extends $OwnSongsDb{

  /// Wersja schematu. Podbić przy zmianie wspólnego schematu
  /// (`songs_schema.dart`) albo tego, co z piosenki liczy indeks (`songRows`,
  /// `songSearchRows`) — indeks przebuduje się z JSON-ów ([_rebuildIndex]).
  /// Format JSON-ów zmienia tylko kodek (`Song.fromMap`); zmiana tabeli JSON-ów
  /// wymaga osobnego kroku w [migration].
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

  /// JSON piosenki [id], którą da się odczytać; `null`, gdy jej nie ma albo
  /// jej JSON jest zepsuty.
  Future<String?> songJson(String id) async => (await (select(ownSongJsons)
    ..where((c) => c.id.equals(id) & c.broken.not())
  ).getSingleOrNull())?.songJson;

  /// JSON-y wszystkich piosenek, które da się odczytać: id → JSON.
  Future<Map<String, String>> songJsons() async => {
    for(final row in await (select(ownSongJsons)..where((c) => c.broken.not())).get())
      row.id: row.songJson,
  };

  /// Id piosenek, których JSON-a nie da się odczytać ([OwnSongJsons.broken]).
  Future<List<String>> brokenIds() async => [
    for(final row in await (select(ownSongJsons)..where((c) => c.broken)).get()) row.id,
  ];

  /// Nagłówki z indeksu, w kolejności indeksu ([readSongHeaders]).
  /// Bez pełnej piosenki z tabel (strata) — czytaj z [songJson].
  Future<({List<SongHeader> headers, List<String> errors})> readHeaders() => readSongHeaders(songTables);

  /// Szukanie w indeksie piosenek z [pools] ([searchSongIndex]).
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) =>
      searchSongIndex(songTables, phrase, pools: pools);

  /// Zapisuje [songJsons] (id → JSON) — nowe i zmienione piosenki — w jednej
  /// transakcji: wszystkie albo żaden. JSON, którego nie da się odczytać,
  /// też jest zapisany, z [OwnSongJsons.broken].
  Future<void> writeSongJsons(Map<String, String> songJsons) => batch((b) => _replace(b, songJsons));

  /// [writeSongJsons] tylko dla id, których w bazie jeszcze nie ma — JSON
  /// w bazie wygrywa. Zwraca id dopisanych.
  Future<Set<String>> addMissingSongJsons(Map<String, String> songJsons) async {
    if(songJsons.isEmpty) return const {};
    return transaction(() async {
      // Wszystkie id, a nie `IN (…)` z id [songJsons]: bez limitu parametrów
      // zapytania, a przy przenoszeniu całego pliku i tak to prawie wszystko.
      final Set<String> existing = {
        for(final row in await (selectOnly(ownSongJsons)..addColumns([ownSongJsons.id])).get())
          row.read(ownSongJsons.id)!,
      };
      final Map<String, String> missing = {...songJsons}..removeWhere((id, _) => existing.contains(id));
      await batch((b) => _replace(b, missing));
      return missing.keys.toSet();
    });
  }

  /// Usuwa piosenkę [id] — JSON i indeks. `false`, gdy jej nie było.
  Future<bool> deleteSong(String id) => transaction(() async {
    await (delete(songTables.songs)..where((s) => s.id.equals(id))).go();
    return await (delete(ownSongJsons)..where((c) => c.id.equals(id))).go() > 0;
  });

  /// Jedyny zapis JSON-ów i indeksu. Piosenkę w indeksie najpierw usuwa —
  /// kaskada kluczy obcych i wyzwalacz czyszczą jej części, osoby, indeks
  /// i wiersze szukania — potem wstawia od nowa.
  void _replace(Batch batch, Map<String, String> songJsons){
    if(songJsons.isEmpty) return;
    final Map<String, Song?> songs = {
      for(final MapEntry(key: id, value: songJson) in songJsons.entries) id: _songOrNull(id, songJson),
    };
    batch.deleteWhere(songTables.songs, (s) => s.id.isIn(songJsons.keys));
    batch.insertAll(ownSongJsons, [
      for(final MapEntry(key: id, value: songJson) in songJsons.entries)
        OwnSongJsonsCompanion.insert(id: id, songJson: songJson, broken: songs[id] == null),
    ], mode: InsertMode.insertOrReplace);
    // Kolejność własnych liczy się przy odczycie (alfabetycznie), nie w bazie.
    insertSongRows(batch, songTables, [
      for(final song in songs.values.nonNulls) songRows(song, position: 0),
    ]);
  }

  static Song? _songOrNull(String id, String songJson){
    try {
      return ownSongFromJson(id, songJson);
    } on Object {
      return null;
    }
  }

  /// Odbudowuje indeks z JSON-ów: usuwa wszystko poza tabelą JSON-ów (tabele
  /// piosenek, widoki, wyzwalacze, indeks szukania — także obiekty, których
  /// nowy schemat już nie ma), zakłada je w nowym schemacie i czyta JSON-y
  /// jeszcze raz, także zepsute (nowsza apka mogła nauczyć się je czytać).
  Future<void> _rebuildIndex(Migrator m) => transaction(() async {
    await songTables.dropSearchIndex();
    await _dropAllBut(ownSongJsons.actualTableName);
    for(final entity in allSchemaEntities)
      if(entity != ownSongJsons) await m.create(entity);
    await songTables.createSearchIndex();

    final Map<String, String> songJsons = {
      for(final row in await select(ownSongJsons).get()) row.id: row.songJson,
    };
    await batch((b) => _replace(b, songJsons));
  });

  /// Usuwa wszystko poza tabelą [keep] (z jej indeksami i wyzwalaczami)
  /// i obiektami wewnętrznymi SQLite; lista z `sqlite_master`, więc znika też
  /// pozostałość po starszym schemacie. Kolejność: wyzwalacze i widoki, tabele
  /// wirtualne (z ich tabelami wewnętrznymi), zwykłe tabele od ostatnio
  /// założonej (tabela z kluczem obcym przed tą, do której prowadzi).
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
