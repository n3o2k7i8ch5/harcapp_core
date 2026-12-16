import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/parse_song.dart';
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
    test('kolumna na pole, bez JSON-a całej piosenki, puli i „czy ma chwyty”', (){
      final Database db = sqlite3.open(PublishedSongsYaml.dbFile, mode: OpenMode.readOnly);
      addTearDown(db.close);
      final List<String> columns = [
        for(final table in ['songs', 'song_parts', 'song_contributors'])
          for(final row in db.select('PRAGMA table_info($table)')) '$table.${row['name']}:${row['type']}',
      ];
      for(final gone in ['songs.meta_map', 'songs.body', 'songs.pool', 'songs.has_chords'])
        expect(columns.where((c) => c.startsWith('$gone:')), isEmpty, reason: gone);
      expect(columns.where((c) => c.endsWith(':BLOB')), isEmpty);
    });
  });

  group('pula z przedrostka id', (){
    test('warunek SQL: przedrostek dosłownie, `_` to nie dowolny znak', (){
      final Database db = sqlite3.openInMemory();
      addTearDown(db.close);
      db.execute('CREATE TABLE songs (id TEXT)');
      for(final id in ['o!_a', 'oc!_b', 'o!xa', 'o!', 'Xo!_a', 'oc!xb', 'o!_oc!_c'])
        db.execute('INSERT INTO songs VALUES (?)', [id]);
      List<String> ids(SongPool pool) =>
          [for(final row in db.select('SELECT id FROM songs WHERE ${publishedSongPoolSql(pool)} ORDER BY id')) row['id'] as String];
      expect(ids(SongPool.official), ['o!_a', 'o!_oc!_c']);
      expect(ids(SongPool.hidden), ['oc!_b']);
      expect(() => publishedSongPoolSql(SongPool.own), throwsArgumentError);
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

  group('„czy ma chwyty” z części', (){
    test('jak SongText.hasChords: odstępy to brak chwytów, refren tylko śpiewany', () async {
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

    test('odstęp w SQL to dokładnie odstęp dla String.trim (cały BMP)', (){
      final Database db = sqlite3.openInMemory();
      addTearDown(db.close);
      db.execute('CREATE TABLE songs (id INTEGER)');
      db.execute('CREATE TABLE song_parts (song_id INTEGER PRIMARY KEY, kind TEXT, chords TEXT, times INTEGER)');
      final insertSong = db.prepare('INSERT INTO songs VALUES (?)');
      final insertPart = db.prepare("INSERT INTO song_parts VALUES (?, '${SongPartKind.verse.name}', ?, NULL)");
      db.execute('BEGIN');
      for(int c=1; c<=0xFFFF; c++){
        if(c >= 0xD800 && c <= 0xDFFF) continue;
        insertSong.execute([c]);
        insertPart.execute([c, String.fromCharCode(c)]);
      }
      db.execute('COMMIT');
      insertSong.close();
      insertPart.close();
      final List<int> differ = [
        for(final row in db.select('SELECT id, $publishedSongHasChordsSql AS has_chords FROM songs'))
          if((row['has_chords'] == 1) != String.fromCharCode(row['id'] as int).trim().isNotEmpty) row['id'] as int,
      ];
      expect(differ, isEmpty);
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
}
