import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_book_holder.dart';

/// Śpiewnik bez bazy: wczytanie czeka, aż test je dokończy ([loading]);
/// liczy zamknięcia.
class _FakeSongBook extends Fake implements SongBook{

  final Completer<void> loading = Completer();
  int closed = 0;
  Object? closeError;

  @override
  Future<void> load() => loading.future;

  @override
  Future<void> close() async {
    closed++;
    if(closeError case final error?) throw error;
  }

}

/// Jeden śpiewnik apki albo strony ([SongBookHolder]).
void main(){

  /// Kolejne śpiewniki z [newSongBook].
  late List<_FakeSongBook> created;
  late SongBookHolder holder;

  SongBook newSongBook(){
    final _FakeSongBook book = _FakeSongBook();
    created.add(book);
    return book;
  }

  setUp((){
    created = [];
    holder = SongBookHolder(newSongBook);
  });

  test('przed otwarciem: bookOrNull null', () => expect(holder.bookOrNull, isNull));

  test('wołania w trakcie otwierania dostają ten sam śpiewnik; otwarty zwraca bez nowego', () async {
    final Future<SongBook> first = holder.open();
    final Future<SongBook> second = holder.open();
    await pumpEventQueue();
    expect(created, hasLength(1));
    expect(holder.bookOrNull, isNull);

    created.single.loading.complete();
    final SongBook book = await first;
    expect(await second, same(book));
    expect(holder.bookOrNull, same(book));

    expect(await holder.open(), same(book));
    expect(created, hasLength(1));
    expect(created.single.closed, 0);
  });

  test('nieudane otwarcie: obaj wołający dostają błąd, śpiewnik zamknięty, następne otwiera od nowa', () async {
    final Future<SongBook> first = holder.open();
    final Future<SongBook> second = holder.open();
    created.single.loading.completeError(StateError('zepsuta baza'));
    await expectLater(first, throwsStateError);
    await expectLater(second, throwsStateError);
    expect(created.single.closed, 1);
    expect(holder.bookOrNull, isNull);

    final Future<SongBook> retried = holder.open();
    expect(created, hasLength(2));
    created.last.loading.complete();
    expect(await retried, same(created.last));
    expect(holder.bookOrNull, same(created.last));
  });

  test('błąd zamykania nie przesłania błędu wczytania', () async {
    final Future<SongBook> opening = holder.open();
    created.single
      ..closeError = UnsupportedError('zamykanie')
      ..loading.completeError(StateError('zepsuta baza'));
    await expectLater(opening, throwsStateError);
    expect(created.single.closed, 1);
  });

  test('ponowienie od razu po błędzie, gdy drugi wołający jeszcze kończy: jedno nowe otwarcie', () async {
    Future<SongBook>? retried;
    final Future<SongBook> first = holder.open().catchError((Object e){
      retried = holder.open();
      throw e;
    });
    final Future<SongBook> second = holder.open();
    created.single.loading.completeError(StateError('zepsuta baza'));
    await expectLater(first, throwsStateError);
    await expectLater(second, throwsStateError);

    // Kolejny wołający dołącza do ponowienia, nie otwiera trzeciego.
    final Future<SongBook> joined = holder.open();
    expect(created, hasLength(2));
    created.last.loading.complete();
    expect(await retried, same(created.last));
    expect(await joined, same(created.last));
  });

  test('otwarcie przerwane podstawieniem (replaceBookForTest): nowe otwarcie nie ginie, gdy stare się kończy', () async {
    final Future<SongBook> stale = holder.open();
    holder.replaceBookForTest(null);
    final Future<SongBook> fresh = holder.open();
    expect(created, hasLength(2));

    created.first.loading.completeError(StateError('zepsuta baza'));
    await expectLater(stale, throwsStateError);

    // Stare otwarcie nie wyczyściło nowego — kolejny wołający dołącza.
    final Future<SongBook> joined = holder.open();
    expect(created, hasLength(2));
    created.last.loading.complete();
    expect(await fresh, same(created.last));
    expect(await joined, same(created.last));
  });

  test('otwarcie przerwane podstawieniem i zakończone sukcesem: śpiewnik zamknięty, podstawiony zostaje', () async {
    final Future<SongBook> stale = holder.open();
    final SongBook substituted = _FakeSongBook();
    holder.replaceBookForTest(substituted);

    created.single.loading.complete();
    await expectLater(stale, throwsStateError);
    expect(created.single.closed, 1);
    expect(holder.bookOrNull, same(substituted));
  });

  test('replaceBookForTest podstawia śpiewnik', () async {
    final SongBook book = _FakeSongBook();
    holder.replaceBookForTest(book);
    expect(holder.bookOrNull, same(book));
    expect(await holder.open(), same(book));
    expect(created, isEmpty);
    holder.replaceBookForTest(null);
    expect(holder.bookOrNull, isNull);
  });

}
