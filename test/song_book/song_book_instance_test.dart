import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/own_songs/db/drift_own_song_store.dart';
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_book_instance.dart';

/// Jeden śpiewnik apki albo strony ([SongBookInstance]).
void main(){

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Bazy otwierane przez kolejne śpiewniki; każda czeka, aż test ją poda.
  late List<Completer<OwnSongsDb>> opening;
  late int created;
  late SongBookInstance instance;

  SongBook newSongBook(){
    created++;
    return SongBook(own: DriftOwnSongStore((){
      final Completer<OwnSongsDb> db = Completer();
      opening.add(db);
      return db.future;
    }));
  }

  setUp((){
    opening = [];
    created = 0;
    instance = SongBookInstance();
  });

  tearDown(() async => instance.bookOrNull?.close());

  test('przed otwarciem: bookOrNull null', () => expect(instance.bookOrNull, isNull));

  test('wołania w trakcie otwierania dostają ten sam śpiewnik; otwarty zwraca bez nowego', () async {
    final Future<SongBook> first = instance.open(newSongBook);
    final Future<SongBook> second = instance.open(newSongBook);
    await pumpEventQueue();
    expect(created, 1);
    expect(instance.bookOrNull, isNull);

    opening.single.complete(OwnSongsDb(NativeDatabase.memory()));
    final SongBook book = await first;
    expect(await second, same(book));
    expect(instance.bookOrNull, same(book));

    expect(await instance.open(newSongBook), same(book));
    expect(created, 1);
  });

  test('nieudane otwarcie: obaj wołający dostają błąd, następne otwiera od nowa', () async {
    final Future<SongBook> first = instance.open(newSongBook);
    final Future<SongBook> second = instance.open(newSongBook);
    await pumpEventQueue();
    opening.single.completeError(StateError('zepsuta baza'));
    await expectLater(first, throwsStateError);
    await expectLater(second, throwsStateError);
    expect(instance.bookOrNull, isNull);

    final Future<SongBook> retried = instance.open(newSongBook);
    await pumpEventQueue();
    expect(created, 2);
    opening.last.complete(OwnSongsDb(NativeDatabase.memory()));
    expect(await retried, same(instance.bookOrNull));
  });

  test('bookForTest podstawia śpiewnik', () async {
    final SongBook book = SongBook();
    instance.bookForTest = book;
    expect(instance.bookOrNull, same(book));
    expect(await instance.open(newSongBook), same(book));
    expect(created, 0);
    instance.bookForTest = null;
    expect(instance.bookOrNull, isNull);
  });

}
