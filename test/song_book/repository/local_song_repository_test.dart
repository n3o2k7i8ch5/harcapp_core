import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:harcapp_core/song_book/own_songs/file_own_songs_store.dart';
import 'package:harcapp_core/song_book/published_songs/db/open_native.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_codec.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_store.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/repository/local_song_repository.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/song_header.dart';
import 'package:harcapp_core/song_book/song_pool.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/song_book/song_text.dart';

class _FakeOwnStore implements OwnSongsFileStorage{
  Map<String, String> codes;
  int writes = 0;
  _FakeOwnStore(this.codes);
  @override
  Future<Map<String, String>> readAll() async => Map.of(codes);
  @override
  Future<void> writeAll(Map<String, String> codes) async { this.codes = codes; writes++; }
}

/// Plik bazy z assetów; liczy kopiowania.
class _CountingAsset implements PublishedSongsAsset{
  final Uint8List bytes;
  String currentVersion;
  int loads = 0;
  _CountingAsset(this.bytes, this.currentVersion);
  @override
  Future<String?> version() async => currentVersion;
  @override
  Future<Uint8List> load() async { loads++; return bytes; }
}

String _ownCode(String title, String text) => jsonEncode({
  'title': title,
  'text_authors': ['Ja'],
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

void main(){

  final PublishedSongsYaml yaml = PublishedSongsYaml.read('.');
  final Map<String, Map> yamlSongs = {for(final (id, song) in [...yaml.official, ...yaml.hidden]) id: song};
  final Uint8List dbBytes = File(PublishedSongsYaml.dbFile).readAsBytesSync();

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory tmp;
  setUpAll(() => tmp = Directory.systemTemp.createTempSync('song_db_'));
  tearDownAll(() => tmp.deleteSync(recursive: true));
  int files = 0;
  String newDbPath() => '${tmp.path}/songs_${files++}.db';

  group('plik bazy śpiewnika', (){
    final List<PublishedSongEntry> entries = PublishedSongsDbFile.read(PublishedSongsYaml.dbFile);

    test('wszystkie piosenki z YAML-i, w kolejności śpiewnika', (){
      expect([for(final e in entries) e.id], [for(final (id, _) in [...yaml.official, ...yaml.hidden]) id]);
      for(final e in entries)
        expect(e.song, equals(yamlSongs[e.id]), reason: e.id);
    });

    // Generator nie zna Fluttera — tu sprawdzamy, że apka i strona przeczytają
    // każdą piosenkę.
    test('każda piosenka czyta się jako nagłówek i SongRaw', (){
      final List<String> broken = [];
      for(final (:pool, :id, :song) in entries){
        try {
          SongHeader.fromSongMap(id, pool, song);
          SongRaw.fromApiRespMap(id, song);
        } on Object catch(e){
          broken.add('$id: $e');
        }
      }
      expect(broken, isEmpty);
    });

    test('wiersz: nagłówek i części bez powtórzeń, razem cała piosenka', (){
      final (id, song) = yaml.official.first;
      final row = publishedSongRow(pool: SongPool.official, id: id, position: 0, song: song);
      expect(songMapOf(row.headerMap.value, row.body.value), equals(song));
      expect(decodeSongBody(row.body.value).keys, everyElement(isIn(['parts', 'refren'])));
      expect(jsonDecode(songCodeOf(row.headerMap.value, row.body.value)), equals(song));
      expect(jsonDecode(row.headerMap.value), headerMapOf(song));
      expect(jsonDecode(row.headerMap.value).containsKey('parts'), isFalse);
      expect(row.searchText.value, searchableString(SongContent.fromSongMap(song).text));
    });

    test('generator nie zbuduje bazy z piosenką, której nie da się odczytać', () async {
      final yaml = PublishedSongsYaml([('o!_zla', {'title': 'Zła', 'parts': 5})], []);
      await expectLater(PublishedSongsDbFile.build(yaml, newDbPath()), throwsFormatException);
    });

    test('wersja w pliku bazy zgadza się z YAML-ami', (){
      expect(PublishedSongsDbFile.versionIn(PublishedSongsYaml.dbFile), PublishedSongsDbFile.versionOf(yaml));
    });
  });

  group('kopia bazy w apce', (){
    test('kopiowana przy pierwszym otwarciu i po zmianie wersji, poza tym nie', () async {
      final asset = _CountingAsset(dbBytes, 'v1');
      final String path = newDbPath();

      Future<int> count() async {
        final PublishedSongsDb db = await openPublishedSongsDb(asset, path: path);
        try {
          return (await db.select(db.songs).get()).length;
        } finally {
          await db.close();
        }
      }

      expect(await count(), yamlSongs.length);
      expect(asset.loads, 1);
      expect(await count(), yamlSongs.length);
      expect(asset.loads, 1);
      asset.currentVersion = 'v2';
      expect(await count(), yamlSongs.length);
      expect(asset.loads, 2);
    });
  });

  group('SongHeader i SongRaw czytają metadane tak samo', (){
    test('bez tytułu — błąd w obu', (){
      final Map map = {'parts': []};
      expect(() => SongHeader.fromSongMap('o!_x', SongPool.official, map), throwsA(anything));
      expect(() => SongRaw.fromApiRespMap('o!_x', map), throwsA(anything));
    });

    test('stary link do YouTube i śmieci w listach', (){
      final Map map = {
        'title': 'Stara',
        'yt_link': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'performers': [null, 'Ktoś'],
        'tags': ['', 'Harcerskie'],
      };
      final header = SongHeader.fromSongMap('o!_stara', SongPool.official, map);
      final raw = SongRaw.fromApiRespMap('o!_stara', map);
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
    });
  });

  group('LocalSongRepository', (){

    late _FakeOwnStore store;
    late LocalSongRepository repo;

    setUp(() async {
      store = _FakeOwnStore({'own-1': _ownCode('Zielona piosenka', 'Moja własna zwrotka')});
      final String path = newDbPath();
      repo = LocalSongRepository(
        published: DriftPublishedSongsStore.fromAsset(_CountingAsset(dbBytes, 'v1'), path: path),
        own: FileOwnSongsStore(store),
      );
      await repo.open();
    });

    tearDown(() => repo.close());

    test('ponowne open odświeża to samo repozytorium', () async {
      final String id = repo.headers(SongPool.official).first.id;
      store.codes['own-2'] = _ownCode('Druga', 'tekst');
      final Future<void> refresh = repo.open();
      // W trakcie odświeżania spis zostaje.
      expect(repo.header(id), isNotNull);
      expect(repo.header('own-1'), isNotNull);
      await refresh;
      expect(repo.header('own-2')!.title, 'Druga');
      expect(repo.header(id), isNotNull);
    });

    test('nagłówki z bazy jak z YAML-i', (){
      for(final header in repo.headers(SongPool.official).take(200)){
        final expected = SongHeader.fromSongMap(header.id, SongPool.official, yamlSongs[header.id]!);
        expect(header.title, expected.title);
        expect(header.authors, expected.authors);
        expect(header.tags, expected.tags);
        expect(header.hasChords, expected.hasChords);
        expect(header.releaseDate, expected.releaseDate);
        expect(header.youtubeVideoId, expected.youtubeVideoId);
      }
      expect(repo.headers(SongPool.hidden).every((h) => h.isHidden), isTrue);
    });

    test('kody całej puli w kolejności śpiewnika', () async {
      final codes = await repo.allCodes(SongPool.hidden);
      expect(codes.keys, repo.headers(SongPool.hidden).map((h) => h.id));
      expect(jsonDecode(codes.values.first), yamlSongs[codes.keys.first]);
      expect((await repo.allCodes(SongPool.own)).keys, ['own-1']);
    });

    test('% i _ we frazie to zwykłe znaki', () async {
      expect(await repo.idsWithText('%'), isEmpty);
      expect(await repo.idsWithText('_'), isEmpty);
    });

    test('bez bazy — same własne piosenki', () async {
      final own = LocalSongRepository(own: FileOwnSongsStore(store));
      await own.open();
      expect(own.headers(SongPool.official), isEmpty);
      expect(own.header('own-1')!.title, 'Zielona piosenka');
      expect(await own.code('o!_a_c_g_f@dh_natalia_gwizd'), isNull);
      expect(await own.idsWithText(searchableString('Moja własna')), {'own-1'});
      await own.close();
    });

    test('spis i opis po id ze wszystkich pul', (){
      expect(repo.headers(SongPool.own).single.title, 'Zielona piosenka');
      final first = repo.headers(SongPool.official).first;
      expect(repo.header(first.id), same(first));
      expect(repo.header('own-1')!.isOwn, isTrue);
      expect(repo.header('nie-ma'), isNull);
    });

    test('kod i treść piosenki', () async {
      final String id = repo.headers(SongPool.official).first.id;
      final String? code = await repo.code(id);
      final SongContent? content = await repo.content(id);
      expect(content!.text, SongContent.fromSongMap(jsonDecode(code!)).text);
      expect(content.text, isNotEmpty);
      expect(content.parts, isNotEmpty);
      expect(await repo.code('nie-ma'), isNull);
      expect(await repo.content('nie-ma'), isNull);
    });

    test('szukanie po słowach', () async {
      final ids = await repo.idsWithText(searchableString('Moja własna zwrotka'));
      expect(ids, {'own-1'});
      final official = await repo.idsWithText(searchableString('Spadając poprzez przestrzeń'), pools: {SongPool.official});
      expect(official, contains('o!_a_c_g_f@dh_natalia_gwizd'));
    });

    test('SongSearchEntry z metadanych i dopasowania słów', () async {
      final phrase = searchableString('poprzez przestrzeń czasu');
      final textIds = await repo.idsWithText(phrase);
      final header = repo.header('o!_a_c_g_f@dh_natalia_gwizd')!;
      expect(SongSearchEntry(header, textMatches: (_) => textIds.contains(header.id)).match(phrase), SongMatch.text);
      expect(SongSearchEntry(header, textMatches: (_) => false).match(searchableString('a C G')), SongMatch.titleStart);
    });

    test('zapis i usunięcie własnej piosenki', () async {
      await repo.saveOwn('own-2', _ownCode('Ala ma kota', 'tekst'));
      expect(repo.headers(SongPool.own).map((s) => s.title), ['Ala ma kota', 'Zielona piosenka']);
      expect(store.codes.keys, containsAll(['own-1', 'own-2']));

      await repo.saveOwn('own-2', _ownCode('Ala ma psa', 'tekst'));
      expect(repo.header('own-2')!.title, 'Ala ma psa');
      expect(repo.headers(SongPool.own).length, 2);

      expect(await repo.deleteOwn('own-2'), isTrue);
      expect(await repo.deleteOwn('own-2'), isFalse);
      expect(repo.header('own-2'), isNull);
      expect(store.codes.keys, ['own-1']);
    });

    test('zepsuta własna piosenka trafia do błędów, reszta działa', () async {
      store.codes['zla'] = 'to nie json';
      store.codes['bez-tytulu'] = jsonEncode({'parts': []});
      await repo.open();
      expect(repo.errors.length, 2);
      expect(repo.errors, containsAll(['zla', 'bez-tytulu']));
      expect(repo.headers(SongPool.own).length, 1);
    });

    test('zepsuta własna piosenka przeżywa zapis i usunięcie innych', () async {
      store.codes['zla'] = 'to nie json';
      await repo.open();

      await repo.saveOwn('own-2', _ownCode('Ala ma kota', 'tekst'));
      expect(store.codes['zla'], 'to nie json');

      await repo.deleteOwn('own-2');
      expect(store.codes['zla'], 'to nie json');

      // Zapisana od nowa — już poprawna, zamiast zepsutej.
      await repo.saveOwn('zla', _ownCode('Naprawiona', 'tekst'));
      expect(repo.header('zla')!.title, 'Naprawiona');
      expect(jsonDecode(store.codes['zla']!)['title'], 'Naprawiona');
    });

    test('zapis wielu naraz: jeden zapis, a zły kod nie zmienia niczego', () async {
      final int writes = store.writes;
      await repo.saveOwnAll({
        'own-2': _ownCode('Ala ma kota', 'tekst'),
        'own-3': _ownCode('Bajka', 'tekst'),
      });
      expect(store.writes, writes + 1);
      expect(repo.headers(SongPool.own).map((s) => s.title), ['Ala ma kota', 'Bajka', 'Zielona piosenka']);

      await expectLater(repo.saveOwnAll({
        'own-4': _ownCode('Cztery', 'tekst'),
        'own-5': 'to nie json',
      }), throwsA(anything));
      expect(repo.header('own-4'), isNull);
      expect(store.writes, writes + 1);
    });

    test('własna piosenka nie zasłoni piosenki śpiewnika', () async {
      const String id = 'o!_a_c_g_f@dh_natalia_gwizd';
      final String? bookCode = await repo.code(id);
      final int writes = store.writes;

      await expectLater(repo.saveOwn(id, _ownCode('Podróbka', 'tekst')), throwsArgumentError);
      expect(store.writes, writes);

      store.codes[id] = _ownCode('Podróbka', 'tekst');
      await repo.open();
      expect(repo.errors, contains(id));
      expect(repo.header(id)!.isOfficial, isTrue);
      expect(await repo.code(id), bookCode);

      // Zostaje w pliku, jak każda zepsuta własna piosenka.
      await repo.saveOwn('own-2', _ownCode('Ala ma kota', 'tekst'));
      expect(store.codes[id], isNotNull);
    });
  });
}
