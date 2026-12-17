import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_header.dart';
import 'package:harcapp_core/song_book/song_search.dart';

/// Wspólny potok szukania apki i strony: [selectSongs] i [LatestSongSearch].
void main(){

  // Kolejność spisu: a, b, c, d, e.
  final List<SongHeader> songs = [
    for(final (id, tags) in [('a', ['ognisko']), ('b', ['ognisko', 'religijne']), ('c', <String>[]), ('d', ['religijne']), ('e', ['ognisko'])])
      SongHeader(id: 'o!_$id', title: id, tags: tags),
  ];
  List<String> idsOf(List<SongHeader> songs) => [for(final song in songs) song.id];
  bool ognisko(SongHeader song) => songHasTags(song, ['ognisko']);

  group('selectSongs', (){

    test('bez frazy i filtra — wszystkie, w kolejności spisu, w nowej liście', (){
      final List<SongHeader> result = selectSongs(songs, null);
      expect(idsOf(result), idsOf(songs));
      expect(identical(result, songs), isFalse);
    });

    test('trafienia grupami wg dopasowania, w grupie — kolejność spisu', (){
      final Map<String, SongSearchMatch> hits = {
        'o!_e': SongSearchMatch.contributor,
        'o!_d': SongSearchMatch.titleStart,
        'o!_c': SongSearchMatch.text,
        'o!_b': SongSearchMatch.text,
        'o!_a': SongSearchMatch.titleStart,
      };
      expect(idsOf(selectSongs(songs, hits)), ['o!_a', 'o!_d', 'o!_b', 'o!_c', 'o!_e']);
    });

    test('piosenki bez trafienia wypadają', (){
      expect(idsOf(selectSongs(songs, {'o!_c': SongSearchMatch.creators})), ['o!_c']);
      expect(selectSongs(songs, {}), isEmpty);
    });

    test('sam filtr: przepuszczone, w kolejności spisu', () =>
        expect(idsOf(selectSongs(songs, null, filter: ognisko)), ['o!_a', 'o!_b', 'o!_e']));

    test('fraza i filtr razem', (){
      final Map<String, SongSearchMatch> hits = {
        'o!_a': SongSearchMatch.text,
        'o!_d': SongSearchMatch.titleStart, // Bez tagu.
        'o!_e': SongSearchMatch.title,
      };
      expect(idsOf(selectSongs(songs, hits, filter: ognisko)), ['o!_e', 'o!_a']);
    });

  });

  group('LatestSongSearch', (){

    late List<String> searched;
    late Map<String, Completer<Map<String, SongSearchMatch>>> pending;
    late LatestSongSearch search;
    late List<(Map<String, SongSearchMatch>?, bool Function())> reported;

    setUp((){
      searched = [];
      pending = {};
      reported = [];
      search = LatestSongSearch((phrase){
        searched.add(phrase);
        return (pending[phrase] = Completer()).future;
      });
    });

    void onHits(Map<String, SongSearchMatch>? hits, bool Function() stillValid) => reported.add((hits, stillValid));

    test('fraza bez słów: bez szukania, trafienia null', () async {
      await search.run(' :- ', onHits);
      expect(searched, isEmpty);
      expect(reported.single.$1, isNull);
      expect(reported.single.$2(), isTrue);
    });

    test('trafienia frazy trafiają do onHits', () async {
      final Future<void> run = search.run('ogni', onHits);
      pending['ogni']!.complete({'o!_a': SongSearchMatch.titleStart});
      await run;
      expect(searched, ['ogni']);
      expect(reported.single.$1, {'o!_a': SongSearchMatch.titleStart});
    });

    test('starsze szukanie, zastąpione nowym, przepada — także gdy kończy później', () async {
      final Future<void> first = search.run('ogni', onHits);
      final Future<void> second = search.run('rzeka', onHits);
      pending['rzeka']!.complete({'o!_b': SongSearchMatch.title});
      await second;
      pending['ogni']!.complete({'o!_a': SongSearchMatch.titleStart});
      await first;
      expect(reported.single.$1, {'o!_b': SongSearchMatch.title});
    });

    test('cancel: trwające szukanie przepada, stillValid gaśnie', () async {
      final Future<void> run = search.run('ogni', onHits);
      search.cancel();
      pending['ogni']!.complete({});
      await run;
      expect(reported, isEmpty);

      await search.run('', onHits);
      final bool Function() stillValid = reported.single.$2;
      expect(stillValid(), isTrue);
      search.cancel();
      expect(stillValid(), isFalse);
    });

  });

}
