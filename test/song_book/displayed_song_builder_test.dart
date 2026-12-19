import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/widgets/displayed_song_builder.dart';

Song _song(String id, String title) => Song.fromMap(id, {
  'title': title,
  'parts': [{'text': 'Zwrotka', 'chords': 'a', 'shift': false}],
});

/// Śpiewnik bez bazy: tyle, ile czyta [DisplayedSongBuilder]. Otwarcie
/// piosenki z [pending] czeka, aż test je dokończy; z [failing] rzuca.
class _FakeSongBook extends Fake implements SongBook{

  final Map<String, Song> byId;
  _FakeSongBook(List<Song> songs): byId = {for(final song in songs) song.id: song};

  final Map<String, DisplayedSong> _opened = {};
  final Map<String, Completer<void>> pending = {};
  final Set<String> failing = {};
  final StreamController<Set<String>> changed = StreamController.broadcast();
  int opens = 0;

  @override
  Stream<Set<String>> get changes => changed.stream;

  @override
  DisplayedSong? opened(String id) => _opened[id];

  @override
  Future<DisplayedSong?> open(String id) async {
    opens++;
    await pending[id]?.future;
    if(failing.contains(id)) throw StateError('zepsuta piosenka $id');
    final Song? song = byId[id];
    if(song == null) return null;
    return _opened[id] = DisplayedSong(song);
  }

  void forget(String id) => _opened.remove(id);

}

Future<void> _pump(WidgetTester tester, SongBook book, String songId) => tester.pumpWidget(Directionality(
  textDirection: TextDirection.ltr,
  child: DisplayedSongBuilder(
    book: book,
    songId: songId,
    builder: (context, song) => Text('piosenka ${song.header.title}'),
    loadingBuilder: (context) => const Text('wczytuje'),
    missingBuilder: (context) => const Text('nie ma'),
    failedBuilder: (context, retry) => GestureDetector(onTap: retry, child: const Text('błąd')),
  ),
));

