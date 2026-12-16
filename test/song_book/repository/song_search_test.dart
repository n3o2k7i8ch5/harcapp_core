import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/own_songs/tmp_file_own_songs_store.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_store.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/repository/local_song_repository.dart';
import 'package:harcapp_core/song_book/parse_song.dart';
import 'package:harcapp_core/song_book/published_songs/song_search_index.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/values/people/data.all.g.dart';
import 'package:harcapp_core/values/people/utils.dart';

import '../published_songs_fixture.dart';

class _Asset implements BundledDbAsset{
  final Uint8List bytes;
  _Asset(this.bytes);
  @override
  Future<String?> version() async => 'v1';
  @override
  Future<Uint8List> load() async => bytes;
}

class _FakeTmpOwnSongsFile implements TmpOwnSongsFileStorage{
  Map<String, String> codes;
  _FakeTmpOwnSongsFile(this.codes);
  @override
  Future<Map<String, String>> readAll() async => Map.of(codes);
  @override
  Future<void> writeAll(Map<String, String> codes) async => this.codes = codes;
}

String _ownCode(String title, {String text = 'tekst', List<Map> contribs = const []}) => jsonEncode({
  'title': title,
  'text_authors': ['Ja'],
  'add_pers': contribs,
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

SongSearchFields _fieldsOf(Map song, {String id = 'o!_x'}){
  final (:header, :content) = parseSong(id, song);
  return SongSearchFields.of(header, content);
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
      expect(f.emailsColumn, '\njan@x.pl\n');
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

    test('orderByMatch: grupy wg trafienia, w grupie kolejność listy', (){
      final List<String> titles = ['Zakopane', 'Wiatr', 'O wietrze', 'Wiatraki'];
      final List<SongSearchFields> items = [
        for(final t in titles) _fieldsOf({'title': t, 'parts': []}),
      ];
      List<int> order(String phrase) => [
        for(final f in orderByMatch(items, (f) => f.match(phrase))) items.indexOf(f),
      ];
      expect(order('wiatr'), [1, 3]);
      expect(order('w'), [1, 3, 2]);
      expect(order('e'), isEmpty);
      expect(order(''), isEmpty);
    });
  });

  group('szukanie w bazie', (){
    late Directory tmp;
    late DriftPublishedSongsStore store;

    setUpAll(() async {
      tmp = Directory.systemTemp.createTempSync('song_search_');
      store = DriftPublishedSongsStore.fromAsset(
        _Asset(File(PublishedSongsYaml.dbFile).readAsBytesSync()),
        path: '${tmp.path}/songs.db',
      );
      await store.open();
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
          registeredEmails: registeredEmailsMatching(phrase),
        );
        expect(got, inMemory(phrase), reason: phrase);
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('frazy z danych coś znajdują, każda na swoim poziomie', () async {
      Future<SongSearchMatch?> best(String phrase) async {
        final p = searchableWords(phrase);
        final got = await store.search(p, pools: {SongPool.official, SongPool.hidden}, registeredEmails: registeredEmailsMatching(p));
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
        final got = await store.search(ascii, pools: {SongPool.official, SongPool.hidden}, registeredEmails: const {});
        expect(got.keys, containsAll(ids), reason: ascii);
      }
    });

    test('tylko wybrane pule; pusta fraza niczego nie znajduje', () async {
      final hidden = await store.search('a', pools: {SongPool.hidden}, registeredEmails: const {});
      expect(hidden.keys.every((id) => SongPool.ofId(id) == SongPool.hidden), isTrue);
      expect(hidden, inMemory('a', pools: {SongPool.hidden}));
      expect(await store.search('', pools: {SongPool.official}, registeredEmails: const {}), isEmpty);
      expect(await store.search('a', pools: {SongPool.own}, registeredEmails: const {}), isEmpty);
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
      expect(await store.contributorRefs(SongPool.own), isEmpty);
    });
  });

  group('szukanie we własnych i w repozytorium', (){
    late _FakeTmpOwnSongsFile storage;
    late TmpFileOwnSongsStore own;

    setUp(() async {
      storage = _FakeTmpOwnSongsFile({
        'own-1': _ownCode('Zielona piosenka', text: 'Moja własna zwrotka'),
        'own-2': _ownCode('Inna', contribs: [{'person': {'name': 'Ala Kot'}}]),
      });
      own = TmpFileOwnSongsStore(storage);
      await own.open();
    });

    test('trafienia i odświeżenie po zapisie i usunięciu', () async {
      expect(await own.search('zielona', registeredEmails: const {}), {'own-1': SongSearchMatch.titleStart});
      expect(await own.search('moja wlasna', registeredEmails: const {}), {'own-1': SongSearchMatch.text});
      expect(await own.search('wlas', registeredEmails: const {}), {'own-1': SongSearchMatch.text});
      expect(await own.search('ala kot', registeredEmails: const {}), {'own-2': SongSearchMatch.contributor});
      expect(await own.search('mojawlasna', registeredEmails: const {}), isEmpty);
      expect(await own.search('', registeredEmails: const {}), isEmpty);

      await own.save('own-1', _ownCode('Czerwona piosenka'));
      expect(await own.search('zielona', registeredEmails: const {}), isEmpty);
      expect(await own.search('czerwona', registeredEmails: const {}), {'own-1': SongSearchMatch.titleStart});

      await own.delete('own-1');
      expect(await own.search('czerwona', registeredEmails: const {}), isEmpty);

      storage.codes = {'own-3': _ownCode('Zielona trzecia')};
      await own.open();
      expect(await own.search('zielona', registeredEmails: const {}), {'own-3': SongSearchMatch.titleStart});
    });

    test('repozytorium łączy śpiewnik i własne, fraza surowa', () async {
      final tmp = Directory.systemTemp.createTempSync('song_search_repo_');
      final repo = LocalSongRepository(
        published: DriftPublishedSongsStore.fromAsset(
          _Asset(File(PublishedSongsYaml.dbFile).readAsBytesSync()),
          path: '${tmp.path}/songs.db',
        ),
        own: TmpFileOwnSongsStore(storage),
      );
      await repo.open();
      try {
        final all = await repo.search('Zielona');
        expect(all['own-1'], SongSearchMatch.titleStart);
        expect(all.length, greaterThan(1));
        final ownOnly = await repo.search('Zielona', pools: {SongPool.own});
        expect(ownOnly, {'own-1': SongSearchMatch.titleStart});
        final bookOnly = await repo.search('Zielona', pools: {SongPool.official});
        expect(bookOnly.containsKey('own-1'), isFalse);
        expect(bookOnly, inMemory(searchableWords('Zielona'), pools: {SongPool.official}));
        expect(await repo.search(' :- '), isEmpty);
        expect(await repo.contributorRefs(SongPool.own), isEmpty);
        expect(await repo.contributorRefs(SongPool.official), isNotEmpty);
      } finally {
        await repo.close();
        tmp.deleteSync(recursive: true);
      }
    });
  });
}
