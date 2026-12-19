import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/published_songs/db/open_native.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/published_songs/db/drift_published_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/db/song_from_rows.dart';
import 'package:harcapp_core/song_book/published_songs/db/song_pool_filter.dart';
import 'package:harcapp_core/song_book/db/song_rows.dart';
import 'package:harcapp_core/song_book/db/song_search_index.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/values/people/data.all.g.dart';
import 'package:harcapp_core/values/people/utils.dart';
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

  /// Baza z [official] i [hidden] w pamięci — szybka dla testów zapytań i FTS5.
  Future<DriftPublishedSongStore> storeOf(List<(String, Map<String, Object?>)> official, [List<(String, Map<String, Object?>)> hidden = const []]) async {
    final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.memory());
    await db.batch((Batch b) => insertPublishedSongs(b, db, [
      for(final (int i, (String id, Map<String, Object?> song)) in official.indexed) (Song.fromMap(id, song), i),
      for(final (int i, (String id, Map<String, Object?> song)) in hidden.indexed) (Song.fromMap(id, song), i),
    ]));
    final DriftPublishedSongStore store = DriftPublishedSongStore(() async => db);
    await store.load();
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
      expect(columns('song_index'), ['song_id', 'position', 'has_chords']);
      // Indeks FTS5 bez kopii tekstu: w `_content` tylko id piosenki i rodzaj
      // pola, słowa — tylko w indeksie.
      expect([for(final row in db.select("SELECT name FROM sqlite_master WHERE name LIKE 'song_search%' ORDER BY name")) row['name']],
          ['song_search', 'song_search_cleanup', 'song_search_config', 'song_search_content', 'song_search_data', 'song_search_docsize', 'song_search_idx']);
      expect(columns('song_search_content'), ['id', 'c1', 'c2']);
      expect(db.select('SELECT count(*) AS n FROM song_search WHERE words IS NOT NULL').first['n'], 0);
      expect({for(final row in db.select('SELECT DISTINCT kind FROM song_search')) row['kind']}, songSearchKindCodes.values.toSet());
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
          final song = Song.fromMap(id, _song('Piosenka $i'));
          final rows = songRows(song, position: i);
          b.insert(db.songs, rows.song);
          b.insert(db.songIndex, rows.index);
          b.insert(db.songFormats, songFormatRow(song));
        }
      });
      return db;
    }

    test('dokładnie id z przedrostkiem puli — jak SongPool.ofId', () async {
      final db = await dbOf(ids);
      for(final pool in [SongPool.official, SongPool.hidden]){
        expect([for(final song in await db.readSongs(pool)) song.header.id],
            [for(final id in ids) if(SongPool.ofId(id) == pool) id], reason: pool.name);
      }
      expect(() => songIdRange(SongPool.own), throwsArgumentError);
      expect(() => songInPool(db.songs.id, SongPool.own), throwsArgumentError);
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
        final songs = db.select(db.songs)..where((s) => songInPool(s.id, pool));
        expect(await plan(songs), contains('USING INDEX sqlite_autoindex_songs_1 (id>? AND id<?)'));
        final parts = db.select(db.songParts)..where((p) => songInPool(p.songId, pool));
        expect(await plan(parts), contains('USING PRIMARY KEY (song_id>? AND song_id<?)'));
      }
    });

    test('nagłówki, piosenki, osoby i szukanie każdej puli osobno', () async {
      final contrib = [{'person': {'name': 'Ala Kot'}, 'email_ref': null, 'user_key_ref': null}];
      final store = await storeOf(
        [('o!_a', _song('Ala', contribs: contrib)), ('o!_b', _song('Ala druga'))],
        [('oc!_c', _song('Ala ukryta', contribs: contrib))],
      );
      expect(store.headers(SongPool.official).map((h) => h.id), ['o!_a', 'o!_b']);
      expect(store.headers(SongPool.hidden).map((h) => h.id), ['oc!_c']);
      expect(store.header('oc!_c')!.pool, SongPool.hidden);
      expect((await store.songs(SongPool.official)).map((s) => s.id), ['o!_a', 'o!_b']);
      expect((await store.songs(SongPool.hidden)).map((s) => s.id), ['oc!_c']);
      expect((await store.contributorRefs(SongPool.official)).keys, ['o!_a']);
      expect((await store.contributorRefs(SongPool.hidden)).keys, ['oc!_c']);
      expect((await store.search('ala', pools: {SongPool.hidden})).keys, ['oc!_c']);
      expect((await store.search('ala', pools: {SongPool.official, SongPool.hidden})).keys,
          unorderedEquals(['o!_a', 'o!_b', 'oc!_c']));
      expect(await store.search('ala kot', pools: {SongPool.official}),
          {'o!_a': SongSearchMatch.contributor});
      expect(await store.search('ala', pools: const {}), isEmpty);
    });
  });

  group('szukanie (FTS5)', (){
    final List<(String, Map<String, Object?>)> official = [
      ('o!_wiatr', {
        ..._song('Wiatr wieje',
          parts: [_verse('', text: 'Płonie ognisko w lesie\nŻółw łzy roni\nGęśla śpiewa, koń rży')],
          contribs: [{'person': {'name': 'Ńina Ślęk'}, 'email_ref': null, 'user_key_ref': null}],
        ),
        'hid_titles': ['Inny wiatr', 'Hej, sokoły!'],
        'text_authors': ['Jan Żółwiński'],
        'composers': ['Anna Łąka'],
        'performers': ['Zespół Ćma'],
        'origins': [{'type': 'film', 'value': 'Źródło mocy'}],
      }),
      ('o!_zolw', _song('Żółw', parts: [_verse('', text: 'Tylko tekst')])),
      ('o!_morze', {..._song('Morze', parts: [_verse('', text: 'Ogniska nad morzem')]), 'performers': ['Wiatr Band']}),
    ];
    final List<(String, Map<String, Object?>)> hidden = [
      ('oc!_ukryta', {..._song('Ukryta'), 'hid_titles': ['Wiatraki']}),
    ];
    final Map<String, SongSearchFields> fields = {
      for(final (id, song) in [...official, ...hidden])
        id: SongSearchFields.of(Song.fromMap(id, song)),
    };

    late DriftPublishedSongStore store;
    setUpAll(() async => store = await storeOf(official, hidden));

    /// Wynik z bazy — sprawdzony z tym samym szukaniem w pamięci.
    Future<Map<String, SongSearchMatch>> search(String phrase) async {
      final String p = searchableWords(phrase);
      final got = await store.search(p, pools: {SongPool.official, SongPool.hidden});
      expect(got, {for(final MapEntry(:key, :value) in fields.entries) if(value.match(p) case final m?) key: m}, reason: phrase);
      return got;
    }

    test('polskie znaki nie mają znaczenia — ani w indeksie, ani we frazie', () async {
      for(final phrase in ['zolw', 'żółw', 'ŻÓŁW', 'zółw']){
        expect(await search(phrase), {'o!_zolw': SongSearchMatch.titleStart, 'o!_wiatr': SongSearchMatch.creators}, reason: phrase);
      }
      for(final phrase in ['lzy', 'łzy', 'gesla', 'Gęśla', 'kon rzy', 'koń rży', 'spiewa']){
        expect(await search(phrase), {'o!_wiatr': SongSearchMatch.text}, reason: phrase);
      }
      for(final phrase in ['cma', 'ćma', 'laka', 'Łąka']){
        expect(await search(phrase), {'o!_wiatr': SongSearchMatch.creators}, reason: phrase);
      }
      for(final phrase in ['zrodlo', 'źródło']){
        expect(await search(phrase), {'o!_wiatr': SongSearchMatch.origin}, reason: phrase);
      }
      for(final phrase in ['nina slek', 'Ńina Ślęk', 'slek']){
        expect(await search(phrase), {'o!_wiatr': SongSearchMatch.contributor}, reason: phrase);
      }
    });

    test('słowo od początku, nie ze środka', () async {
      for(final phrase in ['ogni', 'ognisk', 'Ognisk']){
        expect(await search(phrase), {'o!_wiatr': SongSearchMatch.text, 'o!_morze': SongSearchMatch.text}, reason: phrase);
      }
      for(final phrase in ['nisko', 'iatr', 'olw', 'orze']){
        expect(await search(phrase), isEmpty, reason: phrase);
      }
    });

    test('kilka słów: jedno po drugim, ostatnie od początku', () async {
      for(final phrase in ['płonie ognisko w', 'plonie ogn', 'Płonie, ognisko!', 'lesie żółw']){
        expect(await search(phrase), {'o!_wiatr': SongSearchMatch.text}, reason: phrase);
      }
      // Nie po kolei, bez spacji, z jednej wartości w drugą (tytuł → tytuł
      // ukryty, twórca → twórca).
      for(final phrase in ['ognisko lesie', 'plonieognisko', 'mamtemoc', 'wieje inny', 'zolwinski anna']){
        expect(await search(phrase), isEmpty, reason: phrase);
      }
    });

    test('początek tytułu — także każdego tytułu ukrytego', () async {
      for(final phrase in ['wiatr wieje', 'inny w', 'hej so', 'Hej, sokoły!']){
        expect((await search(phrase))['o!_wiatr'], SongSearchMatch.titleStart, reason: phrase);
      }
      for(final phrase in ['wieje', 'sokoly']){
        expect((await search(phrase))['o!_wiatr'], SongSearchMatch.title, reason: phrase);
      }
      expect((await search('wiatr inny')).containsKey('o!_wiatr'), isFalse);
    });

    test('kolejność trafień: tytuł od początku, tytuł, twórcy, pochodzenie, tekst, osoba', () async {
      expect(await search('wiat'), {
        'o!_wiatr': SongSearchMatch.titleStart,
        'oc!_ukryta': SongSearchMatch.titleStart,
        'o!_morze': SongSearchMatch.creators,
      });
      expect(await search('mocy'), {'o!_wiatr': SongSearchMatch.origin});
      expect(await search('tylko tekst'), {'o!_zolw': SongSearchMatch.text});
      expect(await search('morze'), {'o!_morze': SongSearchMatch.titleStart});
      expect(await search('morzem'), {'o!_morze': SongSearchMatch.text});
    });

    test('osoba z rejestru: cały adres, tylko w piosenkach bez innego trafienia', () async {
      // Osoba z rejestru z adresem; szuka się jej po imieniu i nazwisku.
      final registered = allRegisteredPeople.firstWhere((p) => p.emails.any((e) => normalizedEmail(e).isNotEmpty));
      final String name = registered.person.name;
      final String email = normalizedEmail(registered.emails.firstWhere((e) => normalizedEmail(e).isNotEmpty));
      expect(registeredEmailsMatching(searchableWords(name)), contains(email));
      final store = await storeOf([
        ('o!_imie', _song(name, contribs: [{'email_ref': email}])),
        ('o!_inna', _song('Inna', contribs: [{'email_ref': email}])),
        ('o!_obca', _song('Obca', contribs: [{'email_ref': 'x$email'}])),
      ], [('oc!_ukryta', _song('Ukryta', contribs: [{'email_ref': email}]))]);
      const SongSearchMatch contributor = SongSearchMatch.contributor;
      expect(await store.search(name, pools: {SongPool.official, SongPool.hidden}),
          {'o!_imie': SongSearchMatch.titleStart, 'o!_inna': contributor, 'oc!_ukryta': contributor});
      expect(await store.search(name, pools: {SongPool.hidden}), {'oc!_ukryta': contributor});
    });

    test('wiersze indeksu: wartość na wiersz, z id piosenki i rodzajem pola', (){
      final rows = songSearchRows('o!_wiatr', fields['o!_wiatr']!);
      expect([for(final (:songId, :kind, :words) in rows) (songId, kind, words)], [
        ('o!_wiatr', SongSearchMatch.title, 'wiatr wieje'),
        ('o!_wiatr', SongSearchMatch.title, 'inny wiatr'),
        ('o!_wiatr', SongSearchMatch.title, 'hej sokoly'),
        ('o!_wiatr', SongSearchMatch.creators, 'jan zolwinski'),
        ('o!_wiatr', SongSearchMatch.creators, 'anna laka'),
        ('o!_wiatr', SongSearchMatch.creators, 'zespol cma'),
        ('o!_wiatr', SongSearchMatch.origin, 'zrodlo mocy'),
        ('o!_wiatr', SongSearchMatch.text, 'plonie ognisko w lesie zolw lzy roni gesla spiewa kon rzy'),
        ('o!_wiatr', SongSearchMatch.contributor, 'nina slek'),
      ]);
      // Kody w pliku bazy stałe — zmiana wymaga nowego schematu.
      expect(songSearchKindCodes, {
        SongSearchMatch.title: 'title',
        SongSearchMatch.creators: 'creator',
        SongSearchMatch.origin: 'origin',
        SongSearchMatch.text: 'text',
        SongSearchMatch.contributor: 'contributor',
      });
    });

    test('fraza prosto z klawiatury: składnia FTS5 nie przejdzie', () async {
      final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.memory());
      addTearDown(db.close);
      await db.batch((Batch b) => insertPublishedSongs(b, db, [
        for(final (int i, (String id, Map<String, Object?> song)) in official.indexed) (Song.fromMap(id, song), i),
        for(final (int i, (String id, Map<String, Object?> song)) in hidden.indexed) (Song.fromMap(id, song), i),
      ]));
      Future<Map<String, SongSearchMatch>> raw(String phrase) =>
          searchSongIndex(db.songTables, phrase, pools: const {SongPool.official, SongPool.hidden});
      Map<String, SongSearchMatch> inMemory(String phrase) => {
        for(final MapEntry(:key, :value) in fields.entries)
          if(value.match(searchableWords(phrase)) case final m?) key: m,
      };
      for(final phrase in [
        '"', '""', 'a"b', '"wiatr', 'wiatr"', '*', 'ogni*', '**', '^', '^wiatr', '-', '-wiatr', 'wiatr -wieje',
        'OR', 'wiatr OR morze', 'AND', 'wiatr AND wieje', 'NOT', 'wiatr NOT morze', 'NEAR', 'NEAR(wiatr morze)',
        'words:wiatr', 'song_id:o', 'kind:title', '{words}: wiatr', '(wiatr)', 'wiatr + wieje', ':', "'", r'\',
        'a' * 10000, List.filled(2000, 'wiatr').join(' '), '${'ż' * 3000} ${'"' * 3000}',
      ]){
        expect(await raw(phrase), inMemory(phrase), reason: phrase.length > 40? '${phrase.substring(0, 40)}…': phrase);
      }
      expect(await raw('wiatr OR morze'), isEmpty);
      expect(await raw('ogni*'), {'o!_wiatr': SongSearchMatch.text, 'o!_morze': SongSearchMatch.text});
      expect(await raw('words:wiatr'), isEmpty);
      expect(await raw('^wiatr'), await raw('wiatr'));
      for(final phrase in ['', ' ', '"', '*', '^', '-', ':', ' \n\t ']){
        expect(await raw(phrase), isEmpty, reason: phrase);
      }
    });
  });

  group('litery spoza polskiego', (){
    test('składane do ASCII w indeksie i we frazie — jak w pamięci', () async {
      final List<(String, Map<String, Object?>)> songs = [
        ('o!_skal', _song('Skål')),
        ('o!_cechomor', {..._song('Mezi horami'), 'performers': ['Čechomor']}),
        ('o!_rainbow', {..._song('Over the Rainbow'), 'performers': ['Israel Kamakawiwoʻole']}),
        ('o!_bjorn', {..._song('Ærø Straße'), 'text_authors': ['Bjørn Þórsson'], 'composers': ['Ōtsuka Jalapeño Žižek']}),
        ('o!_polskie', _song('Zażółć gęślą jaźń', parts: [_verse('', text: 'ĄĆĘŁŃÓŚŹŻ')])),
      ];
      final store = await storeOf(songs);
      final Map<String, SongSearchFields> fields = {
        for(final (id, song) in songs)
          id: SongSearchFields.of(Song.fromMap(id, song)),
      };
      Future<Map<String, SongSearchMatch>> search(String phrase) async {
        final got = await store.search(phrase, pools: {SongPool.official});
        expect(got, {for(final MapEntry(:key, :value) in fields.entries) if(value.match(searchableWords(phrase)) case final m?) key: m}, reason: phrase);
        return got;
      }
      for(final phrase in ['skal', 'Skål', 'SKÅL', 'skÅ']){
        expect(await search(phrase), {'o!_skal': SongSearchMatch.titleStart}, reason: phrase);
      }
      for(final phrase in ['cechomor', 'Čechomor', 'ČECHOMOR']){
        expect(await search(phrase), {'o!_cechomor': SongSearchMatch.creators}, reason: phrase);
      }
      for(final phrase in ['kamakawiwoole', 'Kamakawiwoʻole', "Kamakawiwo'ole", 'israel kamakawiwo']){
        expect(await search(phrase), {'o!_rainbow': SongSearchMatch.creators}, reason: phrase);
      }
      for(final phrase in ['aero strasse', 'Ærø Straße', 'AERO']){
        expect(await search(phrase), {'o!_bjorn': SongSearchMatch.titleStart}, reason: phrase);
      }
      for(final phrase in ['bjorn thorsson', 'otsuka jalapeno zizek', 'Žižek']){
        expect(await search(phrase), {'o!_bjorn': SongSearchMatch.creators}, reason: phrase);
      }
      for(final phrase in ['zazolc gesla jazn', 'ZAŻÓŁĆ GĘŚLĄ JAŹŃ', 'zażółć']){
        expect(await search(phrase), {'o!_polskie': SongSearchMatch.titleStart}, reason: phrase);
      }
      for(final phrase in ['acelnoszz', 'ąćęłńóśźż', 'ĄĆĘŁŃÓŚŹŻ']){
        expect(await search(phrase), {'o!_polskie': SongSearchMatch.text}, reason: phrase);
      }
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
        'o!_refren_spiewany': (_song('H', refren: _verse('C'), parts: [_verse(''), {'refren': 1}]), true),
        'o!_refren_bez_chwytow': (_song('I', refren: _verse(' '), parts: [{'refren': 2}]), false),
      };
      final store = await storeOf([for(final e in cases.entries) (e.key, e.value.$1)]);
      for(final MapEntry(key: id, value: (song, expected)) in cases.entries){
        expect(store.header(id)!.hasChords, expected, reason: id);
        expect(Song.fromMap(id, song).header.hasChords, expected, reason: id);
        expect((await store.song(id))!.content.hasChords, expected, reason: id);
      }
      // Refren zero razy: w Dart bez chwytów, a do bazy nie wejdzie (CHECK
      // `times >= 1` — w śpiewniku najmniej 1).
      final zeroTimes = _song('G', refren: _verse('C'), parts: [_verse(''), {'refren': 0}]);
      expect(Song.fromMap('o!_refren_zero_razy', zeroTimes).header.hasChords, isFalse);
      await expectLater(PublishedSongsDbFile.build(PublishedSongsYaml([('o!_refren_zero_razy', zeroTimes)], const []), newDbPath()),
          throwsA(isA<SqliteException>()));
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
        'add_pers': [{'person': {'name': 'Ala', 'srodowisko': {'custom': 'Gdzieś', 'hideOrg': false}}, 'email_ref': 'ala@x.pl'}],
        'parts': [_verse('a')],
      });
    });

    test('osoba dodająca: adres i osoba bez poprawek', () async {
      final String builtPath = newDbPath();
      await PublishedSongsDbFile.build(PublishedSongsYaml(<(String, Map<String, Object?>)>[('o!_x', _song('X', contribs: <Map<String, Object?>>[
        <String, Object?>{'person': <String, Object?>{'name': 'Ala', 'rankHarc': 'ZhpHOd', 'druzyna': '1 DH', 'srodowisko': <String, Object?>{'hufiecSlug': 'x', 'hideOrg': true}, 'comment': 'c'}, 'email_ref': 'ala@x.pl', 'user_key_ref': 'k'},
        <String, Object?>{'email_ref': 'jan@x.pl', 'user_key_ref': null},
      ]))], const <(String, Map<String, Object?>)>[]), builtPath);
      final PublishedSongsDb appDb = await openPublishedSongsDb(_Asset(File(builtPath).readAsBytesSync()), path: newDbPath());
      final DriftPublishedSongStore store = DriftPublishedSongStore(() async => appDb);
      await store.load();
      addTearDown(store.close);
      final Map<String, Object?> songMap = (jsonDecode(jsonEncode((await store.song('o!_x'))!.toMap())) as Map<Object?, Object?>).cast<String, Object?>();
      expect(songMap['add_pers'], <Map<String, Object?>>[
        <String, Object?>{'person': <String, Object?>{'name': 'Ala', 'rankHarc': 'ZhpHOd', 'rankInstr': null, 'druzyna': '1 DH', 'srodowisko': <String, Object?>{'hufiecSlug': 'x', 'hideOrg': true}, 'comment': 'c'}, 'email_ref': 'ala@x.pl', 'user_key_ref': 'k'},
        <String, Object?>{'email_ref': 'jan@x.pl', 'user_key_ref': null},
      ]);
    });

    test('adres osoby dodającej nie w postaci normalizedEmail — błąd', () async {
      Future<void> withEmail(String? email) => build(_song('X', contribs: [
        {'email_ref': 'jan@x.pl'},
        {'person': {'name': 'Ala'}, 'email_ref': email},
      ]));
      for(final email in [' ala@x.pl', 'ala@x.pl ', 'Ala@x.pl', 'ala@X.PL', 'ala@x.pl\u00a0', 'Ąla@x.pl', '', ' '])
        await expectLater(withEmail(email), rejects('add_pers[1].email_ref'), reason: email);
      await withEmail('ala@x.pl');
      await withEmail('ąla@x.pl');
      await withEmail(null);
    });
  });

  group('spójność bazy', (){
    /// Piosenka [id] (refren, zwrotka, osoba dodająca) na pierwszym miejscu puli.
    (Song, int) songOf(String id, String title) => (Song.fromMap(id, _song(title,
      refren: _verse('C'), parts: [_verse('a'), {'refren': 1}],
      contribs: [{'person': {'name': 'Ala'}, 'email_ref': null, 'user_key_ref': null}],
    )), 0);

    /// FTS5 sprawdza swój indeks; zepsuty — wyjątek.
    Future<void> integrityCheck(PublishedSongsDb db) => db.customStatement(
      "INSERT INTO song_search (song_search, rank) VALUES ('integrity-check', 0)",
    );

    /// Baza z jedną piosenką `o!_x` (refren, zwrotka, osoba dodająca).
    Future<PublishedSongsDb> dbWithSong() async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      addTearDown(db.close);
      await db.batch((b) => insertPublishedSongs(b, db, [songOf('o!_x', 'X')]));
      return db;
    }

    Future<int> count(PublishedSongsDb db, String table) async =>
        (await db.customSelect('SELECT count(*) AS n FROM $table').getSingle()).read<int>('n');

    Future<int> searchRowsOf(PublishedSongsDb db, String songId) async =>
        (await db.customSelect('SELECT count(*) AS n FROM song_search WHERE song_id = ?', variables: [Variable(songId)]).getSingle()).read<int>('n');

    test('klucze obce włączone przy każdym otwarciu — także kopii w apce', () async {
      final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.memory());
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA foreign_keys').getSingle()).data.values.single, 1);

      final String builtPath = newDbPath();
      await PublishedSongsDbFile.build(PublishedSongsYaml([('o!_x', _song('X'))], const []), builtPath);
      final PublishedSongsDb appDb = await openPublishedSongsDb(_Asset(File(builtPath).readAsBytesSync()), path: newDbPath());
      addTearDown(appDb.close);
      expect((await appDb.customSelect('PRAGMA foreign_keys').getSingle()).data.values.single, 1);
    });

    test('usunięcie piosenki usuwa jej części, osoby i indeks', () async {
      final db = await dbWithSong();
      for(final table in ['song_index', 'song_parts', 'song_contributors', 'song_search']){
        expect(await count(db, table), greaterThan(0), reason: table);
      }
      await db.delete(db.songs).go();
      for(final table in ['song_index', 'song_parts', 'song_contributors', 'song_search']){
        expect(await count(db, table), 0, reason: table);
      }
      await integrityCheck(db);
    });

    test('usunięcie i podmiana piosenki sprzątają jej wiersze szukania', () async {
      final db = await dbWithSong();
      await db.batch((b) => insertPublishedSongs(b, db, [songOf('o!_y', 'Y')]));
      expect(await searchRowsOf(db, 'o!_x'), greaterThan(0));
      final int yRows = await searchRowsOf(db, 'o!_y');

      // Wprost w SQL, bez Drifta.
      await db.customStatement("DELETE FROM songs WHERE id = 'o!_x'");
      expect(await searchRowsOf(db, 'o!_x'), 0);
      expect(await searchRowsOf(db, 'o!_y'), yRows);
      await integrityCheck(db);

      // INSERT OR REPLACE: stara piosenka usunięta razem z wierszami
      // (kaskada i wyzwalacz), nowe wiersze wstawia piszący.
      final SongRows y2 = songRows(songOf('o!_y', 'Nowy tytuł').$1, position: 0);
      await db.batch((b){
        b.insert(db.songs, y2.song, mode: InsertMode.insertOrReplace);
        b.insert(db.songIndex, y2.index);
        b.insertAll(db.songParts, y2.parts);
        b.insertAll(db.songContributors, y2.contributors);
        insertSongSearchRows(b, y2.search);
      });
      expect(await searchRowsOf(db, 'o!_y'), yRows);
      await integrityCheck(db);
      final hits = await searchSongIndex(db.songTables, 'y', pools: {SongPool.official});
      expect(hits, isEmpty);
      expect(await searchSongIndex(db.songTables, 'nowy', pools: {SongPool.official}),
          {'o!_y': SongSearchMatch.titleStart});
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
      await expectLater(insert(SongPartKind.refrenRepeat, times: 0), fails);
      await expectLater(insert(SongPartKind.refrenRepeat, times: -1), fails);
      await insert(SongPartKind.verse, text: 'x', chords: 'a', shift: false);
      await db.customStatement("DELETE FROM song_parts WHERE song_id = 'o!_x' AND position = 10");
      await insert(SongPartKind.refrenRepeat, times: 1);
      // Rodzaj spoza `SongPartKind` — CASE bez ELSE dałby NULL i przepuścił.
      await expectLater(db.customStatement(
        "INSERT INTO song_parts (song_id, position, kind, times) VALUES ('o!_x', 11, 'chorus', 1)",
      ), fails);
      await expectLater(db.customStatement(
        "INSERT INTO song_parts (song_id, position, kind, text, chords, shift) VALUES ('o!_x', 11, 'bridge', 'x', 'a', 0)",
      ), fails);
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

    const List<SongFormatRow> column = [SongFormatRow(songId: 'o!_a', name: 'column', version: 1)];

    Matcher brokenSong(String id, String message) => throwsA(isA<FormatException>()
        .having((e) => e.message, 'message', allOf(startsWith('$id: '), contains(message))));

    test('powtórzenie refrenu bez refrenu', (){
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', 0), repeat('o!_a', 1)], const [], column),
          brokenSong('o!_a', 'powtórzenie refrenu bez refrenu'));
    });

    test('drugi refren', (){
      expect(() => songsFromRows([song('o!_a')], [
        verse('o!_a', 0, kind: SongPartKind.refren), verse('o!_a', 1, kind: SongPartKind.refren), repeat('o!_a', 2),
      ], const [], column), brokenSong('o!_a', 'drugi refren'));
    });

    test('brak kolumny wymaganej przez rodzaj części', (){
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', 0, text: null)], const [], column),
          brokenSong('o!_a', 'niezgodne z rodzajem „verse”'));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', 0, times: 2)], const [], column),
          brokenSong('o!_a', 'niezgodne z rodzajem „verse”'));
      expect(() => songsFromRows([song('o!_a')], [
        const SongPartRow(songId: 'o!_a', position: 0, kind: SongPartKind.refrenRepeat),
      ], const [], column), brokenSong('o!_a', 'niezgodne z rodzajem „refrenRepeat”'));
    });

    test('zła lista napisów, niepełna osoba dodająca, osoba nie jako mapa', (){
      expect(() => songsFromRows([song('o!_a', performers: '{"a": 1}')], const [], const [], column), brokenSong('o!_a', 'lista napisów'));
      expect(() => songsFromRows([song('o!_a', performers: '[1]')], const [], const [], column), brokenSong('o!_a', 'lista napisów'));
      expect(() => songsFromRows([song('o!_a', performers: 'nie json')], const [], const [], column), throwsA(isA<FormatException>()
          .having((e) => e.message, 'message', startsWith('o!_a: '))));
      expect(() => songsFromRows([song('o!_a', contributorEmail: 'ala@x.pl')], const [], const [], column), brokenSong('o!_a', 'niepełne'));
      expect(() => songsFromRows([song('o!_a')], const [], [
        const SongContributorRow(songId: 'o!_a', position: 0, person: '[1]'),
      ], column), brokenSong('o!_a', 'to nie mapa'));
    });

    test('w apce: nagłówek do spisu, a treść — czytelny błąd', () async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      final song = Song.fromMap('o!_a', _song('A', parts: [_verse('a')]));
      final rows = songRows(song, position: 0);
      await db.batch((b){
        b.insert(db.songs, rows.song);
        b.insert(db.songIndex, rows.index);
        b.insert(db.songFormats, songFormatRow(song));
        b.insert(db.songParts, SongPartsCompanion.insert(songId: 'o!_a', position: 0, kind: SongPartKind.refrenRepeat, times: const Value(1)));
      });
      final store = DriftPublishedSongStore(() async => db);
      await store.load();
      addTearDown(store.close);
      expect(store.header('o!_a')!.title, 'A');
      expect(store.errors, isEmpty);
      await expectLater(store.song('o!_a'), throwsA(isA<FormatException>()
          .having((e) => e.message, 'message', 'o!_a: powtórzenie refrenu bez refrenu')));
    });

    test('nagłówek nie do odczytania — w errors, reszta spisu jest', () async {
      final db = PublishedSongsDb(NativeDatabase.memory());
      await db.batch((b){
        for(final (i, id) in ['o!_a', 'o!_b'].indexed){
          final rows = songRows(Song.fromMap(id, _song(id)), position: i);
          b.insert(db.songs, rows.song);
          b.insert(db.songIndex, rows.index);
        }
      });
      await (db.update(db.songs)..where((s) => s.id.equals('o!_a'))).write(const SongsCompanion(tags: Value('zepsute')));
      final store = DriftPublishedSongStore(() async => db);
      await store.load();
      addTearDown(store.close);
      expect(store.errors, ['o!_a']);
      expect(store.headers(SongPool.official).map((h) => h.id), ['o!_b']);
    });
  });
}
