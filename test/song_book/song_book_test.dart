import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:drift/drift.dart' show Batch, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart';
import 'package:harcapp_core/song_book/own_songs/db/drift_own_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/db/open_native.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/db/song_rows.dart';
import 'package:harcapp_core/song_book/db/song_search_index.dart';
import 'package:harcapp_core/song_book/published_songs/db/drift_published_song_store.dart';
import 'package:harcapp_core/song_book/own_songs/own_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/published_song_store.dart';
import 'package:harcapp_core/song_book/song_store.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/song_book/song_text.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';

import 'own_songs_fixture.dart';

/// Plik bazy z assetów; liczy kopiowania.
class _CountingAsset implements BundledDbAsset{
  final Uint8List bytes;
  String currentVersion;
  int loads = 0;
  _CountingAsset(this.bytes, this.currentVersion);
  @override
  Future<String?> version() async => currentVersion;
  @override
  Future<Uint8List> load() async { loads++; return bytes; }
}

/// Własne piosenki, których odczyt pełnej piosenki rzuca, dopóki [failing].
class _FlakyOwnSongStore extends DriftOwnSongStore{
  bool failing = true;
  int reads = 0;
  _FlakyOwnSongStore(super.openDb);
  @override
  Future<Song?> song(String id){
    reads++;
    if(failing) throw StateError('odczyt się nie udał');
    return super.song(id);
  }
}

/// Śpiewnik w pamięci z samymi oficjalnymi — [SongBook] zna tylko
/// interfejs. Zapisuje, o jakie pule go pytano.
class _OfficialOnlyStore implements PublishedSongStore{
  final List<Set<SongPool>> searched = [];
  final SongHeader _header = SongHeader(id: 'o!_a', title: 'A');
  @override
  Set<SongPool> get pools => const {SongPool.official};
  @override
  Future<void> load() async {}
  @override
  Future<void> close() async {}
  @override
  List<String> get errors => const [];
  @override
  List<SongHeader> headers(SongPool pool){
    assert(pools.contains(pool));
    return [_header];
  }
  @override
  SongHeader? header(String id) => id == _header.id? _header: null;
  @override
  Future<Song?> song(String id) async => null;
  @override
  Future<List<Song>> songs(SongPool pool) async {
    assert(pools.contains(pool));
    return const [];
  }
  @override
  Future<Map<String, SongSearchMatch>> search(String phrase, {required Set<SongPool> pools}) async {
    assert(pools.every(this.pools.contains));
    searched.add(pools);
    return {'o!_a': SongSearchMatch.titleStart};
  }
  @override
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool) async {
    assert(pools.contains(pool));
    return {'o!_a': const [ContributorRef(emailRef: 'a@b.pl')]};
  }
}

/// [_OfficialOnlyStore], którego [load] kończy się, gdy test dokończy [loading].
class _SlowOfficialStore extends _OfficialOnlyStore{
  final Completer<void> loading = Completer();
  int loads = 0;
  @override
  Future<void> load(){
    loads++;
    return loading.future;
  }
}

/// [_OfficialOnlyStore]: każde [load] kończy się, gdy test dokończy jego
/// [Completer] z [loads]. Liczy zamknięcia.
class _StepOfficialStore extends _OfficialOnlyStore{
  final List<Completer<void>> loads = [];
  int closes = 0;
  @override
  Future<void> load(){
    final Completer<void> loading = Completer();
    loads.add(loading);
    return loading.future;
  }
  @override
  Future<void> close() async => closes++;
}

/// [_OfficialOnlyStore] z pulą, którą ma też źródło własnych.
class _OwnPoolStore extends _OfficialOnlyStore{
  @override
  Set<SongPool> get pools => const {SongPool.official, SongPool.own};
}

/// Stan użytkownika w pamięci.
class _UserStates implements SongUserStateStore{
  final Map<String, SongUserState> states = {};
  @override
  SongUserState of(String songId) => states[songId] ?? SongUserState.none;
  @override
  Future<void> setRate(String songId, SongRate? rate) async =>
      states[songId] = SongUserState(rate: rate, chordShift: of(songId).chordShift);
  @override
  Future<void> setChordShift(String songId, int chordShift) async =>
      states[songId] = SongUserState(rate: of(songId).rate, chordShift: chordShift);
}

