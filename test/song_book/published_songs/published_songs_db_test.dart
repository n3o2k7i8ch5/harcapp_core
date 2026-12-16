import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/parse_song.dart';
import 'package:harcapp_core/song_book/published_songs/db/open_native.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_codec.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_store.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:sqlite3/sqlite3.dart';

class _Asset implements BundledDbAsset{
  final Uint8List bytes;
  _Asset(this.bytes);
  @override
  Future<String?> version() async => 'v1';
  @override
  Future<Uint8List> load() async => bytes;
}

Map<String, Object?> _song(String title, {
  List<Map<String, Object?>> parts = const [],
  Map<String, Object?>? refren,
  List<Map<String, Object?>> contribs = const [],
}) => {
  'title': title,
  'add_pers': contribs,
  if(refren != null) 'refren': refren,
  'parts': parts,
};

Map<String, Object?> _verse(String chords, {String text = 'Raz\ndwa'}) =>
    {'text': text, 'chords': chords, 'shift': false};

void main(){

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory tmp;
  setUpAll(() => tmp = Directory.systemTemp.createTempSync('published_songs_db_'));
  tearDownAll(() => tmp.deleteSync(recursive: true));
  int files = 0;
  String newDbPath() => '${tmp.path}/songs_${files++}.db';

  /// Baza z [official] i [hidden] otwarta tak, jak w apce.
  Future<DriftPublishedSongsStore> storeOf(List<(String, Map<String, Object?>)> official, [List<(String, Map<String, Object?>)> hidden = const []]) async {
    final String path = newDbPath();
    await PublishedSongsDbFile.build(PublishedSongsYaml(official, hidden), path);
    final store = DriftPublishedSongsStore.fromAsset(_Asset(File(path).readAsBytesSync()), path: newDbPath());
    await store.open();
    addTearDown(store.close);
    return store;
  }

  group('baza bez kopii', (){
    test('songs to dane źródłowe, wyliczone w song_index, osoba jako JSON', (){
      final Database db = sqlite3.open(PublishedSongsYaml.dbFile, mode: OpenMode.readOnly);
      addTearDown(db.close);
      List<String> columns(String table) => [for(final row in db.select('PRAGMA table_info($table)')) row['name'] as String];
      expect(columns('songs'), isNot(anyOf(
        contains('meta_map'), contains('body'), contains('pool'), contains('has_chords'), contains('position'),
        contains('search_text'), contains('contrib_emails'),
      )));
      expect(columns('song_index'), ['song_id', 'position', 'has_chords', 'search_titles', 'search_creators',
        'search_origins', 'search_text', 'search_contributors', 'contrib_emails']);
      expect(columns('song_contributors'), ['song_id', 'position', 'email_ref', 'user_key_ref', 'person']);
      for(final table in ['songs', 'song_index', 'song_parts', 'song_contributors'])
        expect(db.select('PRAGMA table_info($table)').where((row) => row['type'] == 'BLOB'), isEmpty, reason: table);
      expect(db.select('SELECT count(*) AS n FROM songs').first['n'], db.select('SELECT count(*) AS n FROM song_index').first['n']);
    });
  });

  group('pula z przedziału id', (){
    final List<String> ids = [
      'o!_a', 'oc!_b', 'o!xa', 'o!', 'Xo!_a', 'oc!xb', 'o!_oc!_c', 'o!_', 'oc!_',
      'o!`', 'o!^z', 'oc!`', 'oc!^', 'o!_ż', 'o!_\u{10FFFF}', 'oc!_\u{FFFF}', 'o', 'oc',
    ];

    Future<PublishedSongsDb> dbOf(List<String> ids) async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      addTearDown(db.close);
      await db.batch((b){
        for(final (i, id) in ids.indexed){
          final rows = publishedSongRows(parseSong(id, _song('Piosenka $i')), position: i);
          b.insert(db.songs, rows.song);
          b.insert(db.songIndex, rows.index);
        }
      });
      return db;
    }

    test('dokładnie id z przedrostkiem puli — jak SongPool.ofId', () async {
      final db = await dbOf(ids);
      for(final pool in [SongPool.official, SongPool.hidden])
        expect([for(final song in await readPublishedSongs(db, pool)) song.header.id],
            [for(final id in ids) if(SongPool.ofId(id) == pool) id], reason: pool.name);
      expect(() => publishedSongIdRange(SongPool.own), throwsArgumentError);
    });

    test('zapytanie czyta przedział z indeksu klucza, bez przeglądania tabeli', () async {
      final db = await dbOf(ids);
      Future<String> plan(Query query) async {
        final ctx = query.constructQuery();
        final rows = await db.customSelect('EXPLAIN QUERY PLAN ${ctx.sql}',
            variables: [for(final v in ctx.boundVariables) Variable(v)]).get();
        return rows.map((row) => row.read<String>('detail')).join('\n');
      }
      for(final pool in [SongPool.official, SongPool.hidden]){
        final songs = db.select(db.songs)..where((s) => publishedSongInPool(s.id, pool));
        expect(await plan(songs), contains('USING INDEX sqlite_autoindex_songs_1 (id>? AND id<?)'));
        final parts = db.select(db.songParts)..where((p) => publishedSongInPool(p.songId, pool));
        expect(await plan(parts), contains('USING PRIMARY KEY (song_id>? AND song_id<?)'));
      }
    });

    test('nagłówki, kody, osoby i szukanie każdej puli osobno', () async {
      final contrib = [{'person': {'name': 'Ala Kot'}, 'email_ref': null, 'user_key_ref': null}];
      final store = await storeOf(
        [('o!_a', _song('Ala', contribs: contrib)), ('o!_b', _song('Ala druga'))],
        [('oc!_c', _song('Ala ukryta', contribs: contrib))],
      );
      expect(store.headers(SongPool.official).map((h) => h.id), ['o!_a', 'o!_b']);
      expect(store.headers(SongPool.hidden).map((h) => h.id), ['oc!_c']);
      expect(store.header('oc!_c')!.pool, SongPool.hidden);
      expect((await store.allCodes(SongPool.official)).keys, ['o!_a', 'o!_b']);
      expect((await store.allCodes(SongPool.hidden)).keys, ['oc!_c']);
      expect((await store.contributorRefs(SongPool.official)).keys, ['o!_a']);
      expect((await store.contributorRefs(SongPool.hidden)).keys, ['oc!_c']);
      expect((await store.search('ala', pools: {SongPool.hidden}, registeredEmails: const {})).keys, ['oc!_c']);
      expect((await store.search('ala', pools: {SongPool.official, SongPool.hidden}, registeredEmails: const {})).keys,
          unorderedEquals(['o!_a', 'o!_b', 'oc!_c']));
      expect(await store.search('alakot', pools: {SongPool.official}, registeredEmails: const {}),
          {'o!_a': SongSearchMatch.contributor});
    });
  });

  group('„czy ma chwyty” liczone w Dart', (){
    test('w spisie jak SongText.hasChords: odstępy to brak chwytów, refren tylko śpiewany', () async {
      final Map<String, (Map<String, Object?>, bool)> cases = {
        'o!_chwyty': (_song('A', parts: [_verse('a C')]), true),
        'o!_odstepy': (_song('B', parts: [_verse('  \n\t \r\n')]), false),
        'o!_twarde_spacje': (_song('C', parts: [_verse('  　﻿')]), false),
        'o!_puste_i_chwyty': (_song('D', parts: [_verse(''), _verse(' G ')]), true),
        'o!_bez_czesci': (_song('E'), false),
        'o!_refren_nie_spiewany': (_song('F', refren: _verse('C'), parts: [_verse('')]), false),
        'o!_refren_zero_razy': (_song('G', refren: _verse('C'), parts: [_verse(''), {'refren': 0}]), false),
        'o!_refren_spiewany': (_song('H', refren: _verse('C'), parts: [_verse(''), {'refren': 1}]), true),
        'o!_refren_bez_chwytow': (_song('I', refren: _verse(' '), parts: [{'refren': 2}]), false),
      };
      final store = await storeOf([for(final e in cases.entries) (e.key, e.value.$1)]);
      for(final MapEntry(key: id, value: (song, expected)) in cases.entries){
        expect(store.header(id)!.hasChords, expected, reason: id);
        expect(parseSong(id, song).header.hasChords, expected, reason: id);
        expect((await store.content(id))!.hasChords, expected, reason: id);
      }
    });
  });

  group('generator nie gubi pól', (){
    Future<void> build(Map<String, Object?> song) =>
        PublishedSongsDbFile.build(PublishedSongsYaml([('o!_x', song)], const []), newDbPath());

    Matcher rejects(String key) => throwsA(isA<SongFileError>()
        .having((e) => e.path, 'path', '${PublishedSongsYaml.officialDir}/o!_x.yaml')
        .having((e) => e.message, 'message', contains(key)));

    test('nieznany klucz — błąd, także pusty', () async {
      await expectLater(build({..._song('X'), 'piosenkomat': {'issues': []}}), rejects('piosenkomat'));
      await expectLater(build({..._song('X'), 'based_on_song_id': 'o!_y'}), rejects('based_on_song_id'));
      await expectLater(build({..._song('X'), 'based_on_song_id': null}), rejects('based_on_song_id'));
      await expectLater(build({..._song('X'), 'tytul': 'literówka'}), rejects('tytul'));
    });

    test('głębiej: nieznane pole albo wartość, którą parser zmienia — błąd', () async {
      await expectLater(build(_song('X', parts: [{..._verse('a'), 'repeat': 2}])), rejects('parts[0].repeat'));
      await expectLater(build(_song('X', refren: {..._verse('a'), 'extra': 'x'})), rejects('refren.extra'));
      await expectLater(build(_song('X', contribs: [{'person': {'name': 'Ala', 'nick': 'A'}}])), rejects('add_pers[0].person.nick'));
      await expectLater(build({..._song('X'), 'origins': [{'type': 'nieznany', 'value': 'Shrek'}]}), rejects('origins'));
      await expectLater(build({..._song('X'), 'tags': ['', 'Harcerskie']}), rejects('tags'));
    });

    test('znane pola, pomijane wartości domyślne i contributor_data przechodzą', () async {
      await build({
        'title': 'X',
        'hid_titles': [],
        'release_date': null,
        'show_rel_date_month': true,
        'refren': null,
        'contributor_data': {
          'email': 'ala@x.pl',
          'contribution_date': '2026-06-28T13:49:33.562',
          'accepted_contribution_rules_version': 'v05.10.2025',
        },
        'add_pers': [{'person': {'name': 'Ala', 'srodowisko': {'custom': 'Gdzieś', 'hideOrg': false}}, 'email_ref': 'Ala@X.pl'}],
        'parts': [_verse('a')],
      });
    });

    test('osoba dodająca: adres i osoba bez poprawek', () async {
      final store = await storeOf([('o!_x', _song('X', contribs: [
        {'person': {'name': 'Ala', 'rankHarc': 'ZhpHOd', 'druzyna': '1 DH', 'srodowisko': {'hufiecSlug': 'x', 'hideOrg': true}, 'comment': 'c'}, 'email_ref': ' Ala@X.pl ', 'user_key_ref': 'k'},
        {'email_ref': 'jan@x.pl', 'user_key_ref': null},
      ]))]);
      final code = jsonDecode((await store.code('o!_x'))!) as Map;
      expect(code['add_pers'], [
        {'person': {'name': 'Ala', 'rankHarc': 'ZhpHOd', 'rankInstr': null, 'druzyna': '1 DH', 'srodowisko': {'hufiecSlug': 'x', 'hideOrg': true}, 'comment': 'c'}, 'email_ref': ' Ala@X.pl ', 'user_key_ref': 'k'},
        {'email_ref': 'jan@x.pl', 'user_key_ref': null},
      ]);
    });
  });

  group('spójność bazy', (){
    /// Baza z jedną piosenką `o!_x` (refren, zwrotka, osoba dodająca).
    Future<PublishedSongsDb> dbWithSong() async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      addTearDown(db.close);
      final rows = publishedSongRows(parseSong('o!_x', _song('X',
        refren: _verse('C'), parts: [_verse('a'), {'refren': 1}],
        contribs: [{'person': {'name': 'Ala'}, 'email_ref': null, 'user_key_ref': null}],
      )), position: 0);
      await db.batch((b){
        b.insert(db.songs, rows.song);
        b.insert(db.songIndex, rows.index);
        b.insertAll(db.songParts, rows.parts);
        b.insertAll(db.songContributors, rows.contributors);
      });
      return db;
    }

    Future<int> count(PublishedSongsDb db, String table) async =>
        (await db.customSelect('SELECT count(*) AS n FROM $table').getSingle()).read<int>('n');

    test('klucze obce włączone przy każdym otwarciu — także kopii w apce', () async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA foreign_keys').getSingle()).data.values.single, 1);

      final appDb = await openPublishedSongsDb(_Asset(File(PublishedSongsYaml.dbFile).readAsBytesSync()), path: newDbPath());
      addTearDown(appDb.close);
      expect((await appDb.customSelect('PRAGMA foreign_keys').getSingle()).data.values.single, 1);
    });

    test('usunięcie piosenki usuwa jej części, osoby i indeks', () async {
      final db = await dbWithSong();
      for(final table in ['song_index', 'song_parts', 'song_contributors'])
        expect(await count(db, table), greaterThan(0), reason: table);
      await db.delete(db.songs).go();
      for(final table in ['song_index', 'song_parts', 'song_contributors'])
        expect(await count(db, table), 0, reason: table);
    });

    test('wiersz bez piosenki — błąd', () async {
      final db = await dbWithSong();
      await expectLater(db.into(db.songParts).insert(SongPartsCompanion.insert(
        songId: 'o!_nie_ma', position: 0, kind: SongPartKind.refrenRepeat, times: const Value(1),
      )), throwsA(isA<SqliteException>()));
    });

    test('osoba dodająca: wszystkie trzy pola albo żadne', () async {
      final db = await dbWithSong();
      Future<void> update(SongsCompanion values) => (db.update(db.songs)..where((s) => s.id.equals('o!_x'))).write(values);
      await expectLater(update(const SongsCompanion(contributorEmail: Value('ala@x.pl'))), throwsA(isA<SqliteException>()));
      await expectLater(update(const SongsCompanion(
        contributorEmail: Value('ala@x.pl'), contributionDate: Value('2026-06-28T13:49:33.562'),
      )), throwsA(isA<SqliteException>()));
      await update(const SongsCompanion(
        contributorEmail: Value('ala@x.pl'), contributionDate: Value('2026-06-28T13:49:33.562'),
        contributionRulesVersion: Value('v05.10.2025'),
      ));
    });

    test('kolumny części zgodne z rodzajem', () async {
      final db = await dbWithSong();
      Future<void> insert(SongPartKind kind, {String? text, String? chords, bool? shift, int? times}) =>
          db.into(db.songParts).insert(SongPartsCompanion.insert(
            songId: 'o!_x', position: 10, kind: kind,
            partText: Value(text), chords: Value(chords), shift: Value(shift), times: Value(times),
          ));
      final Matcher fails = throwsA(isA<SqliteException>());
      await expectLater(insert(SongPartKind.refrenRepeat, times: 1, text: 'x'), fails);
      await expectLater(insert(SongPartKind.refrenRepeat), fails);
      await expectLater(insert(SongPartKind.verse, text: 'x', chords: 'a'), fails);
      await expectLater(insert(SongPartKind.verse, chords: 'a', shift: false), fails);
      await expectLater(insert(SongPartKind.refren, text: 'x', chords: 'a', shift: false, times: 2), fails);
      await insert(SongPartKind.verse, text: 'x', chords: 'a', shift: false);
    });
  });

  group('zepsuta piosenka w bazie — FormatException z id', (){
    SongRow song(String id, {String performers = '[]', String? contributorEmail}) => SongRow(
      id: id, title: 'X', hidTitles: '[]', authors: '[]', composers: '[]', performers: performers,
      tags: '[]', origins: '[]', showRelDateMonth: true, showRelDateDay: true, contributorEmail: contributorEmail,
    );
    SongPartRow verse(String id, int position, {SongPartKind kind = SongPartKind.verse, String? text = 'x', int? times}) =>
        SongPartRow(songId: id, position: position, kind: kind, partText: text, chords: text == null? null: 'a', shift: text == null? null: false, times: times);
    SongPartRow repeat(String id, int position) =>
        SongPartRow(songId: id, position: position, kind: SongPartKind.refrenRepeat, times: 1);

    Matcher brokenSong(String id, String message) => throwsA(isA<FormatException>()
        .having((e) => e.message, 'message', allOf(startsWith('$id: '), contains(message))));

    test('powtórzenie refrenu bez refrenu', (){
      expect(() => publishedSongsOf([song('o!_a')], [verse('o!_a', 0), repeat('o!_a', 1)], const []),
          brokenSong('o!_a', 'powtórzenie refrenu bez refrenu'));
    });

    test('drugi refren', (){
      expect(() => publishedSongsOf([song('o!_a')], [
        verse('o!_a', 0, kind: SongPartKind.refren), verse('o!_a', 1, kind: SongPartKind.refren), repeat('o!_a', 2),
      ], const []), brokenSong('o!_a', 'drugi refren'));
    });

    test('brak kolumny wymaganej przez rodzaj części', (){
      expect(() => publishedSongsOf([song('o!_a')], [verse('o!_a', 0, text: null)], const []),
          brokenSong('o!_a', 'niezgodne z rodzajem „verse”'));
      expect(() => publishedSongsOf([song('o!_a')], [verse('o!_a', 0, times: 2)], const []),
          brokenSong('o!_a', 'niezgodne z rodzajem „verse”'));
      expect(() => publishedSongsOf([song('o!_a')], [
        const SongPartRow(songId: 'o!_a', position: 0, kind: SongPartKind.refrenRepeat),
      ], const []), brokenSong('o!_a', 'niezgodne z rodzajem „refrenRepeat”'));
    });

    test('zła lista napisów, niepełna osoba dodająca, osoba nie jako mapa', (){
      expect(() => publishedSongsOf([song('o!_a', performers: '{"a": 1}')], const [], const []), brokenSong('o!_a', 'lista napisów'));
      expect(() => publishedSongsOf([song('o!_a', performers: '[1]')], const [], const []), brokenSong('o!_a', 'lista napisów'));
      expect(() => publishedSongsOf([song('o!_a', performers: 'nie json')], const [], const []), throwsA(isA<FormatException>()
          .having((e) => e.message, 'message', startsWith('o!_a: '))));
      expect(() => publishedSongsOf([song('o!_a', contributorEmail: 'ala@x.pl')], const [], const []), brokenSong('o!_a', 'niepełne'));
      expect(() => publishedSongsOf([song('o!_a')], const [], [
        const SongContributorRow(songId: 'o!_a', position: 0, person: '[1]'),
      ]), brokenSong('o!_a', 'to nie mapa'));
    });

    test('w apce: nagłówek do spisu, a treść — czytelny błąd', () async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      final rows = publishedSongRows(parseSong('o!_a', _song('A', parts: [_verse('a')])), position: 0);
      await db.batch((b){
        b.insert(db.songs, rows.song);
        b.insert(db.songIndex, rows.index);
        b.insert(db.songParts, SongPartsCompanion.insert(songId: 'o!_a', position: 0, kind: SongPartKind.refrenRepeat, times: const Value(1)));
      });
      final store = DriftPublishedSongsStore(() async => db);
      await store.open();
      addTearDown(store.close);
      expect(store.header('o!_a')!.title, 'A');
      expect(store.errors, isEmpty);
      await expectLater(store.content('o!_a'), throwsA(isA<FormatException>()
          .having((e) => e.message, 'message', 'o!_a: powtórzenie refrenu bez refrenu')));
    });

    test('nagłówek nie do odczytania — w errors, reszta spisu jest', () async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      await db.batch((b){
        for(final (i, id) in ['o!_a', 'o!_b'].indexed){
          final rows = publishedSongRows(parseSong(id, _song(id)), position: i);
          b.insert(db.songs, rows.song);
          b.insert(db.songIndex, rows.index);
        }
      });
      await (db.update(db.songs)..where((s) => s.id.equals('o!_a'))).write(const SongsCompanion(tags: Value('zepsute')));
      final store = DriftPublishedSongsStore(() async => db);
      await store.open();
      addTearDown(store.close);
      expect(store.errors, ['o!_a']);
      expect(store.headers(SongPool.official).map((h) => h.id), ['o!_b']);
    });
  });
}
