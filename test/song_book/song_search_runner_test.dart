import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_header.dart';
import 'package:harcapp_core/song_book/song_search.dart';

/// Wspólny potok szukania apki i strony: [searchSongsIn] i [SongSearchRunner].
void main(){

  // Kolejność spisu: a, b, c, d, e.
  final List<SongHeader> songs = [
    for(final (id, tags) in [('a', ['ognisko']), ('b', ['ognisko', 'religijne']), ('c', <String>[]), ('d', ['religijne']), ('e', ['ognisko'])])
      SongHeader(id: 'o!_$id', title: id, tags: tags),
  ];
  List<String> idsOf(List<SongHeader> songs) => [for(final song in songs) song.id];
  bool ognisko(SongHeader song) => songHasTags(song, ['ognisko']);

  group('searchSongsIn', (){

    test('bez frazy i filtra — wszystkie, w kolejności spisu, bez pytania bazy', () async {
      bool called = false;
      final List<SongHeader> result = await searchSongsIn(
        songs,
        phrase: ' :- ',
        matchInStore: (_) async {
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
      final result = await searchSongsIn(songs, phrase: 'ognisko', matchInStore: (_) async => hits);
      expect(idsOf(result), ['o!_a', 'o!_d', 'o!_b', 'o!_c', 'o!_e']);
    });

    test('piosenki bez trafienia wypadają', () async {
      expect(
        idsOf(await searchSongsIn(songs, phrase: 'x', matchInStore: (_) async => {'o!_c': SongSearchMatch.creators})),
        ['o!_c'],
      );
      expect(await searchSongsIn(songs, phrase: 'x', matchInStore: (_) async => {}), isEmpty);
    });

    test('sam filtr: przepuszczone, w kolejności spisu, bez pytania bazy', () async {
      bool called = false;
      final result = await searchSongsIn(
        songs,
        where: ognisko,
        matchInStore: (_) async {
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
      final result = await searchSongsIn(
        songs,
        phrase: 'ognisko',
        where: ognisko,
        matchInStore: (_) async => hits,
      );
      expect(idsOf(result), ['o!_e', 'o!_a']);
    });

  });

  group('SongSearchRunner', (){

    late Map<String, Completer<List<SongHeader>>> pending;
    late SongSearchRunner runner;
    late List<List<String>> reported;

    setUp((){
      pending = {};
      reported = [];
      runner = SongSearchRunner();
    });

    Future<List<SongHeader>> start(String key) => (pending[key] = Completer()).future;
    void onResults(List<SongHeader> results) => reported.add(idsOf(results));

    test('wynik trafia do onResults', () async {
      final Future<void> run = runner.run(() => start('ogni'), onResults);
      pending['ogni']!.complete([songs[0]]);
      await run;
      expect(reported, [['o!_a']]);
    });

    test('starsze szukanie, zastąpione nowym, przepada — także gdy kończy później', () async {
      final Future<void> first = runner.run(() => start('ogni'), onResults);
      final Future<void> second = runner.run(() => start('rzeka'), onResults);
      pending['rzeka']!.complete([songs[1]]);
      await second;
      pending['ogni']!.complete([songs[0]]);
      await first;
      expect(reported, [['o!_b']]);
    });

    test('szukanie zastąpione natychmiastowym wynikiem przepada', () async {
      final Future<void> run = runner.run(() => start('ogni'), onResults);
      await runner.run(() async => songs, onResults);
      pending['ogni']!.complete([songs[0]]);
      await run;
      expect(reported, [idsOf(songs)]);
    });

    test('cancel: trwające szukanie przepada', () async {
      final Future<void> run = runner.run(() => start('ogni'), onResults);
      runner.cancel();
      pending['ogni']!.complete([]);
      await run;
      expect(reported, isEmpty);
    });

    test('błąd aktualnego szukania leci dalej', () async {
      final Future<void> run = runner.run(() => start('ogni'), onResults);
      pending['ogni']!.completeError(StateError('zamknięta baza'));
      await expectLater(run, throwsStateError);
      expect(reported, isEmpty);
    });

    test('błąd zastąpionego albo porzuconego szukania przepada', () async {
      final Future<void> replaced = runner.run(() => start('ogni'), onResults);
      final Future<void> latest = runner.run(() => start('rzeka'), onResults);
      pending['ogni']!.completeError(StateError('zamknięta baza'));
      await replaced;

      runner.cancel();
      pending['rzeka']!.completeError(StateError('zamknięta baza'));
      await latest;
      expect(reported, isEmpty);
    });

  });

}
