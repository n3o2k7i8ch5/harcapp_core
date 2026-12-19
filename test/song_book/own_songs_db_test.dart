import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show GeneratedDatabase, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/own_songs/db/open_own_songs_db.dart';
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart';
import 'package:harcapp_core/song_book/own_songs/own_song_json.dart';
import 'package:harcapp_core/song_book/own_songs/db/drift_own_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_text.dart';
import 'package:harcapp_core/song_book/db/song_rows.dart';
import 'package:harcapp_core/song_book/db/song_search_index.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/values/people/data.all.g.dart';
import 'package:harcapp_core/values/people/models.dart';
import 'package:harcapp_core/values/people/utils.dart';

import 'own_songs_fixture.dart';

/// [OwnSongsDb] z wyższą wersją schematu — jak po aktualizacji apki.
class _UpgradedOwnSongsDb extends OwnSongsDb{
  _UpgradedOwnSongsDb(super.executor);
  @override
  int get schemaVersion => OwnSongsDb.schema + 1;
}

String _songJson(String title, {String text = 'tekst'}) => jsonEncode({
  'title': title,
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

/// Schemat bazy: nazwa → SQL, bez tabel wewnętrznych SQLite i FTS5.
Future<Map<String, String>> _schema(GeneratedDatabase db) async => {
  for(final row in await db.customSelect(
    "SELECT name, sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*'"
    " AND NOT (type = 'table' AND name GLOB '${SongTables.searchTable}_*') ORDER BY name",
  ).get())
    row.read<String>('name'): row.read<String>('sql'),
};

void main(){

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('own_songs_db_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('schemat', (){
    test('tabele piosenek i indeks szukania jak w bazie śpiewnika', () async {
      final OwnSongsDb own = OwnSongsDb(NativeDatabase.memory());
      final PublishedSongsDb published = PublishedSongsDb(NativeDatabase.memory());
      final Map<String, String> ownSchema = await _schema(own);
      final Map<String, String> publishedSchema = await _schema(published);
      expect(ownSchema.keys.toSet().difference(publishedSchema.keys.toSet()), {'own_song_codes'});
      for(final name in publishedSchema.keys.where(ownSchema.containsKey))
        expect(ownSchema[name], publishedSchema[name], reason: name);
      await own.close();
      await published.close();
    });

    test('schemat zapisany we wzorcu — po zmianie podbij OwnSongsDb.schema', () async {
      final OwnSongsDb db = OwnSongsDb(NativeDatabase.memory());
      final String schema = [
        'version ${OwnSongsDb.schema}',
        for(final MapEntry(:key, :value) in (await _schema(db)).entries) '$key: $value',
      ].join('\n');
      await db.close();
      final File golden = File('test/song_book/goldens/own_songs_db_schema.txt');
      expect(schema, golden.readAsStringSync().trimRight(),
        reason: 'Zmienił się schemat bazy własnych: podbij OwnSongsDb.schema (indeks przebuduje się z JSON-ów) i zaktualizuj ${golden.path}.');
    });
  });

  // Zmiana tego, co z piosenki liczy indeks (kolumny, `hasChords`, adresy,
  // słowa), wymaga podbicia `OwnSongsDb.schema`, inaczej użytkownicy zostaną
  // ze starym indeksem. Aktualizacja: `flutter test --update-goldens`.
  test('wiersze indeksu bogatej piosenki zgodne z zapisanymi', () async {
    final Map map = jsonDecode(File('test/song_book/goldens/song_to_map/own_full.json').readAsStringSync());
    map['hid_titles'] = ['Żółta Łódź, ach!'];
    (map['add_pers'] as List).first['email_ref'] = ' Ala@X.PL ';
    final Song song = Song.fromMap('own-full', map);
    final OwnSongsDb db = await ownSongsDbInMemory({'own-full': songToJson(song)});
    final List<String> lines = ['version ${OwnSongsDb.schema}'];
    for(final table in ['songs', 'song_index', 'song_parts', 'song_contributors', 'song_headers'])
      for(final row in await db.customSelect('SELECT * FROM $table').get())
        lines.add('$table: ${row.data}');
    for(final row in songRows(song, position: 0).search)
      lines.add('${SongTables.searchTable}: ${songSearchKindCodes[row.kind]} ${row.words}');
    await db.close();

    final File golden = File('test/song_book/goldens/own_songs_db_rows.txt');
    final String rows = lines.join('\n');
    if(autoUpdateGoldenFiles) golden.writeAsStringSync('$rows\n');
    expect(rows, golden.readAsStringSync().trimRight(),
      reason: 'Zmieniło się to, co z piosenki liczy indeks bazy własnych: podbij OwnSongsDb.schema (indeks przebuduje się z JSON-ów) i zaktualizuj ${golden.path}.');
  });

  group('zapis', (){
    test('JSON, indeks i szukanie zmieniają się razem; zepsuty JSON zostaje poza indeksem', () async {
      final OwnSongsDb db = await ownSongsDbInMemory({'own-1': _songJson('Pierwsza'), 'zla': 'to nie json'});
      expect(await db.songJsons(), {'own-1': _songJson('Pierwsza')});
      expect(await db.brokenIds(), ['zla']);
      expect(await db.songJson('zla'), isNull);
      await expectIndexed(db, {'own-1'});

      await db.writeSongJsons({'own-1': _songJson('Zmieniona'), 'zla': _songJson('Naprawiona')});
      expect(await db.brokenIds(), isEmpty);
      await expectIndexed(db, {'own-1', 'zla'});
      expect(await searchSongIndex(db.songTables, 'pierwsza', pools: const {SongPool.own}), isEmpty);
      expect(await searchSongIndex(db.songTables, 'zmieniona', pools: const {SongPool.own}),
        {'own-1': SongSearchMatch.titleStart});

      expect(await db.deleteSong('own-1'), isTrue);
      expect(await db.deleteSong('own-1'), isFalse);
      await expectIndexed(db, {'zla'});
      await db.close();
    });

    test('dopisanie brakujących: JSON w bazie wygrywa', () async {
      final OwnSongsDb db = await ownSongsDbInMemory({'own-1': _songJson('W bazie')});
      final Set<String> added = await db.addMissingSongJsons({'own-1': _songJson('Z pliku'), 'own-2': _songJson('Nowa'), 'zla': '[]'});
      expect(added, {'own-2', 'zla'});
      expect(await allOwnSongJsons(db), {'own-1': _songJson('W bazie'), 'own-2': _songJson('Nowa'), 'zla': '[]'});
      expect(await db.brokenIds(), ['zla']);
      await expectIndexed(db, {'own-1', 'own-2'});
      expect(await db.addMissingSongJsons({'own-2': _songJson('Jeszcze raz')}), isEmpty);
      await db.close();
    });
  });

  // Losowe zapisy i usunięcia przez store: indeks zawsze zgodny z JSON-ami,
  // a szukanie w bazie — z regułą w pamięci (`SongSearchFields.match`).
  test('własność: po losowych zapisach i usunięciach indeks i szukanie zgodne z JSON-ami', () async {
    final RegisteredContributor registeredPerson = allRegisteredPeople.firstWhere((RegisteredContributor p) => p.emails.any((String e) => normalizedEmail(e).isNotEmpty));
    final String registeredEmail = normalizedEmail(registeredPerson.emails.firstWhere((String e) => normalizedEmail(e).isNotEmpty));
    final String registeredName = searchableWords(registeredPerson.person.name);

    final List<Map<String, Object?>> sources = <Map<String, Object?>>[
      {
        'title': 'Zielona łąka',
        'hid_titles': ['Ukryty świt'],
        'text_authors': ['Jan Żółwiński'],
        'performers': ['Zespół Ćma'],
        'origins': [{'type': 'film', 'value': 'Źródło mocy'}],
        'add_pers': [{'email_ref': ' ${registeredEmail.toUpperCase()} '}],
        'refren': {'text': 'Płonie ognisko w lesie', 'chords': 'a C', 'shift': true},
        'parts': [{'text': 'Wiatr wieje nad wodą', 'chords': 'G E', 'shift': false}, {'refren': 1}],
      },
      {
        'title': 'Skål nad morzem',
        'composers': ['Čechomor'],
        'add_pers': [{'person': {'name': 'Ala Kot'}, 'email_ref': null}],
        'parts': [{'text': 'Fale morskie szumią nocą', 'chords': '', 'shift': false}],
      },
      {
        'title': 'Błękitny szlak',
        'hid_titles': ['Górska pieśń'],
        'text_authors': ['Anna Łąka'],
        'parts': [{'text': 'Idziemy w góry plecak na plecy', 'chords': 'd a', 'shift': false}],
      },
      {
        'title': 'Watra płonie',
        'origins': [{'type': 'animation', 'value': 'Shrek'}],
        'add_pers': [{'person': {'name': 'Ńina Ślęk'}, 'email_ref': ' ${registeredEmail.toUpperCase()}'}],
        'parts': [{'text': 'Harcerz śpiewa przy ogniu', 'chords': 'C G', 'shift': false}],
      },
      {
        'title': 'Cisza',
        'parts': [{'text': 'Tylko gwiazdy i las', 'chords': 'e H7', 'shift': false}],
      },
      // Format inline: chwyty w nawiasach w środku słów nie rozbijają wyrazów w szukaniu.
      {
        'title': 'Tempomat w nocy',
        'format': {'name': 'inline', 'version': 1},
        'performers': ['Dawid Test'],
        'refren': {'text': '[B]Proszę, dowiedz się\n[F]Nocą łatwiej przyznać je[a]_st', 'shift': true},
        'parts': [
          {'text': 'Mijam o[B]statni promień słońca [F]\nBo jeśli [d]to ostatni [B]re[F]_js [a d]', 'shift': false},
          {'refren': 1},
          {'text': 'Tempomaty, pasy, [a]bieg historii\n[d]Zasępionych [B]głó[F]_w [a d]', 'shift': false},
        ],
      },
      // Długa wielozwrotkowa piosenka z refrenem i wieloma częściami.
      {
        'title': 'Długi harcerski marsz',
        'hid_titles': ['Pieśń wędrowca', 'Wieczorna warta'],
        'text_authors': ['Krzysztof Wędrowny', 'Maria Leśna'],
        'composers': ['Tomasz Struna'],
        'origins': [{'type': 'film', 'value': 'Złoty szlak'}],
        'add_pers': [
          {'person': {'name': 'Piotr Drużynowy'}, 'email_ref': null},
          {'email_ref': ' ${registeredEmail.toUpperCase()} '},
        ],
        'refren': {'text': 'Hej, naprzód idzie drużyna\nŚpiew niesie wiatr po dolinach', 'chords': 'a C\nG E', 'shift': true},
        'parts': <Map<String, Object?>>[
          for(int v = 1; v <= 10; v++) ...<Map<String, Object?>>[
            {
              'text': 'Zwrotka $v na szlaku wśród gór i lasów\nSłychać wieczorny śpiew przy ognisku\nKrok za krokiem wędrujemy dalej\nPod rozgwieżdżonym niebem nocy',
              'chords': 'a d\nG C\nF d\nE a',
              'shift': false,
            },
            if(v.isOdd) {'refren': 1},
          ],
        ],
      },
    ];
    final Random random = Random(33);
    final List<String> ids = <String>[for(int i = 0; i < 24; i++) 'own-$i'];

    Song randomSong(String id){
      final Map<String, Object?> source = sources[random.nextInt(sources.length)];
      return Song.fromMap(id, <String, Object?>{
        ...source,
        'title': '${source['title']} ${random.nextInt(4)}',
        if(random.nextBool()) SongKeys.PARAM_BASED_ON_SONG_ID: 'o!_pierwowzor_$id',
      });
    }

    final OwnSongsDb db = await ownSongsDbInMemory();
    final DriftOwnSongStore store = DriftOwnSongStore(() async => db);
    await store.load();
    final Map<String, ({Song original, Song expected, SongSearchFields fields})> model = <String, ({Song original, Song expected, SongSearchFields fields})>{};

    final List<String> phrases = <String>[
      'zielona', 'ukryty', 'skal', 'watra', 'cisza', 'laka', 'gorska',
      'zolwinski', 'cechomor', 'cma', 'zrodlo', 'shrek',
      'plonie ogni', 'fale morskie', 'idziemy w gory', 'harcerz',
      'ala kot', 'slek', registeredName, 'a', '1', 'nieistnieje',
      'ostatni promien', 'rejs', 'zasepionych glow', 'tempomat',
      'harcerski marsz', 'wieczorna warta', 'zloty szlak', 'druzynowy', 'rozgwiezdzonym',
    ];

    void putModel(Song song){
      // Baza własnych zapisuje piosenki przez [songToJson] (`toLegacyMap`):
      // kolumnowa wraca bez zmian (porównujemy z oryginałem), a inline wraca
      // w postaci kolumnowej (dodatkowo sprawdzamy jej tekst i pola szukania).
      final Song expected = song.content.body.format == SongFormat.inline
          ? ownSongFromJson(song.id, songToJson(song))
          : song;
      model[song.id] = (original: song, expected: expected, fields: SongSearchFields.of(song));
    }

    Future<void> check(String step) async {
      expect(store.headers(SongPool.own).map((SongHeader h) => h.id).toSet(), model.keys.toSet(), reason: step);
      expect((await db.songJsons()).keys.toSet(), model.keys.toSet(), reason: step);
      await expectIndexed(db, model.keys.toSet(), reason: step);
      for(final String phrase in phrases){
        final Set<String> registered = registeredEmailsMatching(phrase);
        final Map<String, SongSearchMatch> expected = <String, SongSearchMatch>{
          for(final MapEntry<String, ({Song original, Song expected, SongSearchFields fields})>(key: String id, value: (:SongSearchFields fields, original: Song _, expected: Song _)) in model.entries)
            if(fields.match(phrase, registeredEmails: registered) case final SongSearchMatch match) id: match,
        };
        expect(await store.search(phrase, pools: const {SongPool.own}), expected,
          reason: '$step: „$phrase”');
      }
      for(final MapEntry<String, ({Song original, Song expected, SongSearchFields fields})>(key: String id, value: (:Song original, :Song expected, :SongSearchFields fields)) in model.entries){
        final Song stored = (await store.song(id))!;
        expect(stored.sameAs(expected), isTrue, reason: '$step: $id');
        expect(stored.content.basedOnSongId, original.content.basedOnSongId, reason: '$step: $id');
        if(original.content.body.format == SongFormat.inline){
          expect(stored.content.text, original.content.text, reason: '$step: $id');
          expect(stored.content.chords, original.content.chords, reason: '$step: $id');
          final SongSearchFields storedFields = SongSearchFields.of(stored);
          expect(storedFields.titles, fields.titles, reason: '$step: $id');
          expect(storedFields.creators, fields.creators, reason: '$step: $id');
          expect(storedFields.origins, fields.origins, reason: '$step: $id');
          expect(storedFields.text, fields.text, reason: '$step: $id');
          expect(storedFields.contributorNames, fields.contributorNames, reason: '$step: $id');
          expect(storedFields.contributorEmails, fields.contributorEmails, reason: '$step: $id');
        }
      }
    }

    for(int step = 0; step < 60; step++){
      switch(random.nextInt(4)){
        case 0 || 1:
          final Song song = randomSong(ids[random.nextInt(ids.length)]);
          await store.save(song);
          putModel(song);
        case 2:
          final List<Song> batch = <Song>[for(int i = random.nextInt(4); i >= 0; i--) randomSong(ids[random.nextInt(ids.length)])];
          await store.saveAll(batch);
          for(final Song song in batch) putModel(song);
        default:
          final String id = ids[random.nextInt(ids.length)];
          expect(await store.delete(id), model.remove(id) != null);
      }
      if(step % 6 == 5) await check('krok $step');
    }
    await store.load();
    await check('po ponownym wczytaniu');
    await store.close();
  });

  test('nowa wersja schematu przebudowuje indeks z JSON-ów', () async {
    final String path = '${tmp.path}/own.db';
    final OwnSongsDb old = OwnSongsDb(NativeDatabase(File(path)));
    await old.writeSongJsons({'own-1': _songJson('Pierwsza'), 'own-2': _songJson('Druga'), 'zla': 'to nie json'});
    // Indeks rozjechany z JSON-ami: JSON uznany za zepsuty, choć nowa apka go
    // czyta, i śmieci w indeksie szukania.
    await old.customStatement("UPDATE own_song_codes SET broken = 1 WHERE id = 'own-2'");
    await old.customStatement("DELETE FROM songs WHERE id = 'own-2'");
    await old.customStatement("INSERT INTO ${SongTables.searchTable} (words, song_id, kind) VALUES ('smieci', 'nie-ma', 'title')");
    // Obiekty, których nowy schemat już nie ma (np. po zmianie nazwy):
    // przebudowa ich nie zostawia. Wyzwalacz na tabeli JSON-ów zostaje.
    await old.customStatement('CREATE TABLE stara_tabela (song_id TEXT REFERENCES songs (id))');
    await old.customStatement('CREATE INDEX stary_indeks ON stara_tabela (song_id)');
    await old.customStatement('CREATE VIEW stary_widok AS SELECT id FROM songs');
    await old.customStatement('CREATE TRIGGER stary_wyzwalacz AFTER DELETE ON songs BEGIN DELETE FROM stara_tabela WHERE song_id = OLD.id; END');
    await old.customStatement('CREATE VIRTUAL TABLE stare_szukanie USING fts5(words)');
    await old.customStatement('CREATE TRIGGER kody_wyzwalacz AFTER DELETE ON own_song_codes BEGIN SELECT 1; END');
    await old.close();

    final OwnSongsDb upgraded = _UpgradedOwnSongsDb(NativeDatabase(File(path)));
    expect(await upgraded.brokenIds(), ['zla']);
    expect((await upgraded.songJsons()).keys, unorderedEquals(['own-1', 'own-2']));
    await expectIndexed(upgraded, {'own-1', 'own-2'});
    expect(await searchSongIndex(upgraded.songTables, 'druga', pools: const {SongPool.own}),
      {'own-2': SongSearchMatch.titleStart});
    final OwnSongsDb fresh = OwnSongsDb(NativeDatabase.memory());
    try {
      expect(await _schema(upgraded), {...await _schema(fresh),
        'kody_wyzwalacz': 'CREATE TRIGGER kody_wyzwalacz AFTER DELETE ON own_song_codes BEGIN SELECT 1; END'});
      expect((await upgraded.customSelect("SELECT name FROM sqlite_master WHERE name GLOB 'stare_szukanie*'").get()), isEmpty);
    } finally {
      await fresh.close();
      await upgraded.close();
    }
  });

  group('plik na telefonie', (){
    test('piszący w trybie WAL; czytający z drugiego połączenia widzi zapisy i nie pisze', () async {
      final String path = '${tmp.path}/own_songs.db';
      final DriftOwnSongStore writer = DriftOwnSongStore(() => openOwnSongsDb(path));
      await writer.load();
      await writer.save(Song.fromMap('own-1', jsonDecode(_songJson('Pierwsza'))));

      final OwnSongsDb readerDb = await openOwnSongsDbReadOnly(path);
      final DriftOwnSongStore reader = DriftOwnSongStore(() async => readerDb);
      await reader.load();
      expect(reader.header('own-1')!.title, 'Pierwsza');
      expect(await reader.songJson('own-1'), await writer.songJson('own-1'));
      expect(await reader.search('pierw', pools: const {SongPool.own}), {'own-1': SongSearchMatch.titleStart});
      expect((await readerDb.customSelect('PRAGMA journal_mode').getSingle()).read<String>('journal_mode'), 'wal');

      // Zapis w trakcie otwartego odczytu.
      await writer.save(Song.fromMap('own-2', jsonDecode(_songJson('Druga'))));
      await reader.load();
      expect(reader.header('own-2')!.title, 'Druga');

      await expectLater(reader.save(Song.fromMap('own-3', jsonDecode(_songJson('Trzecia')))), throwsA(isA<SqliteException>()));
      expect(writer.header('own-3'), isNull);

      await reader.close();
      await writer.close();
    });

    test('tylko do odczytu nie zakłada pliku', () async {
      final String path = '${tmp.path}/nie_ma.db';
      await expectLater(openOwnSongsDbReadOnly(path), throwsA(isA<SqliteException>()));
      expect(File(path).existsSync(), isFalse);
    });
  });

  test('JSON piosenki: zapis i odczyt, zepsuty i z przedrostkiem śpiewnika rzucają', (){
    final Song song = Song.fromMap('own-1', jsonDecode(_songJson('Pierwsza')));
    expect(ownSongFromJson('own-1', songToJson(song)).sameAs(song), isTrue);
    expect(() => ownSongFromJson('own-1', 'to nie json'), throwsFormatException);
    expect(() => ownSongFromJson('own-1', '[]'), throwsFormatException);
    expect(() => ownSongFromJson('o!_x', _songJson('Śpiewnik')), throwsArgumentError);
  });
}
