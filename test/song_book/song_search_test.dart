import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/db/song_search_index.dart';
import 'package:harcapp_core/song_book/own_songs/db/drift_own_song_store.dart';
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart';
import 'package:harcapp_core/song_book/own_songs/own_song_json.dart';
import 'package:harcapp_core/song_book/published_songs/db/drift_published_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/values/people/data.all.g.dart';
import 'package:harcapp_core/values/people/models.dart';
import 'package:harcapp_core/values/people/utils.dart';
import 'package:sqlite3/sqlite3.dart';

import 'own_songs_fixture.dart';
import 'published_songs_fixture.dart';

DriftPublishedSongStore _openPublishedStoreReadOnly() => DriftPublishedSongStore(
  () async => PublishedSongsDb(NativeDatabase.opened(sqlite3.open(PublishedSongsYaml.dbFile, mode: OpenMode.readOnly))),
);

String _ownSongJson(String title, {String text = 'tekst', List<Map<String, Object?>> contribs = const []}) => jsonEncode({
  'title': title,
  'text_authors': ['Ja'],
  'add_pers': contribs,
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

SongSearchFields _fieldsOf(Map<String, Object?> song, {String id = 'o!_x'}) =>
    SongSearchFields.of(Song.fromMap(id, song));

Future<void> main() async {

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final List<Song> songs = await publishedSongs();
  final Map<String, SongSearchFields> fields = <String, SongSearchFields>{
    for(final Song song in songs) song.id: SongSearchFields.of(song),
  };

  /// Wyniki szukania w pamięci — wzorzec dla bazy.
  Map<String, SongSearchMatch> inMemory(String searchablePhrase, {Set<SongPool>? pools}){
    final Set<String> registered = registeredEmailsMatching(searchablePhrase);
    return <String, SongSearchMatch>{
      for(final Song song in songs)
        if(pools == null || pools.contains(song.pool))
          if(fields[song.id]!.match(searchablePhrase, registeredEmails: registered) case final SongSearchMatch match)
            song.id: match,
    };
  }

  // Fraza z danych: pierwsza piosenka, która ją ma.
  String firstOf(Iterable<String?> candidates) => candidates.whereType<String>().first;

  final String hiddenTitle = firstOf([
    for(final Song song in songs) if(song.content.hidTitles.isNotEmpty) song.content.hidTitles.first,
  ]);
  final String origin = firstOf([
    for(final Song song in songs) if(song.content.origins.isNotEmpty) song.content.origins.first.value,
  ]);
  final String author = firstOf([
    for(final Song song in songs) if(song.content.authors.isNotEmpty) song.content.authors.first,
  ]);
  // Imię zapisane w piosence, bez adresu — tej osoby nie ma w rejestrze.
  final String unregisteredName = firstOf([
    for(final Song song in songs)
      for(final ContributorRef ref in song.content.contribRefs)
        if(ref.person != null && ref.emailRef == null)
          if(registeredEmailsMatching(searchableWords(ref.person!.name)).isEmpty) ref.person!.name,
  ]);
  // Osoba z rejestru, którą piosenka wskazuje samym adresem — jej imienia
  // w piosence nie ma.
  final String registeredName = firstOf([
    for(final Song song in songs)
      for(final ContributorRef ref in song.content.contribRefs)
        if(ref.person == null && ref.emailRef != null)
          registeredPersonByEmail(ref.emailRef!)?.person.name,
  ]);
  // Słowa z dwóch linii piosenki.
  final String acrossLines = firstOf([
    for(final Song song in songs)
      if(song.content.text.split('\n') case [final String a, final String b, ...] when a.trim().isNotEmpty && b.trim().isNotEmpty)
        '${a.split(' ').last}\n${b.split(' ').first}',
  ]);

  // Przekrój fraz z całego śpiewnika: tytuły i ich początki, słowa i ich
  // początki, kilka słów z ostatnim uciętym, środki słów, twórcy, pochodzenie,
  // osoby — do tego polskie znaki, litery spoza polskiego i składnia FTS5.
  final List<String> phrases = <String>[
    'a', 'z', 'a C G', 'ala', 'shrek', 'kraina lodu', 'baden', 'harcerz', 'wiatr',
    hiddenTitle, hiddenTitle.substring(1), origin, author, acrossLines,
    unregisteredName, registeredName, '%', '_', 'x_y', '"', 'a"b', 'ogni*', 'a OR b', 'NEAR', '^', '-x',
    'żółw', 'zolw', 'łzy', 'lzy', 'źródło', 'ŻÓŁTY', 'ćma', 'gęś', 'pieśń', 'ąę', 'ść', "don't", 'dont', "rock'n'roll",
    'Skål', 'skal', 'Čechomor', 'cechomor', 'Kamakawiwoʻole', 'kamakawiwoole', 'å', 'č', 'ö', 'ß', 'Æ',
    for(final (int i, Song song) in songs.indexed)
      if(i % 40 == 0) ...<String>[
        song.header.title,
        if(song.header.title.length > 4) song.header.title.substring(0, song.header.title.length ~/ 2),
        ...song.content.hidTitles,
        ...song.header.performers,
        if(song.content.text.split(RegExp(r'\s+')) case final List<String> words when words.length > 12) ...<String>[
          words[3],
          '${words[5]} ${words[6]} ${words[7].substring(0, (words[7].length + 1) ~/ 2)}',
          words[9].substring(0, (words[9].length + 1) ~/ 2),
          words[11].substring(1),
        ],
      ],
  ];
  final List<String> searchablePhrases = phrases.map(searchableWords).toSet().where((String p) => p.isNotEmpty).toList();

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
      // tokenizer `ascii` w bazie. Cały śpiewnik i rejestr osób: po ujednoliceniu
      // same litery ASCII i cyrylica (celowo bez transliteracji).
      final RegExp words = RegExp(r'^([\p{L}\p{N}]+( [\p{L}\p{N}]+)*)?$', unicode: true);
      final RegExp unfolded = RegExp(r'[^a-z0-9 \u0400-\u04FF]');
      final Set<String> badChars = <String>{};
      for(final SongSearchFields f in fields.values)
        for(final String value in <String>[...f.titles, ...f.creators, ...f.origins, ...f.contributorNames, f.text]){
          expect(words.hasMatch(value), isTrue, reason: value);
          for(final RegExpMatch m in unfolded.allMatches(value)) badChars.add(m[0]!);
        }
      for(final RegisteredContributor entry in allRegisteredPeople)
        for(final RegExpMatch m in unfolded.allMatches(searchableWords(entry.person.name))) badChars.add(m[0]!);
      expect(badChars, isEmpty);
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
      final SongSearchFields f = _fieldsOf({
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
      final SongSearchFields f = _fieldsOf({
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
      final SongSearchFields f = _fieldsOf({
        'title': 'X',
        'performers': ['Shrek Band'],
        'origins': [{'type': 'animation', 'value': 'Shrek'}],
        'parts': [],
      });
      expect(f.match('shrek'), SongSearchMatch.creators);
    });

    test('pochodzenie szukane tak, jak widać je na ekranie', (){
      final SongSearchFields f = _fieldsOf({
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
    final List<SongHeader> headers = <SongHeader>[
      for(final (String id, List<String> tags) in [('a', ['ognisko']), ('b', ['ognisko', 'religijne']), ('c', <String>[]), ('d', ['religijne']), ('e', ['ognisko'])])
        SongHeader(id: 'o!_$id', title: id, tags: tags),
    ];
    List<String> idsOf(List<SongHeader> list) => <String>[for(final SongHeader song in list) song.id];
    bool ognisko(SongHeader song) => songHasTags(song, ['ognisko']);

    test('bez frazy i filtra — wszystkie, w kolejności spisu, bez pytania bazy', () async {
      bool called = false;
      final List<SongHeader> result = await filterAndRankSongs(
        headers,
        phrase: ' :- ',
        findMatches: (String _) async {
          called = true;
          return <String, SongSearchMatch>{};
        },
      );
      expect(called, isFalse);
      expect(idsOf(result), idsOf(headers));
      expect(identical(result, headers), isFalse);
    });

    test('trafienia grupami wg dopasowania, w grupie — kolejność spisu', () async {
      final Map<String, SongSearchMatch> hits = <String, SongSearchMatch>{
        'o!_e': SongSearchMatch.contributor,
        'o!_d': SongSearchMatch.titleStart,
        'o!_c': SongSearchMatch.text,
        'o!_b': SongSearchMatch.text,
        'o!_a': SongSearchMatch.titleStart,
      };
      final List<SongHeader> result = await filterAndRankSongs(headers, phrase: 'ognisko', findMatches: (String _) async => hits);
      expect(idsOf(result), ['o!_a', 'o!_d', 'o!_b', 'o!_c', 'o!_e']);
    });

    test('piosenki bez trafienia wypadają', () async {
      expect(
        idsOf(await filterAndRankSongs(headers, phrase: 'x', findMatches: (String _) async => {'o!_c': SongSearchMatch.creators})),
        ['o!_c'],
      );
      expect(await filterAndRankSongs(headers, phrase: 'x', findMatches: (String _) async => {}), isEmpty);
    });

    test('sam filtr: przepuszczone, w kolejności spisu, bez pytania bazy', () async {
      bool called = false;
      final List<SongHeader> result = await filterAndRankSongs(
        headers,
        filter: ognisko,
        findMatches: (String _) async {
          called = true;
          return <String, SongSearchMatch>{};
        },
      );
      expect(called, isFalse);
      expect(idsOf(result), ['o!_a', 'o!_b', 'o!_e']);
    });

    test('fraza i filtr razem', () async {
      final Map<String, SongSearchMatch> hits = <String, SongSearchMatch>{
        'o!_a': SongSearchMatch.text,
        'o!_d': SongSearchMatch.titleStart, // Bez tagu.
        'o!_e': SongSearchMatch.title,
      };
      final List<SongHeader> result = await filterAndRankSongs(
        headers,
        phrase: 'ognisko',
        filter: ognisko,
        findMatches: (String _) async => hits,
      );
      expect(idsOf(result), ['o!_e', 'o!_a']);
    });

  });

  group('szukanie w bazie', (){
    late DriftPublishedSongStore store;

    setUpAll(() async {
      store = _openPublishedStoreReadOnly();
      await store.load();
    });
    tearDownAll(() => store.close());

    test('to samo co w pamięci, z poziomem trafienia — przekrój fraz ze śpiewnika', () async {
      expect(searchablePhrases.length, greaterThan(400));
      for(final String phrase in searchablePhrases){
        final Map<String, SongSearchMatch> got = await store.search(phrase,
          pools: const {SongPool.official, SongPool.hidden},
        );
        expect(got, inMemory(phrase), reason: phrase);
      }
    });

    test('frazy z danych coś znajdują, każda na swoim poziomie', () async {
      Future<SongSearchMatch?> best(String phrase) async {
        final String p = searchableWords(phrase);
        final Map<String, SongSearchMatch> got = await store.search(p, pools: const {SongPool.official, SongPool.hidden});
        return got.values.fold<SongSearchMatch?>(null, (SongSearchMatch? a, SongSearchMatch b) => a == null || b.index < a.index? b: a);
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
      List<String> idsWith(String spelling) => <String>[
        for(final Song song in songs)
          if(<String>[song.header.title, ...song.header.performers, ...song.content.authors, ...song.content.composers]
              .any((String value) => value.contains(spelling)))
            song.id,
      ];
      for(final (String spelling, String ascii) in const [('Skål', 'skal'), ('Čechomor', 'cechomor'), ('Kamakawiwoʻole', 'kamakawiwoole')]){
        final List<String> ids = idsWith(spelling);
        expect(ids, isNotEmpty, reason: spelling);
        final Map<String, SongSearchMatch> got = await store.search(ascii, pools: const {SongPool.official, SongPool.hidden});
        expect(got.keys, containsAll(ids), reason: ascii);
      }
    });

    test('tylko wybrane pule; pusta fraza niczego nie znajduje', () async {
      final Map<String, SongSearchMatch> hidden = await store.search('a', pools: const {SongPool.hidden});
      expect(hidden.keys.every((String id) => SongPool.ofId(id) == SongPool.hidden), isTrue);
      expect(hidden, inMemory('a', pools: const {SongPool.hidden}));
      expect(await store.search('', pools: const {SongPool.official}), isEmpty);
    });

    test('osoby dodające: w kolejności śpiewnika, tylko piosenki, które je mają', () async {
      for(final SongPool pool in const [SongPool.official, SongPool.hidden]){
        final Map<String, List<ContributorRef>> refs = await store.contributorRefs(pool);
        final Map<String, List<ContributorRef>> expected = <String, List<ContributorRef>>{
          for(final Song song in songs)
            if(song.pool == pool && song.content.contribRefs.isNotEmpty) song.id: song.content.contribRefs,
        };
        expect(refs.keys.toList(), expected.keys.toList());
        for(final String id in expected.keys)
          expect(
            [for(final ContributorRef r in refs[id]!) r.toApiJsonMap()],
            [for(final ContributorRef r in expected[id]!) r.toApiJsonMap()],
            reason: id,
          );
      }
    });
  });

  // Wspólny schemat piosenek: to samo szukanie w bazie piosenek własnych
  // (id bez przedrostka), z adresami osób zapisanymi byle jak.
  group('szukanie w bazie własnych piosenek', (){
    late OwnSongsDb db;
    late Map<String, SongSearchFields> ownFields;

    setUpAll(() async {
      final List<Song> sample = <Song>[
        // Piosenka z adresem osoby z rejestru (gwarantuje trafienie po adresie).
        songs.firstWhere((Song s) => s.content.contribRefs.any(
          (ContributorRef ref) => ref.person == null && ref.emailRef != null && registeredPersonByEmail(ref.emailRef!) != null,
        )),
        for(final (int i, Song s) in songs.indexed)
          if(i % 140 == 0) s,
      ];
      final List<Song> ownSongs = <Song>[
        for(final (int i, Song source) in sample.indexed)
          () {
            final Map<String, Object?> map = source.toMap();
            return Song.fromMap('own-$i', {
              ...map,
              // Adres osoby z rejestru tak, jak bywa w piosence własnej.
              'add_pers': [
                for(final Object? ref in (map['add_pers'] as List<Object?>?) ?? const <Object?>[])
                  if(ref case <String, Object?>{'email_ref': final String email}) <String, Object?>{...(ref as Map<Object?, Object?>).cast<String, Object?>(), 'email_ref': ' ${email.toUpperCase()} '}
                  else ref,
              ],
            });
          }(),
      ];
      ownFields = <String, SongSearchFields>{for(final Song song in ownSongs) song.id: SongSearchFields.of(song)};
      db = await ownSongsDbInMemory(<String, String>{for(final Song song in ownSongs) song.id: songToJson(song)});
    });
    tearDownAll(() => db.close());

    test('to samo co w pamięci, także po adresach z rejestru', () async {
      int byEmail = 0;
      for(final String phrase in searchablePhrases){
        final Set<String> registered = registeredEmailsMatching(phrase);
        final Map<String, SongSearchMatch> expected = <String, SongSearchMatch>{
          for(final MapEntry<String, SongSearchFields>(key: String id, value: SongSearchFields f) in ownFields.entries)
            if(f.match(phrase, registeredEmails: registered) case final SongSearchMatch match) id: match,
        };
        final Map<String, SongSearchMatch> got = await searchSongIndex(db.songTables, phrase, pools: const {SongPool.own});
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

      await own.save(Song.fromMap('own-1', (jsonDecode(_ownSongJson('Czerwona piosenka')) as Map<Object?, Object?>).cast<String, Object?>()));
      expect(await own.search('zielona', pools: const {SongPool.own}), isEmpty);
      expect(await own.search('czerwona', pools: const {SongPool.own}), {'own-1': SongSearchMatch.titleStart});

      await own.delete('own-1');
      expect(await own.search('czerwona', pools: const {SongPool.own}), isEmpty);

      await db.writeSongJsons({'own-3': _ownSongJson('Zielona trzecia')});
      await own.load();
      expect(await own.search('zielona', pools: const {SongPool.own}), {'own-3': SongSearchMatch.titleStart});
    });

    test('śpiewnik łączy bazę i własne, fraza surowa', () async {
      final SongBook book = SongBook(
        published: _openPublishedStoreReadOnly(),
        own: DriftOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka')})),
      );
      await book.load();
      try {
        final Map<String, SongSearchMatch> all = await book.search('Zielona');
        expect(all['own-1'], SongSearchMatch.titleStart);
        expect(all.length, greaterThan(1));
        final Map<String, SongSearchMatch> ownOnly = await book.search('Zielona', pools: const {SongPool.own});
        expect(ownOnly, {'own-1': SongSearchMatch.titleStart});
        final Map<String, SongSearchMatch> bookOnly = await book.search('Zielona', pools: const {SongPool.official});
        expect(bookOnly.containsKey('own-1'), isFalse);
        expect(bookOnly, inMemory(searchableWords('Zielona'), pools: const {SongPool.official}));
        expect(await book.search(' :- '), isEmpty);
        expect(await book.contributorRefs(SongPool.own), isEmpty);
        expect(await book.contributorRefs(SongPool.official), isNotEmpty);
      } finally {
        await book.close();
      }
    });
  });
}