void main(){

  late _FakeSongBook book;

  setUp(() => book = _FakeSongBook([_song('o!_a', 'A'), _song('o!_b', 'B')]));
  tearDown(() => book.changed.close());

  testWidgets('do otwarcia — wczytywanie, potem piosenka', (tester) async {
    final Completer<void> reading = book.pending['o!_a'] = Completer();
    await _pump(tester, book, 'o!_a');
    expect(find.text('wczytuje'), findsOneWidget);
    reading.complete();
    await tester.pumpAndSettle();
    expect(find.text('piosenka A'), findsOneWidget);
  });

  testWidgets('bez loadingBuilder — pusto', (tester) async {
    book.pending['o!_a'] = Completer();
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: DisplayedSongBuilder(
        book: book,
        songId: 'o!_a',
        builder: (context, song) => const Text('piosenka'),
        missingBuilder: (context) => const Text('nie ma'),
        failedBuilder: (context, retry) => const Text('błąd'),
      ),
    ));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('niedawno otwarta — od razu, bez otwierania', (tester) async {
    await book.open('o!_a');
    await _pump(tester, book, 'o!_a');
    expect(find.text('piosenka A'), findsOneWidget);
    expect(book.opens, 1);
  });

  testWidgets('nie ma piosenki — missingBuilder', (tester) async {
    await _pump(tester, book, 'o!_nie_ma');
    await tester.pump();
    expect(find.text('nie ma'), findsOneWidget);
  });

  testWidgets('błąd — failedBuilder; ponowienie od razu wczytuje i otwiera od nowa', (tester) async {
    book.failing.add('o!_a');
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    expect(find.text('błąd'), findsOneWidget);

    book.failing.clear();
    final Completer<void> reading = book.pending['o!_a'] = Completer();
    await tester.tap(find.text('błąd'));
    await tester.pump();
    expect(find.text('wczytuje'), findsOneWidget);
    expect(book.opens, 2);

    reading.complete();
    await tester.pumpAndSettle();
    expect(find.text('piosenka A'), findsOneWidget);
  });

  testWidgets('zmiana songId: bez poprzedniej piosenki, potem nowa', (tester) async {
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    expect(find.text('piosenka A'), findsOneWidget);

    final Completer<void> reading = book.pending['o!_b'] = Completer();
    await _pump(tester, book, 'o!_b');
    expect(find.text('wczytuje'), findsOneWidget);
    reading.complete();
    await tester.pumpAndSettle();
    expect(find.text('piosenka B'), findsOneWidget);
  });

  testWidgets('wynik starszego otwarcia przepada', (tester) async {
    final Completer<void> readingA = book.pending['o!_a'] = Completer();
    await _pump(tester, book, 'o!_a');
    await _pump(tester, book, 'o!_b');
    await tester.pump();
    expect(find.text('piosenka B'), findsOneWidget);
    readingA.complete();
    await tester.pump();
    expect(find.text('piosenka B'), findsOneWidget);
  });

  testWidgets('błąd starszego otwarcia przepada', (tester) async {
    final Completer<void> readingA = book.pending['o!_a'] = Completer();
    book.failing.add('o!_a');
    final Completer<void> readingB = book.pending['o!_b'] = Completer();
    await _pump(tester, book, 'o!_a');
    await _pump(tester, book, 'o!_b');
    readingA.complete();
    await tester.pump();
    expect(find.text('wczytuje'), findsOneWidget);

    readingB.complete();
    await tester.pumpAndSettle();
    expect(find.text('piosenka B'), findsOneWidget);
  });

  testWidgets('trwające otwarcie przerwane niedawno otwartą: jej wynik przepada', (tester) async {
    await book.open('o!_b');
    final Completer<void> readingA = book.pending['o!_a'] = Completer();
    await _pump(tester, book, 'o!_a');
    expect(find.text('wczytuje'), findsOneWidget);

    await _pump(tester, book, 'o!_b');
    expect(find.text('piosenka B'), findsOneWidget);
    readingA.complete();
    await tester.pumpAndSettle();
    expect(find.text('piosenka B'), findsOneWidget);
    expect(book.opens, 2);
  });

  for(final bool fails in [false, true]){
    testWidgets('dispose w trakcie otwierania: ${fails? 'błąd': 'wynik'} przepada, bez słuchania zmian', (tester) async {
      final Completer<void> reading = book.pending['o!_a'] = Completer();
      if(fails) book.failing.add('o!_a');
      await _pump(tester, book, 'o!_a');
      expect(book.changed.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(book.changed.hasListener, isFalse);
      reading.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('zmiana w SongBook.changes: otwiera od nowa, do tego czasu poprzednia wersja', (tester) async {
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    expect(book.opens, 1);

    book.byId['o!_a'] = _song('o!_a', 'A2');
    book.forget('o!_a');
    final Completer<void> reading = book.pending['o!_a'] = Completer();
    book.changed.add({'o!_a'});
    await tester.pump();
    expect(book.opens, 2);
    expect(find.text('piosenka A'), findsOneWidget);

    reading.complete();
    await tester.pumpAndSettle();
    expect(find.text('piosenka A2'), findsOneWidget);
  });

  testWidgets('nieudane ponowne otwarcie po zmianie — zostaje poprzednia wersja', (tester) async {
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    book.forget('o!_a');
    book.failing.add('o!_a');
    book.changed.add({'o!_a'});
    await tester.pump();
    await tester.pump();
    expect(book.opens, 2);
    expect(find.text('piosenka A'), findsOneWidget);
    expect(find.text('błąd'), findsNothing);
  });

  testWidgets('zmiana innej piosenki — bez otwierania', (tester) async {
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    book.changed.add({'o!_b'});
    await tester.pump();
    expect(book.opens, 1);
  });

  testWidgets('piosenka zniknęła po zmianie — missingBuilder', (tester) async {
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    book.byId.remove('o!_a');
    book.forget('o!_a');
    book.changed.add({'o!_a'});
    await tester.pump();
    await tester.pump();
    expect(find.text('nie ma'), findsOneWidget);
  });

  testWidgets('inny śpiewnik: otwiera z nowego, słucha jego zmian', (tester) async {
    await _pump(tester, book, 'o!_a');
    await tester.pump();
    final _FakeSongBook other = _FakeSongBook([_song('o!_a', 'Inna A')]);
    addTearDown(other.changed.close);
    await _pump(tester, other, 'o!_a');
    await tester.pump();
    expect(find.text('piosenka Inna A'), findsOneWidget);

    book.changed.add({'o!_a'});
    await tester.pump();
    expect(book.opens, 1);
    other.forget('o!_a');
    other.changed.add({'o!_a'});
    await tester.pump();
    expect(other.opens, 2);
  });

}
