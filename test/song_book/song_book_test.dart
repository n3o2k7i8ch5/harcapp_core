import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:harcapp_core/song_book/own_songs/tmp_file_own_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/db/open_native.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/published_songs_asset.dart';
import 'package:harcapp_core/song_book/songs_db/song_rows.dart';
import 'package:harcapp_core/song_book/songs_db/song_search_index.dart';
import 'package:harcapp_core/song_book/published_songs/published_song_store.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/song_book/song_text.dart';

import 'published_songs_fixture.dart';

class _FakeTmpOwnSongsFile implements TmpOwnSongsFileStorage{
  Map<String, String> codes;
  int writes = 0;
  _FakeTmpOwnSongsFile(this.codes);
  @override
  Future<Map<String, String>> readAll() async => Map.of(codes);
  @override
  Future<void> writeAll(Map<String, String> codes) async {
    if(failNextWrites > 0){
      failNextWrites--;
      throw const FileSystemException('zapis nieudany');
    }
    if(failWrites) throw const FileSystemException('zapis nieudany');
    this.codes = codes;
    writes++;
  }
  bool failWrites = false;
  /// Ile najbliższych zapisów ma się nie udać.
  int failNextWrites = 0;
}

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
    late final List<PublishedSongEntry> entries;
    setUpAll(() async => entries = await publishedSongEntries());

    // Zapis piosenki z bazy (`Song.toMap`) to dokładnie plik YAML.
    test('wszystkie piosenki z YAML-i, w kolejności śpiewnika', (){
      expect([for(final e in entries) e.id], [for(final (id, _) in [...yaml.official, ...yaml.hidden]) id]);
      for(final e in entries)
        expect(e.song, equals(yamlSongs[e.id]), reason: e.id);
    });

    // Generator czyta piosenki przez `Song.fromMap` — tu także edytor.
    test('każda piosenka czyta się jako nagłówek, treść i SongRaw', (){
      final List<String> broken = [];
      for(final (:id, :song) in entries){
        try {
          Song.fromMap(id, song);
          SongRaw.fromApiRespMap(id, song);
        } on Object catch(e){
          broken.add('$id: $e');
        }
      }
      expect(broken, isEmpty);
    });

    test('wiersze: kolumna na pole, części i osoby osobno', (){
      final (id, song) = yaml.official.firstWhere((s) => s.$2['refren'] != null && (s.$2['add_pers'] as List).isNotEmpty);
      final rows = songRows(Song.fromMap(id, song), position: 0);
      expect(rows.song.title.value, song['title']);
      expect(jsonDecode(rows.song.authors.value), song['text_authors']);
      expect(rows.parts.first.kind.value, SongPartKind.refren);
      expect(rows.parts.first.partText.value, (song['refren'] as Map)['text']);
      expect(rows.parts.length, 1 + (song['parts'] as List).length);
      expect(rows.contributors.length, (song['add_pers'] as List).length);
    });

    test('wiersze osób: adres ujednolicony, pusty to brak adresu', (){
      final rows = songRows(Song.fromMap('own-x', {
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
      final (id, song) = yaml.official.firstWhere((s) => (s.$2['hid_titles'] as List?)?.isNotEmpty??false);
      final Song(:header, :content) = Song.fromMap(id, song);
      final rows = songRows(Song(header, content), position: 3);
      final row = rows.song;
      expect(row.title.value, header.title);
      expect(jsonDecode(row.performers.value), header.performers);
      expect(jsonDecode(row.tags.value), header.tags);
      expect(row.ytVideoId.value, header.youtubeVideoId);
      final index = rows.index;
      expect(index.songId.value, id);
      expect(index.position.value, 3);
      expect(index.hasChords.value, content.hasChords);
      final search = SongSearchFields.of(Song(header, content));
      expect(rows.search, songSearchRows(id, search));
      expect(rows.search.take(1 + content.hidTitles.length).map((r) => r.words),
          [header.title, ...content.hidTitles].map(searchableWords).where((w) => w.isNotEmpty));
      expect(rows.search.map((r) => r.words), contains(searchableWords(SongText.fromSongMap(song).text)));
    });

    test('YAML ze starym yt_link — generator zamienia link na id', (){
      final dir = Directory('${tmp.path}/yaml_${files++}/${PublishedSongsYaml.officialDir}')..createSync(recursive: true);
      File('${dir.path}/o!_stara.yaml').writeAsStringSync(songToYaml('o!_stara', {'title': 'Stara', 'yt_link': 'https://youtu.be/dQw4w9WgXcQ'}));
      final (_, song) = PublishedSongsYaml.read(dir.parent.parent.path).official.single;
      expect(song, {'title': 'Stara', SongKeys.PARAM_YT_VIDEO_ID: 'dQw4w9WgXcQ'});
    });

    test('generator nie zbuduje bazy z piosenką, której nie da się odczytać', () async {
      final yaml = PublishedSongsYaml([('o!_zla', {'title': 'Zła', 'parts': 5})], []);
      await expectLater(PublishedSongsDbFile.build(yaml, newDbPath()), throwsFormatException);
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
      expect(() => Song.fromMap('o!_x', map), throwsA(anything));
      expect(() => SongRaw.fromApiRespMap('o!_x', map), throwsA(anything));
    });

    test('metadane treści: nagłówek, treść i SongRaw zgodne', () async {
      for(final (:id, :song) in (await publishedSongEntries()).take(300)){
        final Song(:header, :content) = Song.fromMap(id, song);
        final raw = SongRaw.fromApiRespMap(id, song);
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

  group('SongBook', (){

    late _FakeTmpOwnSongsFile file;
    late TmpFileOwnSongStore own;
    late SongBook book;

    Song ownSong(String id, String title, String text) => Song.fromMap(id, jsonDecode(_ownCode(title, text)));

    setUp(() async {
      file = _FakeTmpOwnSongsFile({'own-1': _ownCode('Zielona piosenka', 'Moja własna zwrotka')});
      own = TmpFileOwnSongStore(file);
      book = SongBook(
        published: PublishedSongStore.fromAsset(_CountingAsset(dbBytes, 'v1'), path: newDbPath()),
        own: own,
      );
      await book.load();
    });

    tearDown(() => book.close());

    test('ponowne load odświeża ten sam śpiewnik', () async {
      final String id = book.headers(SongPool.official).first.id;
      file.codes['own-2'] = _ownCode('Druga', 'tekst');
      final Future<void> refresh = book.load();
      // W trakcie odświeżania spis zostaje.
      expect(book.header(id), isNotNull);
      expect(book.header('own-1'), isNotNull);
      await refresh;
      expect(book.header('own-2')!.title, 'Druga');
      expect(book.header(id), isNotNull);
    });

    // Z kolumn bazy — tylko pola nagłówka; resztę daje cała piosenka.
    test('nagłówki z bazy jak z YAML-i', (){
      for(final pool in [SongPool.official, SongPool.hidden])
        for(final header in book.headers(pool)){
          final expected = Song.fromMap(header.id, yamlSongs[header.id]!).header;
          expect(header.pool, pool);
          expect(header.title, expected.title);
          expect(header.performers, expected.performers);
          expect(header.tags, expected.tags);
          expect(header.hasChords, expected.hasChords);
          expect(header.youtubeVideoId, expected.youtubeVideoId);
        }
      expect(book.headers(SongPool.hidden).every((h) => h.isHidden), isTrue);
    });

    test('piosenki całej puli w kolejności śpiewnika', () async {
      final songs = await book.songs(SongPool.hidden);
      expect(songs.map((s) => s.id), book.headers(SongPool.hidden).map((h) => h.id));
      expect(songs.first.toMap(), yamlSongs[songs.first.id]);
      expect((await book.songs(SongPool.own)).map((s) => s.id), ['own-1']);
    });

    test('własna piosenka ze starym yt_link — w pliku i przy zapisie dostaje id', () async {
      final Map oldSong = {...jsonDecode(_ownCode('Stara', 'tekst')) as Map, 'yt_link': 'https://youtu.be/dQw4w9WgXcQ'};
      file.codes['own-old'] = jsonEncode(oldSong);
      await book.load();
      expect(book.header('own-old')!.youtubeVideoId, 'dQw4w9WgXcQ');
      expect((await book.song('own-old'))!.toMap(), isNot(contains('yt_link')));

      await own.save(Song.fromMap('own-saved', oldSong));
      expect(book.header('own-saved')!.youtubeVideoId, 'dQw4w9WgXcQ');
      expect(jsonDecode(file.codes['own-saved']!)[SongKeys.PARAM_YT_VIDEO_ID], 'dQw4w9WgXcQ');
    });

    test('bez bazy — same własne piosenki', () async {
      final onlyOwn = SongBook(own: TmpFileOwnSongStore(file));
      await onlyOwn.load();
      expect(onlyOwn.headers(SongPool.official), isEmpty);
      expect(onlyOwn.header('own-1')!.title, 'Zielona piosenka');
      expect(await onlyOwn.song('o!_a_c_g_f@dh_natalia_gwizd'), isNull);
      expect(await onlyOwn.search('zielona', pools: {SongPool.official}), isEmpty);
      expect(await onlyOwn.contributorRefs(SongPool.official), isEmpty);
      await onlyOwn.close();
    });

    test('bez własnych — sam śpiewnik', () async {
      final onlyPublished = SongBook(published: PublishedSongStore.fromAsset(_CountingAsset(dbBytes, 'v1'), path: newDbPath()));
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
      expect(song.sameAs(Song.fromMap(id, yamlSongs[id]!)), isTrue);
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
      expect(file.codes.keys, containsAll(['own-1', 'own-2']));

      await own.save(ownSong('own-2', 'Ala ma psa', 'tekst'));
      expect(book.header('own-2')!.title, 'Ala ma psa');
      expect(book.headers(SongPool.own).length, 2);

      expect(await own.delete('own-2'), isTrue);
      expect(await own.delete('own-2'), isFalse);
      expect(book.header('own-2'), isNull);
      expect(file.codes.keys, ['own-1']);

      await pumpEventQueue();
      expect(changes, [{'own-2'}, {'own-2'}, {'own-2'}]);
      await subscription.cancel();
    });

    test('niezmieniona własna piosenka wraca do pliku tak, jak leżała', () async {
      const String stored = '{"parts":[{"text":"t","chords":"","shift":false}],"title":"Po swojemu"}';
      file.codes['own-raw'] = stored;
      await book.load();
      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect(file.codes['own-raw'], stored);
      expect(file.codes['own-2'], jsonEncode((await book.song('own-2'))!.toMap()));
    });

    test('pierwowzór poprawki przeżywa zapis', () async {
      final Song correction = Song.fromMap('own-2', {
        ...jsonDecode(_ownCode('Poprawka', 'tekst')) as Map,
        SongKeys.PARAM_BASED_ON_SONG_ID: 'o!_a_c_g_f@dh_natalia_gwizd',
      });
      await own.save(correction);
      expect((await book.song('own-2'))!.content.basedOnSongId, 'o!_a_c_g_f@dh_natalia_gwizd');
      expect(jsonDecode(file.codes['own-2']!)[SongKeys.PARAM_BASED_ON_SONG_ID], 'o!_a_c_g_f@dh_natalia_gwizd');
      await book.load();
      expect((await book.song('own-2'))!.content.basedOnSongId, 'o!_a_c_g_f@dh_natalia_gwizd');
    });

    test('zepsuta własna piosenka trafia do błędów, reszta działa', () async {
      file.codes['zla'] = 'to nie json';
      file.codes['bez-tytulu'] = jsonEncode({'parts': []});
      await book.load();
      expect(book.errors.length, 2);
      expect(book.errors, containsAll(['zla', 'bez-tytulu']));
      expect(book.headers(SongPool.own).length, 1);
    });

    test('zepsuta własna piosenka przeżywa zapis i usunięcie innych', () async {
      file.codes['zla'] = 'to nie json';
      await book.load();

      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect(file.codes['zla'], 'to nie json');

      await own.delete('own-2');
      expect(file.codes['zla'], 'to nie json');

      // Zapisana od nowa — już poprawna, zamiast zepsutej.
      await own.save(ownSong('zla', 'Naprawiona', 'tekst'));
      expect(book.header('zla')!.title, 'Naprawiona');
      expect(book.errors, isEmpty);
      expect(jsonDecode(file.codes['zla']!)['title'], 'Naprawiona');
    });

    test('zapis wielu naraz: jeden zapis, a złe id nie zmienia niczego', () async {
      final int writes = file.writes;
      await own.saveAll([
        ownSong('own-2', 'Ala ma kota', 'tekst'),
        ownSong('own-3', 'Bajka', 'tekst'),
      ]);
      expect(file.writes, writes + 1);
      expect(book.headers(SongPool.own).map((s) => s.title), ['Ala ma kota', 'Bajka', 'Zielona piosenka']);

      await expectLater(own.saveAll([
        ownSong('own-4', 'Cztery', 'tekst'),
        ownSong('o!_piec', 'Pięć', 'tekst'),
      ]), throwsArgumentError);
      expect(book.header('own-4'), isNull);
      expect(file.writes, writes + 1);
    });

    test('pusty zapis wielu naraz nic nie robi', () async {
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);
      final int writes = file.writes;
      await own.saveAll([]);
      await pumpEventQueue();
      expect(file.writes, writes);
      expect(changes, isEmpty);
      await subscription.cancel();
    });

    test('nieudany zapis pliku nie zmienia niczego w pamięci', () async {
      file.codes['zla'] = 'to nie json';
      await book.load();
      final List<Set<String>> changes = [];
      final subscription = own.changes.listen(changes.add);
      final Map<String, String> before = Map.of(file.codes);
      file.failWrites = true;

      await expectLater(own.save(ownSong('own-2', 'Ala ma kota', 'tekst')), throwsA(isA<FileSystemException>()));
      expect(book.header('own-2'), isNull);
      await expectLater(own.save(ownSong('zla', 'Naprawiona', 'tekst')), throwsA(isA<FileSystemException>()));
      expect(book.errors, ['zla']);
      expect(book.header('zla'), isNull);
      await expectLater(own.save(ownSong('own-1', 'Zmieniona', 'tekst')), throwsA(isA<FileSystemException>()));
      expect(book.header('own-1')!.title, 'Zielona piosenka');
      expect(await book.search('Zmieniona', pools: const {SongPool.own}), isEmpty);
      await expectLater(own.delete('own-1'), throwsA(isA<FileSystemException>()));
      expect(book.header('own-1'), isNotNull);
      expect((await book.song('own-1'))!.header.title, 'Zielona piosenka');

      // Po naprawie zapis bierze stan sprzed nieudanych prób.
      file.failWrites = false;
      await own.save(ownSong('own-3', 'Trzecia', 'tekst'));
      expect(file.codes, {...before, 'own-3': file.codes['own-3']});
      await pumpEventQueue();
      expect(changes, [{'own-3'}]);
      await subscription.cancel();
    });

    test('nakładające się zapisy i usunięcia nie gubią się', () async {
      await Future.wait([
        own.save(ownSong('own-2', 'Ala ma kota', 'tekst')),
        own.save(ownSong('own-3', 'Bajka', 'tekst')),
      ]);
      expect(file.codes.keys, unorderedEquals(['own-1', 'own-2', 'own-3']));
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-2', 'own-3', 'own-1']);

      await Future.wait([
        own.delete('own-2'),
        own.save(ownSong('own-4', 'Cztery', 'tekst')),
        own.delete('own-1'),
      ]);
      expect(file.codes.keys, unorderedEquals(['own-3', 'own-4']));
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-3', 'own-4']);

      // Load w trakcie zapisu widzi zapisany plik.
      await Future.wait([own.save(ownSong('own-5', 'Pięć', 'tekst')), own.load()]);
      expect(file.codes.keys, unorderedEquals(['own-3', 'own-4', 'own-5']));
      expect(book.headers(SongPool.own).map((s) => s.id), ['own-3', 'own-4', 'own-5']);

      // Nieudany zapis nie blokuje następnych.
      file.failNextWrites = 1;
      final List<Object?> results = await Future.wait([
        own.save(ownSong('own-6', 'Sześć', 'tekst')).then((_) => null, onError: (Object e) => e),
        own.save(ownSong('own-7', 'Siedem', 'tekst')).then((_) => null, onError: (Object e) => e),
      ]);
      expect(results, [isA<FileSystemException>(), isNull]);
      expect(file.codes.keys, unorderedEquals(['own-3', 'own-4', 'own-5', 'own-7']));
      expect(book.header('own-6'), isNull);
      expect(book.header('own-7'), isNotNull);
    });

    test('szukanie w pustym zbiorze pul — pusto', () async {
      expect(await book.search('Zielona', pools: const {}), isEmpty);
      expect(await book.search('Zielona', pools: const {SongPool.own}), isNotEmpty);
    });

    test('własna piosenka nie zasłoni piosenki śpiewnika', () async {
      const String id = 'o!_a_c_g_f@dh_natalia_gwizd';
      final Song bookSong = (await book.song(id))!;
      final int writes = file.writes;

      await expectLater(own.save(ownSong(id, 'Podróbka', 'tekst')), throwsArgumentError);
      expect(file.writes, writes);

      file.codes[id] = _ownCode('Podróbka', 'tekst');
      await book.load();
      expect(book.errors, contains(id));
      expect(book.header(id)!.isOfficial, isTrue);
      expect((await book.song(id))!.sameAs(bookSong), isTrue);

      // Zostaje w pliku, jak każda zepsuta własna piosenka.
      await own.save(ownSong('own-2', 'Ala ma kota', 'tekst'));
      expect(file.codes[id], isNotNull);
    });
  });
}
