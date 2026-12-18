import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart';
import 'package:harcapp_core/song_book/own_songs/own_song_json.dart';
import 'package:harcapp_core/song_book/own_songs/db/drift_own_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/published_songs/db/drift_published_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/db/song_search_index.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/values/people/data.all.g.dart';
import 'package:harcapp_core/values/people/utils.dart';

import 'own_songs_fixture.dart';
import 'published_songs_fixture.dart';

class _Asset implements BundledDbAsset{
  final Uint8List bytes;
  _Asset(this.bytes);
  @override
  Future<String?> version() async => 'v1';
  @override
  Future<Uint8List> load() async => bytes;
}

String _ownSongJson(String title, {String text = 'tekst', List<Map> contribs = const []}) => jsonEncode({
  'title': title,
  'text_authors': ['Ja'],
  'add_pers': contribs,
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

SongSearchFields _fieldsOf(Map song, {String id = 'o!_x'}){
  return SongSearchFields.of(Song.fromMap(id, song));
}

Future<void> main() async {

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final List<PublishedSongEntry> entries = await publishedSongEntries();
  final Map<String, SongSearchFields> fields = {
    for(final e in entries) e.id: _fieldsOf(e.song, id: e.id),
  };

  /// Wyniki szukania w pamięci — wzorzec dla bazy.
  Map<String, SongSearchMatch> inMemory(String searchablePhrase, {Set<SongPool>? pools}){
    final Set<String> registered = registeredEmailsMatching(searchablePhrase);
    return {
      for(final e in entries)
        if(pools == null || pools.contains(SongPool.ofId(e.id)))
          if(fields[e.id]!.match(searchablePhrase, registeredEmails: registered) case final match?)
            e.id: match,
    };
  }

  // Fraza z danych: pierwsza piosenka, która ją ma.
  String firstOf(Iterable<String?> candidates) => candidates.whereType<String>().first;

  final String hiddenTitle = firstOf([
    for(final e in entries) if(e.song['hid_titles'] case [final String t, ...]) t,
  ]);
  final String origin = firstOf([
    for(final e in entries) if(e.song['origins'] case [{'value': final String v}, ...]) v,
  ]);
  final String author = firstOf([
    for(final e in entries) if(e.song['text_authors'] case [final String a, ...]) a,
  ]);
  // Imię zapisane w piosence, bez adresu — tej osoby nie ma w rejestrze.
  final String unregisteredName = firstOf([
    for(final e in entries)
      for(final ref in (e.song['add_pers'] as List?) ?? [])
        if(ref case {'person': {'name': final String name}, 'email_ref': null})
          if(registeredEmailsMatching(searchableWords(name)).isEmpty) name,
  ]);
  // Osoba z rejestru, którą piosenka wskazuje samym adresem — jej imienia
  // w piosence nie ma.
  final String registeredName = firstOf([
    for(final e in entries)
      for(final ref in (e.song['add_pers'] as List?) ?? [])
        if(ref case {'email_ref': final String email} when ref['person'] == null)
          registeredPersonByEmail(email)?.person.name,
  ]);
  // Słowa z dwóch linii piosenki.
  final String acrossLines = firstOf([
    for(final e in entries)
      if(SongContent.fromSongMap(e.song).text.split('\n') case [final String a, final String b, ...] when a.trim().isNotEmpty && b.trim().isNotEmpty)
        '${a.split(' ').last}\n${b.split(' ').first}',
  ]);

  // Frazy z całego śpiewnika: tytuły i ich początki, słowa i ich początki,
  // kilka słów z ostatnim uciętym, środki słów, twórcy, pochodzenie, osoby —
  // do tego polskie znaki i znaki składni FTS5.
  final List<String> phrases = [
    'a', 'z', 'a C G', 'ala', 'shrek', 'kraina lodu', 'baden', 'harcerz', 'wiatr',
    hiddenTitle, hiddenTitle.substring(1), origin, author, acrossLines,
    unregisteredName, registeredName, '%', '_', 'x_y', '"', 'a"b', 'ogni*', 'a OR b', 'NEAR', '^', '-x',
    'żółw', 'zolw', 'łzy', 'lzy', 'źródło', 'ŻÓŁTY', 'ćma', 'gęś', 'pieśń', 'ąę', 'ść', "don't", 'dont', "rock'n'roll",
    'Skål', 'skal', 'Čechomor', 'cechomor', 'Kamakawiwoʻole', 'kamakawiwoole', 'å', 'č', 'ö', 'ß', 'Æ',
    for(final (i, e) in entries.indexed)
      if(i % 8 == 0) ...[
        if(e.song['title'] case final String title) ...[title, if(title.length > 4) title.substring(0, title.length ~/ 2)],
        for(final t in (e.song['hid_titles'] as List?) ?? const []) '$t',
        for(final a in (e.song['performers'] as List?) ?? const []) '$a',
        if(SongContent.fromSongMap(e.song).text.split(RegExp(r'\s+')) case final words when words.length > 12) ...[
          words[3],
          '${words[5]} ${words[6]} ${words[7].substring(0, (words[7].length + 1) ~/ 2)}',
          words[9].substring(0, (words[9].length + 1) ~/ 2),
          words[11].substring(1),
        ],
      ],
  ];

  group('SongSearchFields', (){

    test('searchableWords: małe litery bez polskich znaków, słowa rozdzielone spacją', (){
      expect(searchableWords('Żółw, ŁZY i ŹRÓDŁO — Gęśla; Ćma, Koń, Pieśń.'), 'zolw lzy i zrodlo gesla cma kon piesn');
      expect(searchableWords('ąćęłńóśźż ĄĆĘŁŃÓŚŹŻ'), 'acelnoszz acelnoszz');
      expect(searchableWords("  Don't\tstop\n\nrock'n'roll  "), 'dont stop rocknroll');
      expect(searchableWords('Biało-czerwona/x_y (1944) "a"*'), 'bialo czerwona x y 1944 a');
      // Ogonek zapisany osobnym znakiem łączącym.
      expect(searchableWords('z\u0307o\u0301lw'), 'zolw');
      expect(searchableWords(' \n :- \u00a0'), '');
      // Litery spoza polskiego — wielkie i małe — w ASCII, ʻokina nie dzieli słowa.
      expect(searchableWords('Skål ČECHOMOR Kamakawiwoʻole'), 'skal cechomor kamakawiwoole');
      expect(searchableWords('Ærø Straße ẞ Bjørn Þór Œuvre Đorđe Ħal ŁÓDŹ İstanbul ﬁn ı'),
          'aero strasse ss bjorn thor oeuvre dorde hal lodz istanbul fin i');
      expect(searchableWords('åäâāçôõÔÕķčÉÁÍÓÚñöüýřěžš'), 'aaaacooookceaiounouyrezs');
      expect(searchableWords('Lili⁸ x²'), 'lili8 x2');
      // Cyrylica zostaje (bez transliteracji), małymi literami.
      expect(searchableWords('Катюша, ВОЙНА'), 'катюша война');
      // Słowa z liter i cyfr, rozdzielone jedną spacją — tak samo dzieli je
      // tokenizer `ascii` w bazie.
      final RegExp words = RegExp(r'^([\p{L}\p{N}]+( [\p{L}\p{N}]+)*)?$', unicode: true);
      for(final f in fields.values)
        for(final value in [...f.titles, ...f.creators, ...f.origins, ...f.contributorNames, f.text])
          expect(words.hasMatch(value), isTrue, reason: value);
      // Cały śpiewnik i rejestr osób: po ujednoliceniu same litery ASCII
      // i cyrylica (celowo bez transliteracji). Litera spoza tabeli
      // składania wyjdzie tu, zanim ktoś jej nie znajdzie.
      final RegExp unfolded = RegExp(r'[^a-z0-9 \u0400-\u04FF]');
      expect({
        for(final f in fields.values)
          for(final value in [...f.titles, ...f.creators, ...f.origins, ...f.contributorNames, f.text])
            for(final m in unfolded.allMatches(value)) m[0],
        for(final entry in allRegisteredPeople)
          for(final m in unfolded.allMatches(searchableWords(entry.person.name))) m[0],
      }, isEmpty);
    });

    test('słowa jedno po drugim, ostatnie od początku', (){
      expect(containsSearchPhrase('plonie ognisko w lesie', 'ogni'), isTrue);
      expect(containsSearchPhrase('plonie ognisko w lesie', 'plonie ognisko w le'), isTrue);
      expect(containsSearchPhrase('plonie ognisko w lesie', 'plonie'), isTrue);
      expect(containsSearchPhrase('plonie ognisko w lesie', 'nisko'), isFalse);
      expect(containsSearchPhrase('plonie ognisko w lesie', 'plonie w'), isFalse);
      expect(containsSearchPhrase('plonie ognisko w lesie', 'plonie ogni w'), isFalse);
      expect(containsSearchPhrase('plonie ognisko', 'plonieognisko'), isFalse);
    });

    test('osoba z rejestru po adresie, imię z piosenki po imieniu', (){
      final f = _fieldsOf({
        'title': 'X',
        'add_pers': [
          {'person': {'name': 'Ala Kot'}, 'email_ref': null},
          {'email_ref': ' Jan@X.pl '},
        ],
        'parts': [],
      });
      expect(f.contributorEmails, {'jan@x.pl'});
      expect(f.match('ala kot'), SongSearchMatch.contributor);
      expect(f.match('kot'), SongSearchMatch.contributor);
      expect(f.match('alakot'), isNull);
      expect(f.match('jan'), isNull);
      expect(f.match('jan', registeredEmails: {'jan@x.pl'}), SongSearchMatch.contributor);
      expect(f.match('jan', registeredEmails: {'an@x.pl'}), isNull);
    });

    test('kolejność trafień', (){
      final f = _fieldsOf({
        'title': 'Wiatr wieje',
        'hid_titles': ['Inny wiatr'],
        'text_authors': ['Morski'],
        'parts': [{'text': 'Fale\nmorskie', 'chords': '', 'shift': false}],
      });
      expect(f.match('wiatr'), SongSearchMatch.titleStart);
      expect(f.match('inny'), SongSearchMatch.titleStart);
      expect(f.match('wieje'), SongSearchMatch.title);
      expect(f.match('morski'), SongSearchMatch.creators);
      expect(f.match('fale morskie'), SongSearchMatch.text);
      expect(f.match('wiatr wie'), SongSearchMatch.titleStart);
      expect(f.match('wie'), SongSearchMatch.title);
      expect(f.match('morsk'), SongSearchMatch.creators);
      expect(f.match('falemorskie'), isNull);
      expect(f.match('iatr'), isNull);
      // Pusta fraza nic nie znajduje — jak w bazie.
      expect(f.match(''), isNull);
    });

    test('twórcy przed pochodzeniem', (){
      final f = _fieldsOf({
        'title': 'X',
        'performers': ['Shrek Band'],
        'origins': [{'type': 'animation', 'value': 'Shrek'}],
        'parts': [],
      });
      expect(f.match('shrek'), SongSearchMatch.creators);
    });

    test('pochodzenie szukane tak, jak widać je na ekranie', (){
      final f = _fieldsOf({
        'title': 'X',
        'origins': [
          {'type': 'animation', 'value': ' Shrek '},
          {'type': 'nieznany', 'value': 'Kraina lodu'},
          {'type': 'film', 'value': '  '},
        ],
        'parts': [],
      });
      expect(f.origins, ['shrek']);
      expect(f.match('shrek'), SongSearchMatch.origin);
      expect(f.match('kraina'), isNull);
    });
  });

  group('filterAndRankSongs', (){

    // Kolejność spisu: a, b, c, d, e.
    final List<SongHeader> songs = [
      for(final (id, tags) in [('a', ['ognisko']), ('b', ['ognisko', 'religijne']), ('c', <String>[]), ('d', ['religijne']), ('e', ['ognisko'])])
        SongHeader(id: 'o!_$id', title: id, tags: tags),
    ];
    List<String> idsOf(List<SongHeader> songs) => [for(final song in songs) song.id];
    bool ognisko(SongHeader song) => songHasTags(song, ['ognisko']);

    test('bez frazy i filtra — wszystkie, w kolejności spisu, bez pytania bazy', () async {
      bool called = false;
      final List<SongHeader> result = await filterAndRankSongs(
        songs,
        phrase: ' :- ',
        findMatches: (_) async {
          called = true;
          return {};
        },
      );
      expect(called, isFalse);
      expect(idsOf(result), idsOf(songs));
      expect(identical(result, songs), isFalse);
    });

    test('trafienia grupami wg dopasowania, w grupie — kolejność spisu', () async {
      final Map<String, SongSearchMatch> hits = {
        'o!_e': SongSearchMatch.contributor,
        'o!_d': SongSearchMatch.titleStart,
        'o!_c': SongSearchMatch.text,
        'o!_b': SongSearchMatch.text,
        'o!_a': SongSearchMatch.titleStart,
      };
      final result = await filterAndRankSongs(songs, phrase: 'ognisko', findMatches: (_) async => hits);
      expect(idsOf(result), ['o!_a', 'o!_d', 'o!_b', 'o!_c', 'o!_e']);
    });

    test('piosenki bez trafienia wypadają', () async {
      expect(
        idsOf(await filterAndRankSongs(songs, phrase: 'x', findMatches: (_) async => {'o!_c': SongSearchMatch.creators})),
        ['o!_c'],
      );
      expect(await filterAndRankSongs(songs, phrase: 'x', findMatches: (_) async => {}), isEmpty);
    });

    test('sam filtr: przepuszczone, w kolejności spisu, bez pytania bazy', () async {
      bool called = false;
      final result = await filterAndRankSongs(
        songs,
        filter: ognisko,
        findMatches: (_) async {
          called = true;
          return {};
        },
      );
      expect(called, isFalse);
      expect(idsOf(result), ['o!_a', 'o!_b', 'o!_e']);
    });

    test('fraza i filtr razem', () async {
      final Map<String, SongSearchMatch> hits = {
        'o!_a': SongSearchMatch.text,
        'o!_d': SongSearchMatch.titleStart, // Bez tagu.
        'o!_e': SongSearchMatch.title,
      };
      final result = await filterAndRankSongs(
        songs,
        phrase: 'ognisko',
        filter: ognisko,
        findMatches: (_) async => hits,
      );
      expect(idsOf(result), ['o!_e', 'o!_a']);
    });

  });

  group('szukanie w bazie', (){
    late Directory tmp;
    late DriftPublishedSongStore store;

    setUpAll(() async {
      tmp = Directory.systemTemp.createTempSync('song_search_');
      store = DriftPublishedSongStore.fromAsset(
        _Asset(File(PublishedSongsYaml.dbFile).readAsBytesSync()),
        path: '${tmp.path}/songs.db',
      );
      await store.load();
    });
    tearDownAll(() async {
      await store.close();
      tmp.deleteSync(recursive: true);
    });

    test('to samo co w pamięci, z poziomem trafienia — frazy z całego śpiewnika', () async {
      expect(phrases.length, greaterThan(1000));
      for(final phrase in phrases.map(searchableWords).toSet().where((p) => p.isNotEmpty)){
        final got = await store.search(phrase,
          pools: {SongPool.official, SongPool.hidden},
        );
        expect(got, inMemory(phrase), reason: phrase);
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('frazy z danych coś znajdują, każda na swoim poziomie', () async {
      Future<SongSearchMatch?> best(String phrase) async {
        final p = searchableWords(phrase);
        final got = await store.search(p, pools: {SongPool.official, SongPool.hidden});
        return got.values.fold<SongSearchMatch?>(null, (a, b) => a == null || b.index < a.index? b: a);
      }
      expect(await best(hiddenTitle), SongSearchMatch.titleStart);
      expect(await best(origin), isNotNull);
      expect(await best(author), isNotNull);
      expect(await best(acrossLines), isNotNull);
      expect(await best(unregisteredName), isNotNull);
      expect(await best(registeredName), isNotNull);
    });

    test('litery spoza polskiego: fraza w ASCII znajduje zapis z literą', () async {
      // Piosenki z danych: ta, w której pole ma dokładnie taki zapis.
      List<String> idsWith(String spelling) => [
        for(final e in entries)
          if(jsonEncode([e.song['title'], e.song['performers'], e.song['text_authors'], e.song['composers']]).contains(spelling)) e.id,
      ];
      for(final (spelling, ascii) in [('Skål', 'skal'), ('Čechomor', 'cechomor'), ('Kamakawiwoʻole', 'kamakawiwoole')]){
        final List<String> ids = idsWith(spelling);
        expect(ids, isNotEmpty, reason: spelling);
        final got = await store.search(ascii, pools: {SongPool.official, SongPool.hidden});
        expect(got.keys, containsAll(ids), reason: ascii);
      }
    });

    test('tylko wybrane pule; pusta fraza niczego nie znajduje', () async {
      final hidden = await store.search('a', pools: {SongPool.hidden});
      expect(hidden.keys.every((id) => SongPool.ofId(id) == SongPool.hidden), isTrue);
      expect(hidden, inMemory('a', pools: {SongPool.hidden}));
      expect(await store.search('', pools: {SongPool.official}), isEmpty);
    });

    test('osoby dodające: w kolejności śpiewnika, tylko piosenki, które je mają', () async {
      for(final pool in [SongPool.official, SongPool.hidden]){
        final refs = await store.contributorRefs(pool);
        final expected = {
          for(final e in entries)
            if(SongPool.ofId(e.id) == pool)
              if(SongContent.fromSongMap(e.song).contribRefs case final r when r.isNotEmpty) e.id: r,
        };
        expect(refs.keys.toList(), expected.keys.toList());
        for(final id in expected.keys)
          expect([for(final r in refs[id]!) r.toApiJsonMap()], [for(final r in expected[id]!) r.toApiJsonMap()], reason: id);
      }
    });
  });

  // Wspólny schemat piosenek: to samo szukanie w bazie piosenek własnych
  // (id bez przedrostka), z adresami osób zapisanymi byle jak.
  group('szukanie w bazie własnych piosenek', (){
    late OwnSongsDb db;
    late Map<String, SongSearchFields> ownFields;

    setUpAll(() async {
      final List<Song> songs = [
        for(final (i, e) in entries.indexed)
          if(i % 10 == 0)
            Song.fromMap('own-${SongPool.ofId(e.id).withoutIdPrefix(e.id)}', {
              ...e.song,
              // Adres osoby z rejestru tak, jak bywa w piosence własnej.
              'add_pers': [
                for(final ref in (e.song['add_pers'] as List?) ?? const [])
                  if(ref case {'email_ref': final String email}) <String, dynamic>{...ref, 'email_ref': ' ${email.toUpperCase()} '}
                  else ref,
              ],
            }),
      ];
      ownFields = {for(final song in songs) song.id: SongSearchFields.of(song)};
      db = await ownSongsDbInMemory({for(final song in songs) song.id: songToJson(song)});
    });
    tearDownAll(() => db.close());

    test('to samo co w pamięci, także po adresach z rejestru', () async {
      int byEmail = 0;
      for(final phrase in phrases.map(searchableWords).toSet().where((p) => p.isNotEmpty).take(400)){
        final Set<String> registered = registeredEmailsMatching(phrase);
        final expected = {
          for(final MapEntry(key: id, value: fields) in ownFields.entries)
            if(fields.match(phrase, registeredEmails: registered) case final match?) id: match,
        };
        final got = await searchSongIndex(db.songTables, phrase, pools: const {SongPool.own});
        expect(got, expected, reason: phrase);
        if(got.values.contains(SongSearchMatch.contributor)) byEmail++;
      }
      expect(byEmail, greaterThan(0));
      expect(await searchSongIndex(db.songTables, registeredName, pools: const {SongPool.official}), isEmpty);
    });
  });

  group('szukanie we własnych i w całym śpiewniku', (){
    late OwnSongsDb db;
    late DriftOwnSongStore own;

    setUp(() async {
      db = await ownSongsDbInMemory({
        'own-1': _ownSongJson('Zielona piosenka', text: 'Moja własna zwrotka'),
        'own-2': _ownSongJson('Inna', contribs: [{'person': {'name': 'Ala Kot'}}]),
      });
      own = DriftOwnSongStore(() async => db);
      await own.load();
    });
    tearDown(() => own.close());

    test('trafienia i odświeżenie po zapisie i usunięciu', () async {
      expect(await own.search('zielona', pools: const {SongPool.own}), {'own-1': SongSearchMatch.titleStart});
      expect(await own.search('moja wlasna', pools: const {SongPool.own}), {'own-1': SongSearchMatch.text});
      expect(await own.search('wlas', pools: const {SongPool.own}), {'own-1': SongSearchMatch.text});
      expect(await own.search('ala kot', pools: const {SongPool.own}), {'own-2': SongSearchMatch.contributor});
      expect(await own.search('mojawlasna', pools: const {SongPool.own}), isEmpty);
      expect(await own.search('', pools: const {SongPool.own}), isEmpty);

      await own.save(Song.fromMap('own-1', jsonDecode(_ownSongJson('Czerwona piosenka'))));
      expect(await own.search('zielona', pools: const {SongPool.own}), isEmpty);
      expect(await own.search('czerwona', pools: const {SongPool.own}), {'own-1': SongSearchMatch.titleStart});

      await own.delete('own-1');
      expect(await own.search('czerwona', pools: const {SongPool.own}), isEmpty);

      await db.writeSongJsons({'own-3': _ownSongJson('Zielona trzecia')});
      await own.load();
      expect(await own.search('zielona', pools: const {SongPool.own}), {'own-3': SongSearchMatch.titleStart});
    });

    test('śpiewnik łączy bazę i własne, fraza surowa', () async {
      final tmp = Directory.systemTemp.createTempSync('song_search_book_');
      final book = SongBook(
        published: DriftPublishedSongStore.fromAsset(
          _Asset(File(PublishedSongsYaml.dbFile).readAsBytesSync()),
          path: '${tmp.path}/songs.db',
        ),
        own: DriftOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka')})),
      );
      await book.load();
      try {
        final all = await book.search('Zielona');
        expect(all['own-1'], SongSearchMatch.titleStart);
        expect(all.length, greaterThan(1));
        final ownOnly = await book.search('Zielona', pools: {SongPool.own});
        expect(ownOnly, {'own-1': SongSearchMatch.titleStart});
        final bookOnly = await book.search('Zielona', pools: {SongPool.official});
        expect(bookOnly.containsKey('own-1'), isFalse);
        expect(bookOnly, inMemory(searchableWords('Zielona'), pools: {SongPool.official}));
        expect(await book.search(' :- '), isEmpty);
        expect(await book.contributorRefs(SongPool.own), isEmpty);
        expect(await book.contributorRefs(SongPool.official), isNotEmpty);
      } finally {
        await book.close();
        tmp.deleteSync(recursive: true);
      }
    });
  });
}
