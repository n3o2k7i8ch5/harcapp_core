import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/opened_songs.dart';
import 'package:harcapp_core/song_book/song.dart';

DisplayedSong _song(String id) => DisplayedSong(Song.fromMap(id, {
  'title': id,
  'parts': [{'text': 'Zwrotka', 'chords': 'a', 'shift': false}],
}));

void main(){

  test('forget jednej piosenki w trakcie odczytu nie porzuca odczytu innej', () async {
    final Map<String, Completer<DisplayedSong?>> reads = {};
    final OpenedSongs opened = OpenedSongs(capacity: 10, read: (id) => (reads[id] = Completer()).future);

    final Future<DisplayedSong?> a = opened.open('a');
    final Future<DisplayedSong?> b = opened.open('b');
    expect(reads.keys, ['a', 'b']);

    // Oba odczyty trwają.
    opened.forget({'b'});
    reads['a']!.complete(_song('a'));
    reads['b']!.complete(_song('b'));
    expect((await a)!.id, 'a');
    expect((await b)!.id, 'b');

    expect(opened.opened('a'), isNotNull);
    expect(opened.opened('b'), isNull);
  });

  test('wyjątek rzucony od razu przez odczyt: ten wyjątek, następne otwarcie czyta znowu', () async {
    int calls = 0;
    final OpenedSongs opened = OpenedSongs(capacity: 10, read: (id){
      if(calls++ == 0) throw StateError('zepsuty odczyt');
      return Future.value(_song(id));
    });

    await expectLater(opened.open('a'), throwsA(isA<StateError>()));
    expect((await opened.open('a'))!.id, 'a');
    expect(calls, 2);
  });

}