String _ownSongJson(String title, String text) => jsonEncode({
  'title': title,
  'text_authors': ['Ja'],
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

void main(){

  // Bogaty mały śpiewnik testowy: oficjalne (z refrenem, tytułami ukrytymi,
  // pochodzeniem, osobami, YouTube i bez chwytów) i ukryta — zamiast 8 MB bazy.
  const String officialFirstId = 'o!_a_c_g_f@dh_natalia_gwizd';
  final List<(String, Map<String, Object?>)> fixtureOfficial = <(String, Map<String, Object?>)>[
    (officialFirstId, Song.fromMap(officialFirstId, {
      'title': 'a C G F',
      'hid_titles': ['Inny tytuł'],
      'origins': [{'type': 'film', 'value': 'Źródło'}],
      'text_authors': ['Jan Autor'],
      'composers': ['Anna Kompozytor'],
      'performers': ['Natalia'],
      'release_date': '2020-05-10T00:00:00.000',
      'yt_video_id': 'dQw4w9WgXcQ',
      'add_pers': [{'person': {'name': 'Ala Kot'}, 'email_ref': 'ala@x.pl', 'user_key_ref': null}],
      'tags': ['#Harcerskie'],
      'refren': {'text': 'Refren piosenki', 'chords': 'a C', 'shift': true},
      'parts': [
        {'text': 'Lecę poprzez przestrzeń czasu', 'chords': 'G F', 'shift': false},
        {'refren': 1},
      ],
    }).toMap()),
    ('o!_zielona', Song.fromMap('o!_zielona', {
      'title': 'Zielona dolina',
      'parts': [{'text': 'Zielona trawa szumi', 'chords': 'C G', 'shift': false}],
    }).toMap()),
    ('o!_cicha', Song.fromMap('o!_cicha', {
      'title': 'Cicha woda',
      'parts': [{'text': 'Tylko słowa bez chwytów', 'chords': '', 'shift': false}],
    }).toMap()),
  ];
  final List<(String, Map<String, Object?>)> fixtureHidden = <(String, Map<String, Object?>)>[
    ('oc!_tajna', Song.fromMap('oc!_tajna', {
      'title': 'Tajna pieśń',
      'add_pers': [{'email_ref': 'jan@x.pl', 'user_key_ref': null}],
      'parts': [{'text': 'Ukryty wers', 'chords': 'e H7', 'shift': false}],
    }).toMap()),
  ];
  final PublishedSongsYaml fixtureYaml = PublishedSongsYaml(fixtureOfficial, fixtureHidden);
  final Map<String, Map<String, Object?>> fixtureSongs = <String, Map<String, Object?>>{
    for(final (String id, Map<String, Object?> song) in [...fixtureOfficial, ...fixtureHidden]) id: song,
  };

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory tmp;
  late Uint8List dbBytes;
  late String builtFixturePath;
  int files = 0;
  String newDbPath() => '${tmp.path}/songs_${files++}.db';

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('song_db_');
    builtFixturePath = '${tmp.path}/fixture_published.db';
    await PublishedSongsDbFile.build(fixtureYaml, builtFixturePath);
    dbBytes = File(builtFixturePath).readAsBytesSync();
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  /// Baza śpiewnika z zestawu testowego w pamięci.
  Future<PublishedSongsDb> inMemoryPublishedDb() async {
    final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.memory());
    await db.batch((Batch b) => insertPublishedSongs(b, db, [
      for(final (int i, (String id, Map<String, Object?> song)) in fixtureOfficial.indexed) (Song.fromMap(id, song), i),
      for(final (int i, (String id, Map<String, Object?> song)) in fixtureHidden.indexed) (Song.fromMap(id, song), i),
    ]));
    return db;
  }

  group('plik bazy śpiewnika', (){
    test('wszystkie piosenki w kolejności śpiewnika, zapis z bazy to mapa wejściowa', () async {
      final List<Song> read = await PublishedSongsDbFile.read(builtFixturePath);
      expect([for(final Song song in read) song.id], [for(final (String id, _) in [...fixtureOfficial, ...fixtureHidden]) id]);
      for(final Song song in read)
        expect(song.toMap(), equals(fixtureSongs[song.id]), reason: song.id);
      expect((await PublishedSongsDbFile.readSong(builtFixturePath, officialFirstId))?.toMap(), equals(fixtureSongs[officialFirstId]));
      expect(await PublishedSongsDbFile.readSong(builtFixturePath, 'o!_nie_ma'), isNull);
    });

    test('wiersze: kolumna na pole, części i osoby osobno', (){
      final (String id, Map<String, Object?> song) = fixtureOfficial.first;
      final SongRows rows = songRows(Song.fromMap(id, song), position: 0);
      expect(rows.song.title.value, song['title']);
      expect(jsonDecode(rows.song.authors.value), song['text_authors']);
      expect(rows.parts.first.kind.value, SongPartKind.refren);
      expect(rows.parts.first.partText.value, (song['refren'] as Map)['text']);
      expect(rows.parts.length, 1 + (song['parts'] as List).length);
      expect(rows.contributors.length, (song['add_pers'] as List).length);
    });

    test('wiersze osób: adres ujednolicony, pusty to brak adresu', (){
      final SongRows rows = songRows(Song.fromMap('own-x', {
        'title': 'X',
        'add_pers': [
          {'email_ref': '  Ala@X.pl '},
          {'email_ref': '  ', 'person': {'name': 'Bez adresu'}},
          {'user_key_ref': 'klucz'},
        ],
      }), position: 0);
      expect([for(final c in rows.contributors) c.emailRef.value], ['ala@x.pl', null, null]);
    });

    test('wiersz: kolumny nagłówka, a w indeksie miejsce, „czy ma chwyty” jak w apce i słowa do szukania', (){
      final (String id, Map<String, Object?> song) = fixtureOfficial.first;
      final Song parsed = Song.fromMap(id, song);
      final Song(:SongHeader header, :SongContent content) = parsed;
      final SongRows rows = songRows(parsed, position: 3);
      final SongsCompanion row = rows.song;
      expect(row.title.value, header.title);
      expect(jsonDecode(row.performers.value), header.performers);
      expect(jsonDecode(row.tags.value), header.tags);
      expect(row.ytVideoId.value, header.youtubeVideoId);
      final SongIndexCompanion index = rows.index;
      expect(index.songId.value, id);
      expect(index.position.value, 3);
      expect(index.hasChords.value, content.hasChords);
      final SongSearchFields search = SongSearchFields.of(parsed);
      expect(rows.search, songSearchRows(id, search));
      expect(rows.search.take(1 + content.hidTitles.length).map((SongSearchRow r) => r.words),
          [header.title, ...content.hidTitles].map(searchableWords).where((String w) => w.isNotEmpty));
      expect(rows.search.map((SongSearchRow r) => r.words), contains(searchableWords(SongText.fromSongMap(song).text)));
    });

    test('YAML ze starym yt_link — generator zamienia link na id', (){
      final Directory dir = Directory('${tmp.path}/yaml_${files++}/${PublishedSongsYaml.officialDir}')..createSync(recursive: true);
      File('${dir.path}/o!_stara.yaml').writeAsStringSync(songToYaml('o!_stara', {'title': 'Stara', 'yt_link': 'https://youtu.be/dQw4w9WgXcQ', 'format': {'name': 'column', 'version': 1}}));
      final (_, Map<String, Object?> song) = PublishedSongsYaml.read(dir.parent.parent.path).official.single;
      expect(song, {'title': 'Stara', SongKeys.PARAM_YT_VIDEO_ID: 'dQw4w9WgXcQ', 'format': {'name': 'column', 'version': 1}});
    });

    test('generator nie zbuduje bazy z piosenką, której nie da się odczytać', () async {
      final PublishedSongsYaml badYaml = PublishedSongsYaml([('o!_zla', {'title': 'Zła', 'parts': 5})], []);
      await expectLater(PublishedSongsDbFile.build(badYaml, newDbPath()), throwsFormatException);
    });
  });

  group('kopia bazy w apce', (){
    test('kopiowana przy pierwszym otwarciu i po zmianie wersji, poza tym nie', () async {
      final _CountingAsset asset = _CountingAsset(dbBytes, 'v1');
      final String path = newDbPath();

      Future<int> count() async {
        final PublishedSongsDb db = await openPublishedSongsDb(asset, path: path);
        try {
          return (await db.select(db.songs).get()).length;
        } finally {
          await db.close();
        }
      }

      expect(await count(), fixtureSongs.length);
      expect(asset.loads, 1);
      expect(await count(), fixtureSongs.length);
      expect(asset.loads, 1);
      asset.currentVersion = 'v2';
      expect(await count(), fixtureSongs.length);
      expect(asset.loads, 2);
    });
  });

  group('SongHeader i SongDraft czytają metadane tak samo', (){
    test('bez tytułu — błąd w obu', (){
      final Map<String, Object?> map = {'parts': []};
      expect(() => Song.fromMap('o!_x', map), throwsA(anything));
      expect(() => SongDraft.fromMap('o!_x', map), throwsA(anything));
    });

    test('metadane treści: nagłówek, treść i SongDraft zgodne', (){
      for(final MapEntry<String, Map<String, Object?>>(key: String id, value: Map<String, Object?> song) in fixtureSongs.entries){
        final Song(:SongHeader header, :SongContent content) = Song.fromMap(id, song);
        final SongDraft raw = SongDraft.fromMap(id, song);
        expect(raw.title, header.title);
        expect(raw.performers, header.performers);
        expect(raw.tags, header.tags);
        expect(raw.youtubeVideoId, header.youtubeVideoId);
        expect(raw.hidTitles, content.hidTitles);
        expect(raw.origins, content.origins);
        expect(raw.authors, content.authors);
        expect(raw.composers, content.composers);
        expect(raw.releaseDate, content.releaseDate);
        expect(raw.contribRefs.length, content.contribRefs.length);
        expect(header.hasChords, content.hasChords);
      }
    });

    test('stary link do YouTube i śmieci w listach', (){
      final Map map = {
        'title': 'Stara',
        'yt_link': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'performers': [null, 'Ktoś'],
        'tags': ['', 'Harcerskie'],
      };
      final header = Song.fromMap('o!_stara', map).header;
      final raw = SongDraft.fromMap('o!_stara', map);
      expect(header.youtubeVideoId, 'dQw4w9WgXcQ');
      expect(raw.youtubeVideoId, header.youtubeVideoId);
      expect(raw.performers, header.performers);
      expect(raw.tags, header.tags);
      expect(header.performers, ['Ktoś']);
    });

    test('pula z przedrostka id', (){
      expect(SongPool.ofId('o!_a'), SongPool.official);
      expect(SongPool.ofId('oc!_a'), SongPool.hidden);
      expect(SongPool.ofId('3f2a-uuid'), SongPool.own);
      expect(SongPool.official.withoutIdPrefix('o!_a'), 'a');
      expect(SongPool.hidden.withoutIdPrefix('oc!_a'), 'a');
      expect(SongPool.official.withoutIdPrefix('bez'), 'bez');
    });
  });

  group('SongBook', (){

    late OwnSongsDb db;
    late DriftOwnSongStore own;
    late SongBook book;

    Song ownSong(String id, String title, String text) => Song.fromMap(id, jsonDecode(_ownSongJson(title, text)));

    setUp(() async {
      db = await ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'Moja własna zwrotka')});
      own = DriftOwnSongStore(() async => db);
      book = SongBook(
        published: DriftPublishedSongStore(inMemoryPublishedDb),
        own: own,
      );
      await book.load();
    });

    tearDown(() => book.close());

    test('ponowne load odświeża ten sam śpiewnik', () async {
      final String id = book.headers(SongPool.official).first.id;
      await db.writeSongJsons({'own-2': _ownSongJson('Druga', 'tekst')});
      final Future<void> refresh = book.load();
      // W trakcie odświeżania spis zostaje.
      expect(book.header(id), isNotNull);
      expect(book.header('own-1'), isNotNull);
      await refresh;
      expect(book.header('own-2')!.title, 'Druga');
      expect(book.header(id), isNotNull);
    });

    // Z kolumn bazy — tylko pola nagłówka; resztę daje cała piosenka.
    test('nagłówki z bazy jak z map wejściowych', (){
      for(final SongPool pool in const [SongPool.official, SongPool.hidden])
        for(final SongHeader header in book.headers(pool)){
          final SongHeader expected = Song.fromMap(header.id, fixtureSongs[header.id]!).header;
          expect(header.pool, pool);
          expect(header.title, expected.title);
          expect(header.performers, expected.performers);
          expect(header.tags, expected.tags);
          expect(header.hasChords, expected.hasChords);
          expect(header.youtubeVideoId, expected.youtubeVideoId);
        }
      expect(book.headers(SongPool.hidden).every((SongHeader h) => h.isHidden), isTrue);
    });

    test('piosenki całej puli w kolejności śpiewnika', () async {
      final List<Song> songs = await book.songs(SongPool.hidden);
      expect(songs.map((Song s) => s.id), book.headers(SongPool.hidden).map((SongHeader h) => h.id));
      expect(songs.first.toMap(), fixtureSongs[songs.first.id]);
      expect((await book.songs(SongPool.own)).map((Song s) => s.id), ['own-1']);
    });

    test('własna piosenka ze starym yt_link — w bazie i przy zapisie dostaje id', () async {
      final Map oldSong = {...jsonDecode(_ownSongJson('Stara', 'tekst')) as Map, 'yt_link': 'https://youtu.be/dQw4w9WgXcQ'};
      await db.writeSongJsons({'own-old': jsonEncode(oldSong)});
      await book.load();
      expect(book.header('own-old')!.youtubeVideoId, 'dQw4w9WgXcQ');
      expect((await book.song('own-old'))!.toMap(), isNot(contains('yt_link')));

      await own.save(Song.fromMap('own-saved', oldSong));
      expect(book.header('own-saved')!.youtubeVideoId, 'dQw4w9WgXcQ');
      expect(jsonDecode((await own.songJson('own-saved'))!)[SongKeys.PARAM_YT_VIDEO_ID], 'dQw4w9WgXcQ');
    });

    test('nakładające się pierwsze load otwierają bazę raz', () async {
      int opened = 0;
      final DriftOwnSongStore store = DriftOwnSongStore(() async {
        opened++;
        return ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'tekst')});
      });
      await Future.wait([store.load(), store.load(), store.load()]);
      expect(opened, 1);
      expect(store.header('own-1'), isNotNull);
      await store.close();
    });

    test('bez bazy — same własne piosenki', () async {
      final onlyOwn = SongBook(own: DriftOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'tekst')})));
      await onlyOwn.load();
      expect(onlyOwn.headers(SongPool.official), isEmpty);
      expect(onlyOwn.header('own-1')!.title, 'Zielona piosenka');
      expect(await onlyOwn.song('o!_a_c_g_f@dh_natalia_gwizd'), isNull);
      expect(await onlyOwn.search('zielona', pools: {SongPool.official}), isEmpty);
      expect(await onlyOwn.contributorRefs(SongPool.official), isEmpty);
      await onlyOwn.close();
    });

    test('bez własnych — sam śpiewnik', () async {
      final onlyPublished = SongBook(published: DriftPublishedSongStore.fromAsset(_CountingAsset(dbBytes, 'v1'), path: newDbPath()));
      await onlyPublished.load();
      expect(onlyPublished.own, isNull);
      expect(onlyPublished.headers(SongPool.own), isEmpty);
      expect(await onlyPublished.song('own-1'), isNull);
      expect(await onlyPublished.songs(SongPool.own), isEmpty);
      expect(await onlyPublished.search('Zielona'), isNotEmpty);
      await onlyPublished.close();
    });

    test('spis i nagłówek po id ze wszystkich pul', (){
      expect(book.headers(SongPool.own).single.title, 'Zielona piosenka');
      final first = book.headers(SongPool.official).first;
      expect(book.header(first.id), same(first));
      expect(book.header('own-1')!.isOwn, isTrue);
      expect(book.header('nie-ma'), isNull);
    });

    test('cała piosenka', () async {
      final String id = book.headers(SongPool.official).first.id;
      final Song song = (await book.song(id))!;
      expect(song.header.id, id);
      expect(song.content.text, isNotEmpty);
      expect(song.content.parts, isNotEmpty);
      expect(song.sameAs(Song.fromMap(id, fixtureSongs[id]!)), isTrue);
      expect((await book.song('own-1'))!.header.title, 'Zielona piosenka');
      expect(await book.song('nie-ma'), isNull);
      expect(await book.song('o!_nie_ma'), isNull);
    });

    test('szukanie: śpiewnik i własne, fraza surowa', () async {
      final hits = await book.search('poprzez przestrzeń czasu');
      expect(hits['o!_a_c_g_f@dh_natalia_gwizd'], SongSearchMatch.text);
      expect(await book.search('Moja własna zwrotka'), {'own-1': SongSearchMatch.text});
      expect(await book.search('Moja własna zwrotka', pools: {SongPool.official}), isEmpty);
      expect(await book.search(''), isEmpty);
      expect(await book.search(' :- '), isEmpty);
    });

    test('osoby dodające tylko ze śpiewnika', () async {
      expect(await book.contributorRefs(SongPool.official), isNotEmpty);
      expect(await book.contributorRefs(SongPool.own), isEmpty);
    });

    test('zapis i usunięcie własnej piosenki — przez own, widać w śpiewniku', () async {
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);

      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect(book.headers(SongPool.own).map((s) => s.title), ['Ala ma kota', 'Zielona piosenka']);
      expect((await db.songJsons()).keys, containsAll(['own-1', 'own-2']));

      await own.save(ownSong('own-2', 'Ala ma psa', 'tekst'));
      expect(book.header('own-2')!.title, 'Ala ma psa');
      expect(book.headers(SongPool.own).length, 2);

      expect(await own.delete('own-2'), isTrue);
      expect(await own.delete('own-2'), isFalse);
      expect(book.header('own-2'), isNull);
      expect((await db.songJsons()).keys, ['own-1']);
      await expectIndexed(db, {'own-1'});

      await pumpEventQueue();
      expect(changes, [{'own-2'}, {'own-2'}, {'own-2'}]);
      await subscription.cancel();
    });

    test('niezmieniona własna piosenka zostaje w bazie tak, jak leżała', () async {
      const String stored = '{"parts":[{"text":"t","chords":"","shift":false}],"title":"Po swojemu"}';
      await db.writeSongJsons({'own-raw': stored});
      await book.load();
      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect(await own.songJson('own-raw'), stored);
      expect(await own.songJson('own-2'), jsonEncode((await book.song('own-2'))!.toLegacyMap())); // własne w JSON-ie bez pola format
    });

    test('pierwowzór poprawki przeżywa zapis', () async {
      final Song correction = Song.fromMap('own-2', {
        ...jsonDecode(_ownSongJson('Poprawka', 'tekst')) as Map,
        SongKeys.PARAM_BASED_ON_SONG_ID: 'o!_a_c_g_f@dh_natalia_gwizd',
      });
      await own.save(correction);
      expect((await book.song('own-2'))!.content.basedOnSongId, 'o!_a_c_g_f@dh_natalia_gwizd');
      expect(jsonDecode((await own.songJson('own-2'))!)[SongKeys.PARAM_BASED_ON_SONG_ID], 'o!_a_c_g_f@dh_natalia_gwizd');
      await book.load();
      expect((await book.song('own-2'))!.content.basedOnSongId, 'o!_a_c_g_f@dh_natalia_gwizd');
    });

    test('zepsuta własna piosenka trafia do błędów, reszta działa', () async {
      await db.writeSongJsons({'zla': 'to nie json', 'bez-tytulu': jsonEncode({'parts': []})});
      await book.load();
      expect(book.errors.length, 2);
      expect(book.errors, containsAll(['zla', 'bez-tytulu']));
      expect(book.headers(SongPool.own).length, 1);
      expect(await book.song('zla'), isNull);
      expect(await own.songJson('zla'), isNull);
      await expectIndexed(db, {'own-1'});
    });

    test('zepsuta własna piosenka przeżywa zapis i usunięcie innych', () async {
      await db.writeSongJsons({'zla': 'to nie json'});
      await book.load();

      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect((await allOwnSongJsons(db))['zla'], 'to nie json');

      await own.delete('own-2');
      expect((await allOwnSongJsons(db))['zla'], 'to nie json');

      // Zapisana od nowa — już poprawna, zamiast zepsutej.
      await own.save(ownSong('zla', 'Naprawiona', 'tekst'));
      expect(book.header('zla')!.title, 'Naprawiona');
      expect(book.errors, isEmpty);
      expect(jsonDecode((await own.songJson('zla'))!)['title'], 'Naprawiona');
    });

    test('zepsutą własną piosenkę da się usunąć', () async {
      await db.writeSongJsons({'zla': 'to nie json'});
      await book.load();
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);

      expect(await own.delete('zla'), isTrue);
      expect(book.errors, isEmpty);
      expect((await allOwnSongJsons(db)).containsKey('zla'), isFalse);
      expect(await own.delete('zla'), isFalse);
      expect(book.headers(SongPool.own).map((h) => h.id), ['own-1']);

      await pumpEventQueue();
      expect(changes, [{'zla'}]);
      await subscription.cancel();
    });

    test('zapis wielu naraz, a złe id nie zmienia niczego', () async {
      await own.saveAll([
        ownSong('own-2', 'Ala ma kota', 'tekst'),
        ownSong('own-3', 'Bajka', 'tekst'),
      ]);
      expect(book.headers(SongPool.own).map((s) => s.title), ['Ala ma kota', 'Bajka', 'Zielona piosenka']);
      final Map<String, String> songJsons = await allOwnSongJsons(db);

      await expectLater(own.saveAll([
        ownSong('own-4', 'Cztery', 'tekst'),
        ownSong('o!_piec', 'Pięć', 'tekst'),
      ]), throwsArgumentError);
      expect(book.header('own-4'), isNull);
      expect(await allOwnSongJsons(db), songJsons);
    });

    test('pusty zapis wielu naraz nic nie robi', () async {
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);
      final Map<String, String> songJsons = await allOwnSongJsons(db);
      await own.saveAll([]);
      await pumpEventQueue();
      expect(await allOwnSongJsons(db), songJsons);
      expect(changes, isEmpty);
      await subscription.cancel();
    });

    test('nieudany zapis nie zmienia niczego — ani w bazie, ani w pamięci', () async {
      await db.writeSongJsons({'zla': 'to nie json'});
      await book.load();
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);
      final Map<String, String> before = await allOwnSongJsons(db);
      await failOwnSongWrites(db);

      await expectLater(own.save(ownSong('own-2', 'Ala ma kota', 'tekst')), throwsA(anything));
      expect(book.header('own-2'), isNull);
      await expectLater(own.save(ownSong('zla', 'Naprawiona', 'tekst')), throwsA(anything));
      expect(book.errors, ['zla']);
      expect(book.header('zla'), isNull);
      await expectLater(own.save(ownSong('own-1', 'Zmieniona', 'tekst')), throwsA(anything));
      expect(book.header('own-1')!.title, 'Zielona piosenka');
      expect(await book.search('Zmieniona', pools: const {SongPool.own}), isEmpty);
      expect(await book.search('Zielona', pools: const {SongPool.own}), {'own-1': SongSearchMatch.titleStart});
      await expectLater(own.delete('own-1'), throwsA(anything));
      expect(book.header('own-1'), isNotNull);
      expect((await book.song('own-1'))!.header.title, 'Zielona piosenka');
      await expectIndexed(db, {'own-1'});

      // Po naprawie zapis bierze stan sprzed nieudanych prób.
      await allowOwnSongWrites(db);
      await own.save(ownSong('own-3', 'Trzecia', 'tekst'));
      expect(await allOwnSongJsons(db), {...before, 'own-3': await own.songJson('own-3')});
      await pumpEventQueue();
      expect(changes, [{'own-3'}]);
      await subscription.cancel();
    });

    test('nakładające się zapisy i usunięcia nie gubią się', () async {
      await Future.wait([
        own.save(ownSong('own-2', 'Ala ma kota', 'tekst')),
        own.save(ownSong('own-3', 'Bajka', 'tekst')),
      ]);
      expect((await allOwnSongJsons(db)).keys, unorderedEquals(['own-1', 'own-2', 'own-3']));
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-2', 'own-3', 'own-1']);

      await Future.wait([
        own.delete('own-2'),
        own.save(ownSong('own-4', 'Cztery', 'tekst')),
        own.delete('own-1'),
      ]);
      expect((await allOwnSongJsons(db)).keys, unorderedEquals(['own-3', 'own-4']));
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-3', 'own-4']);
      await expectIndexed(db, {'own-3', 'own-4'});

      // Load w trakcie zapisu widzi zapisaną bazę.
      await Future.wait([own.save(ownSong('own-5', 'Pięć', 'tekst')), own.load()]);
      expect((await allOwnSongJsons(db)).keys, unorderedEquals(['own-3', 'own-4', 'own-5']));
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-3', 'own-4', 'own-5']);
    });

    test('load przed zapisem w kolejce nie gubi zapisanej piosenki', () async {
      await Future.wait([own.load(), own.save(ownSong('own-2', 'Druga', 'tekst'))]);
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-2', 'own-1']);
      expect(own.header('own-2'), isNotNull);
      expect(await own.delete('own-2'), isTrue);
      expect(own.header('own-2'), isNull);
    });

    test('dwa nakładające się usunięcia: usuwa jedno, zmiana raz', () async {
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);
      expect(await Future.wait([own.delete('own-1'), own.delete('own-1')]), [true, false]);
      await pumpEventQueue();
      expect(changes, [{'own-1'}]);
      expect(own.headers(SongPool.own), isEmpty);
      await subscription.cancel();
    });

    test('nieudany zapis nie blokuje następnego w kolejce', () async {
      await db.customStatement(
        "CREATE TRIGGER fail_own_2 BEFORE INSERT ON own_song_codes WHEN NEW.id = 'own-2'"
        " BEGIN SELECT RAISE(ABORT, 'zapis nieudany'); END",
      );
      final Future<void> failed = own.save(ownSong('own-2', 'Druga', 'tekst'));
      final Future<void> next = own.save(ownSong('own-3', 'Trzecia', 'tekst'));
      await expectLater(failed, throwsA(anything));
      await next;
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-3', 'own-1']);
      await expectIndexed(db, {'own-1', 'own-3'});
    });

    test('szukanie w pustym zbiorze pul — pusto', () async {
      expect(await book.search('Zielona', pools: const {}), isEmpty);
      expect(await book.search('Zielona', pools: const {SongPool.own}), isNotEmpty);
    });

    test('własna piosenka nie zasłoni piosenki śpiewnika', () async {
      const String id = 'o!_a_c_g_f@dh_natalia_gwizd';
      final Song bookSong = (await book.song(id))!;
      final Map<String, String> songJsons = await allOwnSongJsons(db);

      await expectLater(own.save(ownSong(id, 'Podróbka', 'tekst')), throwsArgumentError);
      expect(await allOwnSongJsons(db), songJsons);

      // Tak zapisana (np. stara apka) leży w bazie jak zepsuta.
      await db.writeSongJsons({id: _ownSongJson('Podróbka', 'tekst')});
      await book.load();
      expect(book.errors, contains(id));
      expect(book.header(id)!.isOfficial, isTrue);
      expect((await book.song(id))!.sameAs(bookSong), isTrue);

      // Zostaje w bazie, jak każda zepsuta własna piosenka.
      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect((await allOwnSongJsons(db))[id], isNotNull);
      expect(await own.search('Podróbka', pools: const {SongPool.own}), isEmpty);
    });
  });

  group('SongBook.open', (){

    const String published = 'o!_a_c_g_f@dh_natalia_gwizd';

    late DriftOwnSongStore own;
    late _UserStates userStates;
    late SongBook book;

    Song ownSong(String id, String title, String text) => Song.fromMap(id, jsonDecode(_ownSongJson(title, text)));

    setUp(() async {
      own = DriftOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'Pierwsza zwrotka')}));
      userStates = _UserStates();
      book = SongBook(
        published: DriftPublishedSongStore(inMemoryPublishedDb),
        own: own,
        userStates: userStates,
        openedCapacity: 2,
      );
      await book.load();
    });

    tearDown(() => book.close());

    test('pełna piosenka ze stanem użytkownika czytanym na bieżąco', () async {
      final DisplayedSong displayed = (await book.open(published))!;
      expect(displayed.song.sameAs((await book.song(published))!), isTrue);
      expect(displayed.state, SongUserState.none);

      await userStates.setChordShift(published, 2);
      expect(displayed.state.chordShift, 2);
      expect(displayed.chords, displayed.content.chordsShiftedBy(2));

      expect(await book.open('o!_nie_ma'), isNull);
      expect(await book.open('own-nie-ma'), isNull);
    });

    test('otwarta czeka w pamięci: to samo otwarcie, także bez czekania', () async {
      expect(book.opened(published), isNull);
      final Future<DisplayedSong?> first = book.open(published);
      // Drugie otwarcie w trakcie odczytu czeka na ten sam.
      expect(await book.open(published), same(await first));
      expect(book.opened(published), same(await first));
    });

    test('pamięć: najwyżej openedCapacity, zapomina najdawniej otwieraną', () async {
      final List<String> ids = [for(final header in book.headers(SongPool.official).take(3)) header.id];
      await book.open(ids[0]);
      await book.open(ids[1]);
      book.opened(ids[0]); // Otwarta znowu — teraz najdawniej ids[1].
      await book.open(ids[2]);
      expect(book.opened(ids[1]), isNull);
      expect(book.opened(ids[0]), isNotNull);
      expect(book.opened(ids[2]), isNotNull);
    });

    test('prefetch otwiera z wyprzedzeniem, błędy pomija', () async {
      book.prefetch([published, 'own-1', 'o!_nie_ma']);
      await pumpEventQueue(times: 50);
      expect(book.opened(published), isNotNull);
      expect(book.opened('own-1'), isNotNull);
      expect(book.opened('o!_nie_ma'), isNull);
    });

    test('błąd odczytu: prefetch go pomija, open go zgłasza, potem odczyt można ponowić', () async {
      final _FlakyOwnSongStore flaky = _FlakyOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'Pierwsza zwrotka')}));
      final SongBook flakyBook = SongBook(own: flaky, userStates: userStates);
      await flakyBook.load();
      try {
        // Błąd z prefetch nie wychodzi na zewnątrz (ani jako nieobsłużony).
        flakyBook.prefetch(['own-1']);
        await pumpEventQueue();
        expect(flaky.reads, 1);
        expect(flakyBook.opened('own-1'), isNull);

        // Nieudane otwarcie nie zostaje w pamięci jako trwający odczyt.
        await expectLater(flakyBook.open('own-1'), throwsStateError);
        expect(flaky.reads, 2);

        flaky.failing = false;
        expect((await flakyBook.open('own-1'))!.header.title, 'Zielona piosenka');
        expect(flakyBook.opened('own-1'), isNotNull);
      } finally {
        await flakyBook.close();
      }
    });

    test('zmiana własnej: zapomniana jeszcze przed końcem zapisu, ogłoszona w changes', () async {
      final List<Set<String>> changes = [];
      final subscription = book.changes.listen(changes.add);
      final DisplayedSong before = (await book.open('own-1'))!;
      await book.open(published);

      await own.save(ownSong('own-1', 'Zielona piosenka', 'Nowa zwrotka'));
      expect(book.opened('own-1'), isNull);
      expect(book.opened(published), isNotNull);
      final DisplayedSong after = (await book.open('own-1'))!;
      expect(after.content.text, startsWith('Nowa zwrotka'));
      expect(before.content.text, startsWith('Pierwsza zwrotka'));

      await own.delete('own-1');
      expect(book.opened('own-1'), isNull);
      expect(await book.open('own-1'), isNull);

      await pumpEventQueue();
      expect(changes, [{'own-1'}, {'own-1'}]);
      await subscription.cancel();
    });

    test('odczyt zaczęty przed zmianą nie trafia do pamięci', () async {
      final Future<DisplayedSong?> reading = book.open('own-1');
      await own.save(ownSong('own-1', 'Zielona piosenka', 'Nowa zwrotka'));
      await reading;
      expect(book.opened('own-1'), isNull);
      expect((await book.open('own-1'))!.content.text, startsWith('Nowa zwrotka'));
    });

    test('zamknięcie w trakcie ponownego load: load kończy się bez błędu', () async {
      final List<Set<String>> changes = [];
      final subscription = book.changes.listen(changes.add);
      final Future<void> reloading = book.load();
      await book.close();
      await reloading;
      await pumpEventQueue();
      expect(changes, isEmpty);
      await subscription.cancel();
    });

    test('ponowne load zapomina otwarte i ogłasza w changes wszystkie piosenki', () async {
      final List<Set<String>> changes = [];
      final subscription = book.changes.listen(changes.add);
      await book.open(published);
      await book.load();
      expect(book.opened(published), isNull);
      await pumpEventQueue();
      expect(changes, hasLength(1));
      expect(changes.single, containsAll([published, 'own-1']));
      await subscription.cancel();
    });
  });
  group('źródła: cykl życia i pule', (){

    Matcher throwsStateErrorNow = throwsA(isA<StateError>());

    /// Każda metoda źródła poza `pools` i `close` rzuca [StateError].
    Future<void> expectUnusable(SongStore store) async {
      expect(() => store.errors, throwsStateErrorNow);
      expect(() => store.headers(store.pools.first), throwsStateErrorNow);
      expect(() => store.header('o!_a'), throwsStateErrorNow);
      await expectLater(store.song(store.pools.first.idPrefix), throwsStateError);
      await expectLater(store.songs(store.pools.first), throwsStateError);
      await expectLater(store.search('a', pools: store.pools), throwsStateError);
      await expectLater(store.search('', pools: store.pools), throwsStateError);
      switch(store){
        case PublishedSongStore():
          await expectLater(store.contributorRefs(SongPool.official), throwsStateError);
        case OwnSongStore():
          await expectLater(store.songJson('own-1'), throwsStateError);
          await expectLater(store.save(Song.fromMap('own-2', jsonDecode(_ownSongJson('Druga', 'tekst')))), throwsStateError);
          await expectLater(store.saveAll(const []), throwsStateError);
          await expectLater(store.delete('own-1'), throwsStateError);
      }
    }

    test('śpiewnik: przed load i po close każda metoda rzuca', () async {
      final store = DriftPublishedSongStore.fromAsset(_CountingAsset(dbBytes, 'v1'), path: newDbPath());
      expect(store.pools, {SongPool.official, SongPool.hidden});
      await expectUnusable(store);
      await store.load();
      expect(store.headers(SongPool.official), isNotEmpty);
      await store.close();
      await store.close();
      await expectUnusable(store);
      await expectLater(store.load(), throwsStateError);
    });

    test('śpiewnik: nakładające się pierwsze load otwierają bazę raz', () async {
      int opened = 0;
      final store = DriftPublishedSongStore(() async {
        opened++;
        return PublishedSongsDb(NativeDatabase.memory());
      });
      await Future.wait([store.load(), store.load(), store.load()]);
      expect(opened, 1);
      expect(store.headers(SongPool.official), isEmpty);
      await store.close();
    });

    test('śpiewnik: close w trakcie otwierania bazy zamyka ją, store zostaje zamknięty', () async {
      final Completer<PublishedSongsDb> opening = Completer();
      final store = DriftPublishedSongStore(() => opening.future);
      final Future<void> loading = store.load();
      final Future<void> closing = store.close();
      await pumpEventQueue();

      final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.memory());
      opening.complete(db);
      await loading;
      await closing;
      await expectUnusable(store);
      await expectLater(store.load(), throwsStateError);
      // Baza została zamknięta: odczyt rzuca.
      await expectLater(db.readHeaders(), throwsA(anything));
    });

    test('SongBook: close w trakcie load — load kończy się bez błędu i nie wczytuje kolejnych źródeł', () async {
      final slow = _SlowOfficialStore();
      int ownOpened = 0;
      final book = SongBook(published: slow, own: DriftOwnSongStore(() {
        ownOpened++;
        return ownSongsDbInMemory(const {});
      }));
      final Future<void> loading = book.load();
      await book.close();
      slow.loading.complete();
      await loading;
      expect(slow.loads, 1);
      // `own.load` po zamknięciu rzuciłby StateError.
      expect(ownOpened, 0);
      await expectLater(book.load(), throwsStateError);
    });

    test('SongBook: load w trakcie innego czeka na jego koniec, potem ogłasza zmiany raz', () async {
      final store = _StepOfficialStore();
      final book = SongBook(published: store);
      final List<Set<String>> changes = [];
      final subscription = book.changes.listen(changes.add);

      final Future<void> first = book.load();
      final Future<void> second = book.load();
      await pumpEventQueue();
      expect(store.loads, hasLength(1));

      store.loads[0].complete();
      await first;
      await pumpEventQueue();
      expect(store.loads, hasLength(2));
      expect(changes, isEmpty);

      store.loads[1].complete();
      await second;
      await pumpEventQueue();
      expect(changes, [{'o!_a'}]);
      await subscription.cancel();
      await book.close();
    });

    test('SongBook: błąd load nie zatrzymuje czekającego', () async {
      final store = _StepOfficialStore();
      final book = SongBook(published: store);
      final Future<void> first = book.load();
      final Future<void> second = book.load();
      store.loads[0].completeError(StateError('zepsuta baza'));
      await expectLater(first, throwsStateError);
      await pumpEventQueue();
      store.loads[1].complete();
      await second;
      expect(book.headers(SongPool.official), hasLength(1));
      await book.close();
    });

    test('SongBook: close, gdy load czeka na poprzednie — czekające kończy się bez błędu i nie wczytuje', () async {
      final store = _StepOfficialStore();
      final book = SongBook(published: store);
      final Future<void> first = book.load();
      final Future<void> second = book.load();
      await book.close();
      store.loads[0].complete();
      await first;
      await second;
      expect(store.loads, hasLength(1));
      await expectLater(book.load(), throwsStateError);
    });

    test('SongBook: close kilka razy — źródła zamknięte raz, każde wołanie czeka na koniec', () async {
      final store = _StepOfficialStore();
      final book = SongBook(published: store);
      final Future<void> closing = book.close();
      final Future<void> again = book.close();
      await Future.wait([closing, again]);
      await book.close();
      expect(store.closes, 1);
    });

    test('SongBook: dwa źródła tej samej puli — ArgumentError', (){
      expect(() => SongBook(
        published: _OwnPoolStore(),
        own: DriftOwnSongStore(() => ownSongsDbInMemory(const {})),
      ), throwsArgumentError);
    });

    test('własne: przed load i po close każda metoda rzuca', () async {
      final store = DriftOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'tekst')}));
      expect(store.pools, {SongPool.own});
      await expectUnusable(store);
      await store.load();
      expect(store.headers(SongPool.own), isNotEmpty);
      await store.close();
      await store.close();
      await expectUnusable(store);
      await expectLater(store.load(), throwsStateError);
    });

    test('spis bez kopiowania przy każdym wołaniu i niezmienny', () async {
      final store = DriftOwnSongStore(() => ownSongsDbInMemory({'own-1': _ownSongJson('Zielona piosenka', 'tekst')}));
      await store.load();
      addTearDown(store.close);
      expect(store.headers(SongPool.own), same(store.headers(SongPool.own)));
      expect(() => store.headers(SongPool.own).clear(), throwsUnsupportedError);
      expect(() => store.errors.add('x'), throwsUnsupportedError);
    });

    test('SongBook pyta źródło tylko o jego pule', () async {
      final fake = _OfficialOnlyStore();
      final book = SongBook(published: fake);
      await book.load();
      expect(book.headers(SongPool.official).single.id, 'o!_a');
      expect(book.headers(SongPool.hidden), isEmpty);
      expect(book.header('oc!_a'), isNull);
      expect(await book.songs(SongPool.hidden), isEmpty);
      expect(await book.contributorRefs(SongPool.hidden), isEmpty);
      expect((await book.contributorRefs(SongPool.official)).keys, ['o!_a']);
      expect(await book.search('a', pools: {SongPool.hidden, SongPool.own}), isEmpty);
      expect(await book.search('a'), {'o!_a': SongSearchMatch.titleStart});
      expect(fake.searched, [{SongPool.official}]);
      await book.close();
    });
  });
}
