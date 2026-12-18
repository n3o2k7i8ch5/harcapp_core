import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_header.dart';
import 'package:harcapp_core/song_book/song_search.dart';

/// Szukanie, z którego liczy się tylko najnowsze ([SongSearchRunner]).
void main(){

  final List<SongHeader> songs = [
    for(final id in ['a', 'b', 'c']) SongHeader(id: 'o!_$id', title: id),
  ];
  List<String> idsOf(List<SongHeader> songs) => [for(final song in songs) song.id];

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
