import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/repository/memory_song_repository.dart';
import 'package:harcapp_core/song_book/song_search.dart';
import 'package:harcapp_core/song_book/song_text.dart';

class _FakeOwnStore implements OwnSongStore{
  Map<String, String> codes;
  int writes = 0;
  _FakeOwnStore(this.codes);
  @override
  Future<Map<String, String>> readAll() async => Map.of(codes);
  @override
  Future<void> writeAll(Map<String, String> codes) async { this.codes = codes; writes++; }
}

String _ownCode(String title, String text) => jsonEncode({
  'title': title,
  'text_authors': ['Ja'],
  'parts': [{'text': text, 'chords': 'a C', 'shift': false}],
});

void main(){

  final String file = File('assets/songs/all_songs.hrcpsng').readAsStringSync();
  final Map json = jsonDecode(file);

  group('SongBookData.parse na prawdziwym śpiewniku', (){
    final SongBookData data = SongBookData.parse(file);

    test('wszystkie piosenki, bez błędów, w kolejności śpiewnika', (){
      expect(data.errors, isEmpty);
      expect(data.official.length, (json['official'] as Map).length);
      expect(data.conf.length, (json['conf'] as Map).length);
      final List<String> byIndex = ((json['official'] as Map).entries.toList()
          ..sort((a, b) => (a.value['index'] as int).compareTo(b.value['index'] as int)))
          .map((e) => e.key as String).toList();
      expect(data.official.map((s) => s.id).toList(), byIndex);
    });

    test('parseInSlices daje to samo co parse', () async {
      final SongBookData sliced = await SongBookData.parseInSlices(file, slice: Duration.zero);
      expect(sliced.official.map((s) => s.id), data.official.map((s) => s.id));
      expect(sliced.conf.map((s) => s.id), data.conf.map((s) => s.id));
      expect(sliced.codes, data.codes);
      expect(sliced.searchableTexts, data.searchableTexts);
    });

    test('słowa do szukania są dla każdej piosenki', (){
      expect(data.searchableTexts.length, data.codes.length);
    });

    test('pule i id się zgadzają', (){
      expect(data.official.every((s) => s.pool == SongPool.official && s.isOfficial), isTrue);
      expect(data.conf.every((s) => s.pool == SongPool.conf && s.isConfid), isTrue);
    });

    test('kod to mapa piosenki z pliku', (){
      final String id = data.official.first.id;
      expect(jsonDecode(data.codes[id]!), json['official'][id]['song']);
    });
  });

  group('MemorySongRepository', (){

    late _FakeOwnStore store;
    late MemorySongRepository repo;

    setUp(() async {
      store = _FakeOwnStore({'own-1': _ownCode('Zielona piosenka', 'Moja własna zwrotka')});
      repo = MemorySongRepository(loadBook: () async => SongBookData.parse(file), ownStore: store);
      await repo.open();
    });

    test('spis i opis po id ze wszystkich pul', (){
      expect(repo.isOpen, isTrue);
      expect(repo.summaries(SongPool.own).single.title, 'Zielona piosenka');
      final first = repo.summaries(SongPool.official).first;
      expect(repo.summary(first.id), same(first));
      expect(repo.summary('own-1')!.isOwn, isTrue);
      expect(repo.summary('nie-ma'), isNull);
    });

    test('kod i tekst piosenki', () async {
      final String id = repo.summaries(SongPool.official).first.id;
      final String? code = await repo.code(id);
      expect(songTextOf(jsonDecode(code!)).text, isNotEmpty);
      expect(await repo.code('nie-ma'), isNull);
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
      final summary = repo.summary('o!_a_c_g_f@dh_natalia_gwizd')!;
      expect(SongSearchEntry(summary, textMatches: (_) => textIds.contains(summary.id)).match(phrase), SongMatch.text);
      expect(SongSearchEntry(summary).match(searchableString('a C G')), SongMatch.titleStart);
    });

    test('zapis i usunięcie własnej piosenki', () async {
      await repo.saveOwn('own-2', _ownCode('Ala ma kota', 'tekst'));
      expect(repo.summaries(SongPool.own).map((s) => s.title), ['Ala ma kota', 'Zielona piosenka']);
      expect(store.codes.keys, containsAll(['own-1', 'own-2']));

      await repo.saveOwn('own-2', _ownCode('Ala ma psa', 'tekst'));
      expect(repo.summary('own-2')!.title, 'Ala ma psa');
      expect(repo.summaries(SongPool.own).length, 2);

      expect(await repo.deleteOwn('own-2'), isTrue);
      expect(await repo.deleteOwn('own-2'), isFalse);
      expect(repo.summary('own-2'), isNull);
      expect(store.codes.keys, ['own-1']);
    });

    test('zepsuta własna piosenka trafia do błędów, reszta działa', () async {
      store.codes['zla'] = 'to nie json';
      await repo.open();
      expect(repo.errors, contains('zla'));
      expect(repo.summaries(SongPool.own).length, 1);
    });
  });
}
